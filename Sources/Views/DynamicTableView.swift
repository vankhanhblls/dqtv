import SwiftUI

struct DynamicTableView: View {
    let tableId: String
    var filterCol: String? = nil
    var filterVal: String? = nil

    @EnvironmentObject var auth: AuthManager
    @State private var records: [JSONRecord] = []
    @State private var searchText = ""
    @State private var isLoading = false
    @State private var errorMsg: String?
    @State private var showCreate = false
    @State private var editingRecord: JSONRecord?
    @State private var selectedCitizenId: Int?
    @State private var printTarget: (formType: String, recordId: Int)?
    @State private var toastMsg: String?

    var schema: TableSchema {
        AppSchemas.schemas[tableId] ?? TableSchema(
            id: tableId, title: tableId, icon: "list.bullet",
            primaryKey: "id", secondaryKey: "id", badgeKey: nil, fields: []
        )
    }

    var body: some View {
        List {
            if let err = errorMsg {
                Text(err)
                    .font(.footnote)
                    .foregroundColor(AppTheme.danger)
            }

            if let toast = toastMsg {
                Text(toast)
                    .font(.footnote.weight(.medium))
                    .foregroundColor(AppTheme.primary)
            }

            if records.isEmpty && !isLoading {
                VStack(spacing: 10) {
                    Image(systemName: schema.icon)
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text("Chưa có dữ liệu")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 36)
                .listRowBackground(Color.clear)
            } else {
                ForEach(Array(records.enumerated()), id: \.offset) { _, rec in
                    recordRow(rec)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                Task { await deleteRecord(rec) }
                            } label: {
                                Label("Xóa", systemImage: "trash")
                            }
                            Button {
                                editingRecord = rec
                            } label: {
                                Label("Sửa", systemImage: "pencil")
                            }
                            .tint(AppTheme.info)
                        }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(schema.title)
        .searchable(text: $searchText, prompt: "Tìm kiếm...")
        .onSubmit(of: .search) {
            Task { await loadRecords() }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showCreate = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
            }
        }
        .refreshable {
            await loadRecords()
        }
        .task {
            await loadRecords()
        }
        .sheet(isPresented: $showCreate) {
            DynamicFormView(schema: schema, existingRecord: nil) {
                Task { await loadRecords() }
            }
        }
        .sheet(item: Binding(
            get: { editingRecord.map { IdentifiableRecord(record: $0) } },
            set: { editingRecord = $0?.record }
        )) { item in
            DynamicFormView(schema: schema, existingRecord: item.record) {
                Task { await loadRecords() }
            }
        }
        .sheet(item: Binding(
            get: { selectedCitizenId.map { IdentifiableInt(id: $0) } },
            set: { selectedCitizenId = $0?.id }
        )) { item in
            CitizenProfileView(citizenId: item.id)
        }
        .sheet(item: Binding(
            get: { printTarget.map { PrintRequest(formType: $0.formType, recordId: $0.recordId) } },
            set: { printTarget = $0.map { ($0.formType, $0.recordId) } }
        )) { req in
            PrintFormView(formType: req.formType, recordId: req.recordId)
        }
    }

