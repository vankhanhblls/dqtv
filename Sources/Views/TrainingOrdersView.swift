import SwiftUI

struct TrainingOrdersView: View {
    @State private var orders: [JSONRecord] = []
    @State private var activeDQs: [JSONRecord] = []
    @State private var showCreateOrder = false
    @State private var showBatchChamCong = false
    @State private var printReq: PrintRequest?
    @State private var statusMsg: String?
    @State private var errorMsg: String?

    @State private var soLenh = ""
    @State private var dotHL = ""
    @State private var noiDung = ""
    @State private var diaDiem = ""
    @State private var selectedDQIds: Set<Int> = []

    @State private var ccLoai = "Trực sẵn sàng chiến đấu"
    @State private var ccSoNgay = "1"
    @State private var ccGhiChu = ""

    var body: some View {
        List {
            if let msg = statusMsg {
                Text(msg).font(.footnote).foregroundColor(AppTheme.primary)
            }
            if let err = errorMsg {
                Text(err).font(.footnote).foregroundColor(AppTheme.danger)
            }
            Section("Thao tác nhanh hàng loạt") {
                Button {
                    selectedDQIds.removeAll()
                    showCreateOrder = true
                } label: {
                    Label("Tạo Lệnh gọi huấn luyện mới", systemImage: "doc.badge.plus")
                        .foregroundColor(AppTheme.primary)
                }
                Button {
                    selectedDQIds.removeAll()
                    showBatchChamCong = true
                } label: {
                    Label("Chấm công hàng loạt cho Dân quân", systemImage: "calendar.badge.plus")
                        .foregroundColor(AppTheme.info)
                }
            }
            Section("Danh sách Lệnh gọi huấn luyện (\(orders.count))") {
                ForEach(Array(orders.enumerated()), id: \.offset) { _, o in
                    let oid = o.int("id")
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Lệnh \(o.str("so_lenh")) — \(o.str("dot_huan_luyen"))")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            StatusBadge(text: o.str("trang_thai"), color: AppTheme.primary)
                        }
                        Text("Quân số: \(o.int("da_hoan_thanh"))/\(o.int("tong_quan_so")) hoàn thành • \(o.str("dia_diem"))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Button {
                            printReq = PrintRequest(formType: "lenh_huan_luyen", recordId: oid)
                        } label: {
                            Label("In danh sách triệu tập", systemImage: "printer")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(AppTheme.info.opacity(0.12))
                                .foregroundColor(AppTheme.info)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 4)
                    .swipeActions {
                        Button(role: .destructive) {
                            Task { await deleteOrder(oid) }
                        } label: {
                            Label("Xóa", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Lệnh HL & Chấm công")
        .refreshable { await loadData() }
        .task { await loadData() }
        .sheet(isPresented: $showCreateOrder) {
            NavigationStack {
                Form {
                    Section("Thông tin Lệnh") {
                        TextField("Số lệnh (VD: 01/L-BCH)", text: $soLenh)
                        TextField("Tên đợt huấn luyện", text: $dotHL)
                        TextField("Nội dung huấn luyện", text: $noiDung)
                        TextField("Địa điểm tập trung", text: $diaDiem)
                    }
                    dqPickerSection
                }
                .navigationTitle("Tạo Lệnh huấn luyện")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Hủy") { showCreateOrder = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Tạo lệnh") { Task { await createOrder() } }
                    }
                }
            }
        }
        .sheet(isPresented: $showBatchChamCong) {
            NavigationStack {
                Form {
                    Section("Thông tin Chấm công") {
                        Picker("Loại công", selection: $ccLoai) {
                            Text("Trực sẵn sàng chiến đấu").tag("Trực sẵn sàng chiến đấu")
                            Text("Tuần tra địa bàn").tag("Tuần tra địa bàn")
                            Text("Huấn luyện").tag("Huấn luyện")
                            Text("Phòng chống thiên tai").tag("Phòng chống thiên tai")
                        }
                        TextField("Số ngày công (VD: 1)", text: $ccSoNgay).keyboardType(.decimalPad)
                        TextField("Ghi chú", text: $ccGhiChu)
                    }
                    dqPickerSection
                }
                .navigationTitle("Chấm công hàng loạt")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Hủy") { showBatchChamCong = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Chấm công") { Task { await submitBatchChamCong() } }
                    }
                }
            }
        }
        .sheet(item: $printReq) { req in
            PrintFormView(formType: req.formType, recordId: req.recordId)
        }
    }

    private var dqPickerSection: some View {
        Section("Chọn Dân quân (Đã chọn \(selectedDQIds.count))") {
            ForEach(Array(activeDQs.enumerated()), id: \.offset) { _, dq in
                let dqid = dq.int("id")
                Button {
                    if selectedDQIds.contains(dqid) { selectedDQIds.remove(dqid) } else { selectedDQIds.insert(dqid) }
                } label: {
                    HStack {
                        Image(systemName: selectedDQIds.contains(dqid) ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(selectedDQIds.contains(dqid) ? AppTheme.primary : .secondary)
                        Text(dq.str("ho_ten")).foregroundColor(.primary)
                        Spacer()
                        Text(dq.str("to_chuc")).font(.caption).foregroundColor(.secondary)
                    }
                }
            }
        }
    }

    private func loadData() async {
        do {
            async let oReq = APIClient.shared.requestJSON("/api/training/orders")
            async let dqReq = APIClient.shared.requestJSON("/api/options/dq-active")
            let (oRes, dqRes) = try await (oReq, dqReq)
            orders = oRes.arrayValue?.compactMap { $0.objectValue } ?? []
            activeDQs = dqRes.arrayValue?.compactMap { $0.objectValue } ?? []
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func createOrder() async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/training/orders",
                method: "POST",
                body: [
                    "so_lenh": soLenh,
                    "dot_huan_luyen": dotHL,
                    "noi_dung": noiDung,
                    "dia_diem": diaDiem,
                    "dq_ids": Array(selectedDQIds)
                ]
            )
            showCreateOrder = false
            statusMsg = "Đã tạo lệnh gọi huấn luyện thành công."
            await loadData()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func deleteOrder(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON("/api/training/orders/\(id)", method: "DELETE")
            await loadData()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func submitBatchChamCong() async {
        do {
            let res = try await APIClient.shared.requestJSON(
                "/api/cham-cong/batch",
                method: "POST",
                body: [
                    "loai_cong": ccLoai,
                    "so_ngay_cong": Double(ccSoNgay) ?? 1.0,
                    "ghi_chu": ccGhiChu,
                    "dq_ids": Array(selectedDQIds)
                ]
            )
            let cnt = res.objectValue?.int("count") ?? 0
            showBatchChamCong = false
            statusMsg = "Đã chấm công hàng loạt cho \(cnt) đồng chí."
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
