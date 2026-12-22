import SwiftUI

struct DynamicTableView: View {
    let tableId: String
    var filterCol: String? = nil
    var filterVal: String? = nil

    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var router: AppRouter

    @State private var records: [JSONRecord] = []
    @State private var searchText = ""
    @State private var selectedBadgeFilter: String = "Tất cả"
    @State private var isLoading = true
    @State private var errorMsg: String?

    @State private var showCreate = false
    @State private var detailRecord: JSONRecord?
    @State private var editingRecord: JSONRecord?
    @State private var recordToDelete: JSONRecord?
    @State private var selectedCitizenId: Int?
    @State private var printTarget: PrintRequest?

    // Workflow modal states
    @State private var ketNapTargetId: Int?
    @State private var ketNapLoai = "Dân quân tại chỗ"
    @State private var ketNapToChuc = "Tiểu đội 1"
    @State private var ketNapChucVu = "Chiến sĩ"

    @State private var thoiDQTargetId: Int?
    @State private var thoiDQReason = "Hoàn thành nghĩa vụ DQTV"

    var schema: TableSchema {
        AppSchemas.schemas[tableId] ?? TableSchema(
            id: tableId, title: tableId, icon: "list.bullet",
            primaryKey: "id", secondaryKey: "id", badgeKey: nil, fields: []
        )
    }

    private var availableBadgeFilters: [String] {
        guard let key = schema.badgeKey else { return [] }
        let unique = Set(records.map { $0.str(key) }.filter { !$0.isEmpty })
        if unique.count <= 1 { return [] }
        return ["Tất cả"] + unique.sorted()
    }

    private var displayedRecords: [JSONRecord] {
        guard selectedBadgeFilter != "Tất cả", let key = schema.badgeKey else {
            return records
        }
        return records.filter { $0.str(key) == selectedBadgeFilter }
    }

    private var isPersonTable: Bool {
        schema.primaryKey == "ho_ten" || schema.primaryKey == "chu_ho" || schema.primaryKey == "nguoi_truc_chinh" || schema.primaryKey == "to_truong" || schema.primaryKey == "chu_phuong_tien"
    }

