import SwiftUI

struct TrainingOrdersView: View {
    @EnvironmentObject var router: AppRouter

    @State private var orders: [JSONRecord] = []
    @State private var activeDQs: [JSONRecord] = []
    @State private var isLoading = true
    @State private var showCreateOrder = false
    @State private var showBatchChamCong = false
    @State private var printReq: PrintRequest?
    @State private var errorMsg: String?
    @State private var deleteOrderId: Int?

    @State private var soLenh = ""
    @State private var dotHL = ""
    @State private var noiDung = ""
    @State private var diaDiem = ""
    @State private var selectedDQIds: Set<Int> = []
    @State private var dqSearchText = ""

    @State private var ccLoai = "Trực sẵn sàng chiến đấu"
    @State private var ccSoNgay = "1"
    @State private var ccGhiChu = ""

    private var filteredDQs: [JSONRecord] {
        let q = dqSearchText.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return activeDQs }
        return activeDQs.filter {
            $0.str("ho_ten").lowercased().contains(q) || $0.str("to_chuc").lowercased().contains(q)
        }
    }

    var body: some View {
        List {
            if let err = errorMsg {
                ErrorBannerView(message: err) {
                    Task { await loadData() }
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }

            // Top Action Cards
            HStack(spacing: 12) {
                Button {
                    Haptics.light()
                    selectedDQIds.removeAll()
                    dqSearchText = ""
                    showCreateOrder = true
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "doc.badge.plus")
                            .font(.title2)
                            .foregroundColor(.white)
                        Text("Tạo Lệnh HL")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                        Text("Triệu tập đợt mới")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.heroGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    Haptics.light()
                    selectedDQIds.removeAll()
                    dqSearchText = ""
                    showBatchChamCong = true
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "calendar.badge.plus")
                            .font(.title2)
                            .foregroundColor(AppTheme.info)
                        Text("Chấm công")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.primary)
                        Text("Ghi công hàng loạt")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(AppTheme.info.opacity(0.35), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)

            EditorialSectionHeader(title: "Lệnh gọi huấn luyện", icon: "doc.text.fill", count: orders.count)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

            if isLoading && orders.isEmpty {
                ForEach(0..<3, id: \.self) { _ in
                    ShimmerBox(height: 112, cornerRadius: 16)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            } else if orders.isEmpty {
                EmptyStateView(
                    icon: "doc.badge.gearshape",
                    title: "Chưa có lệnh huấn luyện",
                    message: "Tạo lệnh triệu tập mới để theo dõi quân số và in danh sách gọi huấn luyện.",
                    actionTitle: "Tạo lệnh đầu tiên"
                ) {
                    selectedDQIds.removeAll()
                    showCreateOrder = true
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            } else {
                ForEach(Array(orders.enumerated()), id: \.offset) { _, o in
                    orderCard(o)
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .swipeActions {
                            Button(role: .destructive) {
                                deleteOrderId = o.int("id")
                            } label: {
                                Label("Xóa", systemImage: "trash")
                            }
                        }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Lệnh HL & Chấm công")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await loadData() }
        .task { await loadData() }
        .sheet(isPresented: $showCreateOrder) {
            createOrderSheet
        }
        .sheet(isPresented: $showBatchChamCong) {
            batchChamCongSheet
        }
        .sheet(item: $printReq) { req in
            PrintFormView(formType: req.formType, recordId: req.recordId)
        }
        .alert(
            "Xóa lệnh huấn luyện?",
            isPresented: Binding(
                get: { deleteOrderId != nil },
                set: { if !$0 { deleteOrderId = nil } }
            )
        ) {
            Button("Hủy", role: .cancel) { deleteOrderId = nil }
            Button("Xóa", role: .destructive) {
                if let oid = deleteOrderId {
                    deleteOrderId = nil
                    Task { await deleteOrder(oid) }
                }
            }
        } message: {
            Text("Lệnh triệu tập này sẽ bị xóa khỏi danh sách.")
        }
    }

    @ViewBuilder
    private func orderCard(_ o: JSONRecord) -> some View {
        let oid = o.int("id")
        let done = o.int("da_hoan_thanh")
        let total = max(o.int("tong_quan_so"), 1)
        let ratio = min(1.0, CGFloat(done) / CGFloat(total))

        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Lệnh \(o.str("so_lenh"))")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.primary)
                    Text(o.str("dot_huan_luyen"))
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.primary)
                }
                Spacer()
                StatusBadge(text: o.str("trang_thai"), color: AppTheme.primary)
            }

            if !o.str("dia_diem").isEmpty {
                Label(o.str("dia_diem"), systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("Tiến độ quân số")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(done)/\(o.int("tong_quan_so")) hoàn thành")
                        .font(.caption2.weight(.bold).monospacedDigit())
                        .foregroundColor(AppTheme.primary)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(AppTheme.surfaceSecondary)
                        Capsule()
                            .fill(AppTheme.heroGradient)
                            .frame(width: done > 0 ? max(8, geo.size.width * ratio) : 0)
                    }
                }
                .frame(height: 7)
            }

            HStack {
                ActionPillButton(title: "In danh sách triệu tập", icon: "printer.fill", color: AppTheme.info) {
                    printReq = PrintRequest(formType: "lenh_huan_luyen", recordId: oid)
                }
                Spacer()
            }
        }
        .padding(14)
        .background(AppTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous))
        .shadow(color: AppTheme.subtleCardShadow, radius: 7, x: 0, y: 2)
    }

    private var createOrderSheet: some View {
        NavigationStack {
            Form {
                Section("Thông tin Lệnh triệu tập") {
                    TextField("Số lệnh (VD: 01/L-BCH)", text: $soLenh)
                    TextField("Tên đợt huấn luyện", text: $dotHL)
                    TextField("Nội dung huấn luyện", text: $noiDung)
                    TextField("Địa điểm tập trung", text: $diaDiem)
                }
                dqPickerSection
            }
            .navigationTitle("Tạo Lệnh huấn luyện")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { showCreateOrder = false } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tạo lệnh") { Task { await createOrder() } }
                        .fontWeight(.bold)
                        .disabled(selectedDQIds.isEmpty || dotHL.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private var batchChamCongSheet: some View {
        NavigationStack {
            Form {
                Section("Thông tin Chấm công") {
                    Picker("Loại công", selection: $ccLoai) {
                        Text("Trực sẵn sàng chiến đấu").tag("Trực sẵn sàng chiến đấu")
                        Text("Tuần tra địa bàn").tag("Tuần tra địa bàn")
                        Text("Huấn luyện").tag("Huấn luyện")
                        Text("Phòng chống thiên tai").tag("Phòng chống thiên tai")
                    }
                    TextField("Số ngày công (VD: 1)", text: $ccSoNgay)
                        .keyboardType(.decimalPad)
                    TextField("Ghi chú", text: $ccGhiChu)
                }
                dqPickerSection
            }
            .navigationTitle("Chấm công hàng loạt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Hủy") { showBatchChamCong = false } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Chấm công (\(selectedDQIds.count))") { Task { await submitBatchChamCong() } }
                        .fontWeight(.bold)
                        .disabled(selectedDQIds.isEmpty)
                }
            }
        }
    }

    private var dqPickerSection: some View {
        Section {
            TextField("Lọc nhanh tên chiến sĩ / tiểu đội...", text: $dqSearchText)
            HStack {
                Button("Chọn tất cả (\(filteredDQs.count))") {
                    for dq in filteredDQs { selectedDQIds.insert(dq.int("id")) }
                }
                .font(.caption.weight(.semibold))
                Spacer()
                if !selectedDQIds.isEmpty {
                    Button("Bỏ chọn") {
                        selectedDQIds.removeAll()
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundColor(AppTheme.danger)
                }
            }
            ForEach(Array(filteredDQs.enumerated()), id: \.offset) { _, dq in
                let dqid = dq.int("id")
                let isSelected = selectedDQIds.contains(dqid)
                Button {
                    Haptics.light()
                    if isSelected { selectedDQIds.remove(dqid) } else { selectedDQIds.insert(dqid) }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(isSelected ? AppTheme.primary : .secondary)
                        Text(dq.str("ho_ten"))
                            .foregroundColor(.primary)
                        Spacer()
                        Text(dq.str("to_chuc"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        } header: {
            Text("Chọn Dân quân (Đã chọn \(selectedDQIds.count))")
        }
    }

    private func loadData() async {
        isLoading = true
        defer { isLoading = false }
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
            soLenh = ""; dotHL = ""; noiDung = ""; diaDiem = ""
            showCreateOrder = false
            router.showToast("Đã tạo lệnh gọi huấn luyện thành công.", style: .success)
            await loadData()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func deleteOrder(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON("/api/training/orders/\(id)", method: "DELETE")
            router.showToast("Đã xóa lệnh huấn luyện.", style: .info)
            await loadData()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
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
            router.showToast("Đã chấm công hàng loạt cho \(cnt) đồng chí.", style: .success)
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }
}