    @ViewBuilder
    private func recordRow(_ rec: JSONRecord) -> some View {
        let recId = rec.int("id")
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(rec.str(schema.primaryKey).isEmpty ? "Bản ghi #\(recId)" : rec.str(schema.primaryKey))
                        .font(.subheadline.weight(.semibold))
                    let sub = rec.str(schema.secondaryKey)
                    if !sub.isEmpty {
                        Text(sub)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                if let badgeKey = schema.badgeKey {
                    let badgeVal = rec.str(badgeKey)
                    if !badgeVal.isEmpty {
                        StatusBadge(text: badgeVal, color: badgeColor(badgeVal))
                    }
                }
            }

            HStack(spacing: 10) {
                if tableId == "cong_dan" {
                    actionChip("Hồ sơ 360°", icon: "person.text.rectangle", color: AppTheme.primary) {
                        selectedCitizenId = recId
                    }
                }
                if tableId == "dq_nguon" && rec.str("trang_thai") != "Đã kết nạp" {
                    if rec.bool("cho_xa_thong_bao") {
                        actionChip("Nhận TB xã", icon: "envelope.badge", color: AppTheme.warning) {
                            Task { await quickCommuneNotify(recId) }
                        }
                    } else {
                        actionChip("Kết nạp DQ", icon: "checkmark.shield", color: AppTheme.primary) {
                            Task { await quickKetNap(recId) }
                        }
                    }
                }
                if tableId == "dq_ho_so" && rec.str("trang_thai") == "Đang phục vụ" {
                    actionChip("Thôi NV", icon: "person.badge.minus", color: AppTheme.warning) {
                        Task { await quickThoiDQ(recId) }
                    }
                    actionChip("In Phiếu", icon: "printer", color: AppTheme.info) {
                        printTarget = ("dq_ket_nap", recId)
                    }
                }
                if tableId == "dq_trang_bi" && rec.str("tinh_trang") == "Đang sử dụng" {
                    actionChip("Thu hồi", icon: "arrow.uturn.backward", color: AppTheme.warning) {
                        Task { await quickThuHoi(recId) }
                    }
                }
                if ["lich_cong_tac", "van_ban_di_den", "lich_truc_tuan_tra"].contains(tableId) &&
                    !["Hoàn thành", "Đã hoàn thành"].contains(rec.str("trang_thai")) {
                    actionChip("Hoàn thành", icon: "checkmark.circle", color: AppTheme.primary) {
                        Task { await quickComplete(recId) }
                    }
                }
                if tableId == "dq_che_do" && rec.str("trang_thai") == "Chưa chi" {
                    actionChip("Chốt chi", icon: "banknote", color: AppTheme.primary) {
                        Task { await quickMarkPaid(recId) }
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func actionChip(_ title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.caption2.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(color.opacity(0.12))
                .foregroundColor(color)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func badgeColor(_ val: String) -> Color {
        if val.contains("Hoàn thành") || val.contains("Đã chi") || val.contains("Đang phục vụ") || val.contains("Giỏi") {
            return AppTheme.primary
        }
        if val.contains("Chưa") || val.contains("Chờ") || val.contains("Khẩn") || val.contains("Mất") {
            return AppTheme.warning
        }
        return AppTheme.info
    }

    private func loadRecords() async {
        isLoading = true
        defer { isLoading = false }
        var items: [URLQueryItem] = []
        if !searchText.isEmpty {
            items.append(URLQueryItem(name: "q", value: searchText))
        }
        if let fc = filterCol, let fv = filterVal {
            items.append(URLQueryItem(name: "filter_col", value: fc))
            items.append(URLQueryItem(name: "filter_val", value: fv))
        }
        do {
            let res = try await APIClient.shared.requestJSON("/api/records/\(tableId)", queryItems: items)
            records = res.arrayValue?.compactMap { $0.objectValue } ?? []
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func deleteRecord(_ rec: JSONRecord) async {
        let id = rec.int("id")
        do {
            _ = try await APIClient.shared.requestJSON("/api/records/\(tableId)/\(id)", method: "DELETE")
            await loadRecords()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func quickCommuneNotify(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/workflow/commune-notify/\(tableId)/\(id)",
                method: "POST",
                body: ["so_tb_xa": "TB-XA-IOS", "noi_dung_tb_xa": "Cập nhật từ ứng dụng iOS"]
            )
            toastMsg = "Đã ghi nhận Thông báo cấp xã"
            await loadRecords()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func quickKetNap(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/dq/ket-nap/\(id)",
                method: "POST",
                body: ["loai_dan_quan": "Dân quân tại chỗ", "to_chuc": "Tiểu đội 1", "chuc_vu": "Chiến sĩ"]
            )
            toastMsg = "Đã kết nạp vào biên chế Dân quân"
            await loadRecords()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func quickThoiDQ(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/dq/thoi-nghia-vu/\(id)",
                method: "POST",
                body: ["ly_do_thoi": "Hoàn thành nghĩa vụ DQTV"]
            )
            toastMsg = "Đã chuyển trạng thái Thôi nghĩa vụ DQTV"
            await loadRecords()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func quickThuHoi(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/trang-bi/thu-hoi/\(id)",
                method: "POST",
                body: ["tinh_trang": "Đã thu hồi"]
            )
            toastMsg = "Đã thu hồi trang bị"
            await loadRecords()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func quickComplete(_ id: Int) async {
        let pathMap = [
            "lich_cong_tac": "/api/lich-cong-tac/complete/\(id)",
            "van_ban_di_den": "/api/van-ban/complete/\(id)",
            "lich_truc_tuan_tra": "/api/lich-truc/complete/\(id)"
        ]
        guard let path = pathMap[tableId] else { return }
        do {
            _ = try await APIClient.shared.requestJSON(path, method: "POST")
            toastMsg = "Đã đánh dấu hoàn thành"
            await loadRecords()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func quickMarkPaid(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/che-do/mark-paid",
                method: "POST",
                body: ["ids": [id]]
            )
            toastMsg = "Đã chốt chi trả phụ cấp"
            await loadRecords()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

struct IdentifiableRecord: Identifiable {
    let id = UUID()
    let record: JSONRecord
}

struct IdentifiableInt: Identifiable {
    let id: Int
}

struct PrintRequest: Identifiable {
    let id = UUID()
    let formType: String
    let recordId: Int
}