    var body: some View {
        VStack(spacing: 0) {
            if !availableBadgeFilters.isEmpty {
                filterBar
            }

            List {
                if let err = errorMsg {
                    ErrorBannerView(message: err) {
                        Task { await loadRecords() }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }

                // Count Strip
                if !records.isEmpty {
                    HStack {
                        Text("\(displayedRecords.count) bản ghi")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("Chạm để xem chi tiết • Vuốt trái để sửa/xóa")
                            .font(.caption2)
                            .foregroundColor(.secondary.opacity(0.8))
                    }
                    .listRowInsets(EdgeInsets(top: 6, leading: 18, bottom: 2, trailing: 18))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }

                if isLoading && records.isEmpty {
                    ForEach(0..<5, id: \.self) { _ in
                        ShimmerBox(height: 92, cornerRadius: 16)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                } else if displayedRecords.isEmpty {
                    EmptyStateView(
                        icon: schema.icon,
                        title: "Chưa có dữ liệu",
                        message: searchText.isEmpty ? "Chưa có bản ghi nào trong \(schema.title)." : "Không tìm thấy kết quả phù hợp với \"\(searchText)\".",
                        actionTitle: "Thêm bản ghi mới"
                    ) {
                        showCreate = true
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(Array(displayedRecords.enumerated()), id: \.offset) { _, rec in
                        recordCard(rec)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    recordToDelete = rec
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
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle(schema.title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Tìm trong \(schema.title)...")
        .onSubmit(of: .search) {
            Task { await loadRecords() }
        }
        .onChange(of: searchText) { newValue in
            if newValue.isEmpty {
                Task { await loadRecords() }
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Haptics.light()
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
            get: { detailRecord.map { IdentifiableRecord(record: $0) } },
            set: { detailRecord = $0?.record }
        )) { item in
            RecordDetailView(
                schema: schema,
                record: item.record,
                onEdit: {
                    let rec = item.record
                    detailRecord = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        editingRecord = rec
                    }
                },
                onDeleted: {
                    Task { await loadRecords() }
                }
            )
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
        .sheet(item: $printTarget) { req in
            PrintFormView(formType: req.formType, recordId: req.recordId)
        }
        .sheet(item: Binding(
            get: { ketNapTargetId.map { IdentifiableInt(id: $0) } },
            set: { ketNapTargetId = $0?.id }
        )) { item in
            ketNapSheet(id: item.id)
        }
        .sheet(item: Binding(
            get: { thoiDQTargetId.map { IdentifiableInt(id: $0) } },
            set: { thoiDQTargetId = $0?.id }
        )) { item in
            thoiDQSheet(id: item.id)
        }
        .alert(
            "Xác nhận xóa bản ghi?",
            isPresented: Binding(
                get: { recordToDelete != nil },
                set: { if !$0 { recordToDelete = nil } }
            )
        ) {
            Button("Hủy", role: .cancel) { recordToDelete = nil }
            Button("Xóa vĩnh viễn", role: .destructive) {
                if let rec = recordToDelete {
                    recordToDelete = nil
                    Task { await deleteRecord(rec) }
                }
            }
        } message: {
            Text("Hành động này không thể hoàn tác. Bạn có chắc muốn xóa bản ghi này khỏi máy chủ?")
        }
    }

    // MARK: - Filter Bar
    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(availableBadgeFilters, id: \.self) { label in
                    let isSelected = selectedBadgeFilter == label
                    Button {
                        Haptics.light()
                        selectedBadgeFilter = label
                    } label: {
                        Text(label)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(isSelected ? AppTheme.primary : AppTheme.surface)
                            .foregroundColor(isSelected ? .white : .primary)
                            .overlay(
                                Capsule().strokeBorder(isSelected ? Color.clear : AppTheme.border, lineWidth: 1)
                            )
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(AppTheme.background)
    }

    // MARK: - Record Card
    @ViewBuilder
    private func recordCard(_ rec: JSONRecord) -> some View {
        let recId = rec.int("id")
        let title = rec.str(schema.primaryKey).isEmpty ? "Bản ghi #\(recId)" : rec.str(schema.primaryKey)
        let sub = rec.str(schema.secondaryKey)
        let hasQuickActions = hasRowActions(rec)

        VStack(alignment: .leading, spacing: 10) {
            Button {
                Haptics.light()
                detailRecord = rec
            } label: {
                HStack(alignment: .top, spacing: 12) {
                    if isPersonTable {
                        InitialsAvatar(name: title, size: 42)
                    } else {
                        Image(systemName: schema.icon)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(AppTheme.primary)
                            .frame(width: 42, height: 42)
                            .background(AppTheme.primary.opacity(0.11))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        if !sub.isEmpty {
                            Text(sub)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }

                        // Extra context line for money or phone
                        if tableId == "dq_che_do" && rec.int("so_tien") > 0 {
                            Text(formatVND(rec.int("so_tien")))
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundColor(AppTheme.gold)
                        } else if !rec.str("so_dien_thoai").isEmpty {
                            Label(rec.str("so_dien_thoai"), systemImage: "phone.fill")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }

                    Spacer(minLength: 4)

                    if let badgeKey = schema.badgeKey {
                        let badgeVal = rec.str(badgeKey)
                        if !badgeVal.isEmpty {
                            StatusBadge(text: badgeVal, color: badgeColor(badgeVal))
                        }
                    }
                }
            }
            .buttonStyle(.plain)

            if hasQuickActions {
                Divider()
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        if tableId == "cong_dan" {
                            ActionPillButton(title: "Hồ sơ 360°", icon: "person.text.rectangle.fill", color: AppTheme.primary, isFilled: true) {
                                selectedCitizenId = recId
                            }
                        }
                        if tableId == "dq_nguon" && rec.str("trang_thai") != "Đã kết nạp" {
                            if rec.bool("cho_xa_thong_bao") {
                                ActionPillButton(title: "Nhận TB xã", icon: "envelope.badge.fill", color: AppTheme.warning, isFilled: true) {
                                    Task { await quickCommuneNotify(recId) }
                                }
                            } else {
                                ActionPillButton(title: "Kết nạp DQ", icon: "checkmark.shield.fill", color: AppTheme.primary, isFilled: true) {
                                    ketNapTargetId = recId
                                }
                            }
                        }
                        if tableId == "dq_ho_so" && rec.str("trang_thai") == "Đang phục vụ" {
                            ActionPillButton(title: "Thôi NV", icon: "person.badge.minus", color: AppTheme.warning) {
                                thoiDQReason = "Hoàn thành nghĩa vụ DQTV"
                                thoiDQTargetId = recId
                            }
                            ActionPillButton(title: "In Phiếu", icon: "printer.fill", color: AppTheme.info) {
                                printTarget = PrintRequest(formType: "dq_ket_nap", recordId: recId)
                            }
                        }
                        if tableId == "dq_trang_bi" && rec.str("tinh_trang") == "Đang sử dụng" {
                            ActionPillButton(title: "Thu hồi", icon: "arrow.uturn.backward", color: AppTheme.warning) {
                                Task { await quickThuHoi(recId) }
                            }
                        }
                        if ["lich_cong_tac", "van_ban_di_den", "lich_truc_tuan_tra"].contains(tableId) &&
                            !["Hoàn thành", "Đã hoàn thành"].contains(rec.str("trang_thai")) {
                            ActionPillButton(title: "Hoàn thành", icon: "checkmark.circle.fill", color: AppTheme.success, isFilled: true) {
                                Task { await quickComplete(recId) }
                            }
                        }
                        if tableId == "dq_che_do" && rec.str("trang_thai") == "Chưa chi" {
                            ActionPillButton(title: "Chốt chi", icon: "banknote.fill", color: AppTheme.success, isFilled: true) {
                                Task { await quickMarkPaid(recId) }
                            }
                        }
                    }
                }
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

    private func hasRowActions(_ rec: JSONRecord) -> Bool {
        if tableId == "cong_dan" { return true }
        if tableId == "dq_nguon" && rec.str("trang_thai") != "Đã kết nạp" { return true }
        if tableId == "dq_ho_so" && rec.str("trang_thai") == "Đang phục vụ" { return true }
        if tableId == "dq_trang_bi" && rec.str("tinh_trang") == "Đang sử dụng" { return true }
        if ["lich_cong_tac", "van_ban_di_den", "lich_truc_tuan_tra"].contains(tableId) &&
            !["Hoàn thành", "Đã hoàn thành"].contains(rec.str("trang_thai")) { return true }
        if tableId == "dq_che_do" && rec.str("trang_thai") == "Chưa chi" { return true }
        return false
    }

    private func badgeColor(_ val: String) -> Color {
        if val.contains("Hoàn thành") || val.contains("Đã chi") || val.contains("Đang phục vụ") || val.contains("Giỏi") || val.contains("Có mặt") || val.contains("Đã kết nạp") {
            return AppTheme.success
        }
        if val.contains("Chưa") || val.contains("Chờ") || val.contains("Vắng") || val.contains("Đang xử lý") {
            return AppTheme.warning
        }
        if val.contains("Khẩn") || val.contains("Mất") || val.contains("Hư hỏng") || val.contains("Kỷ luật") || val.contains("Không đạt") {
            return AppTheme.danger
        }
        return AppTheme.info
    }

    // MARK: - Workflow Sheets
    private func ketNapSheet(id: Int) -> some View {
        NavigationStack {
            Form {
                Section("Thông tin kết nạp vào Biên chế DQTV") {
                    Picker("Loại dân quân", selection: $ketNapLoai) {
                        Text("Dân quân tại chỗ").tag("Dân quân tại chỗ")
                        Text("Dân quân cơ động").tag("Dân quân cơ động")
                        Text("Dân quân thường trực").tag("Dân quân thường trực")
                        Text("Dân quân binh chủng").tag("Dân quân binh chủng")
                    }
                    TextField("Tổ chức / Tiểu đội", text: $ketNapToChuc)
                    Picker("Chức vụ", selection: $ketNapChucVu) {
                        Text("Chiến sĩ").tag("Chiến sĩ")
                        Text("Tổ trưởng").tag("Tổ trưởng")
                        Text("Tiểu đội trưởng").tag("Tiểu đội trưởng")
                        Text("Thôn đội phó").tag("Thôn đội phó")
                    }
                }
            }
            .navigationTitle("Kết nạp Dân quân")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { ketNapTargetId = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kết nạp") {
                        ketNapTargetId = nil
                        Task { await quickKetNap(id) }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func thoiDQSheet(id: Int) -> some View {
        NavigationStack {
            Form {
                Section("Lý do thôi nghĩa vụ DQTV") {
                    TextField("Nhập lý do...", text: $thoiDQReason, axis: .vertical)
                        .lineLimit(3...5)
                }
            }
            .navigationTitle("Thôi nghĩa vụ DQTV")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { thoiDQTargetId = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xác nhận") {
                        thoiDQTargetId = nil
                        Task { await quickThoiDQ(id) }
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - API Calls
    private func loadRecords() async {
        isLoading = true
        defer { isLoading = false }
        var items: [URLQueryItem] = []
        if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            items.append(URLQueryItem(name: "q", value: searchText.trimmingCharacters(in: .whitespaces)))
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
            router.showToast("Đã xóa bản ghi thành công.", style: .info)
            await loadRecords()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func quickCommuneNotify(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/workflow/commune-notify/\(tableId)/\(id)",
                method: "POST",
                body: ["so_tb_xa": "TB-XA-IOS", "noi_dung_tb_xa": "Cập nhật từ ứng dụng iOS"]
            )
            router.showToast("Đã ghi nhận Thông báo cấp xã.", style: .success)
            await loadRecords()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func quickKetNap(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/dq/ket-nap/\(id)",
                method: "POST",
                body: [
                    "loai_dan_quan": ketNapLoai,
                    "to_chuc": ketNapToChuc.isEmpty ? "Tiểu đội 1" : ketNapToChuc,
                    "chuc_vu": ketNapChucVu
                ]
            )
            router.showToast("Đã kết nạp vào biên chế Dân quân.", style: .success)
            await loadRecords()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func quickThoiDQ(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/dq/thoi-nghia-vu/\(id)",
                method: "POST",
                body: ["ly_do_thoi": thoiDQReason.isEmpty ? "Hoàn thành nghĩa vụ DQTV" : thoiDQReason]
            )
            router.showToast("Đã chuyển trạng thái Thôi nghĩa vụ DQTV.", style: .info)
            await loadRecords()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func quickThuHoi(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/trang-bi/thu-hoi/\(id)",
                method: "POST",
                body: ["tinh_trang": "Đã thu hồi"]
            )
            router.showToast("Đã thu hồi trang bị về kho.", style: .success)
            await loadRecords()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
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
            router.showToast("Đã đánh dấu hoàn thành.", style: .success)
            await loadRecords()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func quickMarkPaid(_ id: Int) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/che-do/mark-paid",
                method: "POST",
                body: ["ids": [id]]
            )
            router.showToast("Đã chốt chi trả phụ cấp.", style: .success)
            await loadRecords()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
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
