import SwiftUI
import UniformTypeIdentifiers

struct CitizenToolsView: View {
    @State private var selectedTab = 0
    @State private var nvqs17: [JSONRecord] = []
    @State private var nvqs1827: [JSONRecord] = []
    @State private var dqEligible: [JSONRecord] = []
    @State private var selectedIds: Set<Int> = []

    @State private var danCuItems: [JSONRecord] = []
    @State private var danCuSelected: Set<Int> = []
    @State private var danCuQuery = ""
    @State private var danCuAgeGroup = ""

    @State private var showExcelImporter = false
    @State private var shareURL: URL?
    @State private var statusMsg: String?
    @State private var errorMsg: String?

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $selectedTab) {
                Text("Rà soát tuổi").tag(0)
                Text("API Dân cư").tag(1)
                Text("Nhập Excel").tag(2)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(AppTheme.background)

            if selectedTab == 0 {
                ageScanView
            } else if selectedTab == 1 {
                danCuView
            } else {
                excelImportView
            }
        }
        .navigationTitle("Công cụ Công dân")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadAgeScan()
        }
        .fileImporter(isPresented: $showExcelImporter, allowedContentTypes: [.commaSeparatedText, .data]) { result in
            if case .success(let url) = result {
                Task { await importExcel(url) }
            }
        }
        .sheet(item: Binding(
            get: { shareURL.map { IdentifiableURL(url: $0) } },
            set: { shareURL = $0?.url }
        )) { item in
            ShareSheet(items: [item.url])
        }
    }

    private var ageScanView: some View {
        List {
            if let msg = statusMsg {
                Text(msg).font(.footnote).foregroundColor(AppTheme.primary)
            }
            if let err = errorMsg {
                Text(err).font(.footnote).foregroundColor(AppTheme.danger)
            }
            if !selectedIds.isEmpty {
                Section("Đưa hàng loạt vào nguồn (Đã chọn \(selectedIds.count))") {
                    Button("Đưa vào nguồn NVQS") {
                        Task { await bulkEnroll(target: "nvqs") }
                    }
                    .foregroundColor(AppTheme.primary)
                    Button("Đưa vào nguồn DQTV") {
                        Task { await bulkEnroll(target: "dq") }
                    }
                    .foregroundColor(AppTheme.info)
                }
            }
            citizenScanSection("Nam đủ 17 tuổi chưa ĐK NVQS", items: nvqs17)
            citizenScanSection("Nam 18–27 tuổi chưa vào NVQS", items: nvqs1827)
            citizenScanSection("Đủ tuổi tham gia DQTV (18–45)", items: dqEligible)
        }
        .listStyle(.insetGrouped)
        .refreshable { await loadAgeScan() }
    }

    @ViewBuilder
    private func citizenScanSection(_ title: String, items: [JSONRecord]) -> some View {
        Section("\(title) (\(items.count))") {
            if items.isEmpty {
                Text("Không có công dân nào").font(.caption).foregroundColor(.secondary)
            } else {
                ForEach(Array(items.enumerated()), id: \.offset) { _, c in
                    let cid = c.int("id")
                    Button {
                        if selectedIds.contains(cid) {
                            selectedIds.remove(cid)
                        } else {
                            selectedIds.insert(cid)
                        }
                    } label: {
                        HStack {
                            Image(systemName: selectedIds.contains(cid) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(selectedIds.contains(cid) ? AppTheme.primary : .secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(c.str("ho_ten")).font(.subheadline.weight(.semibold)).foregroundColor(.primary)
                                Text("NS: \(c.str("ngay_sinh")) • CCCD: \(c.str("cccd"))").font(.caption).foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
        }
    }

    private var danCuView: some View {
        List {
            if let msg = statusMsg {
                Text(msg).font(.footnote).foregroundColor(AppTheme.primary)
            }
            if let err = errorMsg {
                Text(err).font(.footnote).foregroundColor(AppTheme.danger)
            }
            Section("Tìm kiếm & Lọc từ API Dân cư") {
                TextField("Tìm họ tên, CCCD, mã hộ...", text: $danCuQuery)
                Picker("Nhóm tuổi", selection: $danCuAgeGroup) {
                    Text("Tất cả").tag("")
                    Text("Nam 17 tuổi").tag("nvqs_17")
                    Text("Nam 18–27 tuổi").tag("nvqs_18_27")
                    Text("Độ tuổi DQTV").tag("dq_18_45")
                }
                Button("Tải danh sách từ API Dân cư") {
                    Task { await loadDanCu() }
                }
                .foregroundColor(AppTheme.primary)
            }
            if !danCuSelected.isEmpty {
                Section {
                    Button("Nhập \(danCuSelected.count) công dân đã chọn vào Hồ sơ gốc") {
                        Task { await importSelectedDanCu() }
                    }
                    .foregroundColor(AppTheme.primary)
                    .fontWeight(.semibold)
                }
            }
            Section("Kết quả (\(danCuItems.count))") {
                ForEach(Array(danCuItems.enumerated()), id: \.offset) { idx, item in
                    Button {
                        if danCuSelected.contains(idx) {
                            danCuSelected.remove(idx)
                        } else {
                            danCuSelected.insert(idx)
                        }
                    } label: {
                        HStack {
                            Image(systemName: danCuSelected.contains(idx) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(danCuSelected.contains(idx) ? AppTheme.primary : .secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.str("ho_ten")).font(.subheadline.weight(.semibold)).foregroundColor(.primary)
                                Text("NS: \(item.str("ngay_sinh")) • CCCD: \(item.str("cccd"))").font(.caption).foregroundColor(.secondary)
                            }
                            Spacer()
                            if item.bool("already_exists") {
                                StatusBadge(text: "Đã có", color: .gray)
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private var excelImportView: some View {
        List {
            if let msg = statusMsg {
                Text(msg).font(.footnote).foregroundColor(AppTheme.primary)
            }
            if let err = errorMsg {
                Text(err).font(.footnote).foregroundColor(AppTheme.danger)
            }
            Section("Nhập hàng loạt Công dân từ Excel / CSV") {
                Button {
                    Task { await downloadTemplate() }
                } label: {
                    Label("Tải file Excel mẫu (Mau_Nhap_Cong_Dan.xlsx)", systemImage: "arrow.down.doc.fill")
                }
                Button {
                    showExcelImporter = true
                } label: {
                    Label("Chọn file .xlsx hoặc .csv để nhập", systemImage: "square.and.arrow.up.fill")
                        .foregroundColor(AppTheme.primary)
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func loadAgeScan() async {
        do {
            let res = try await APIClient.shared.requestJSON("/api/citizens/age-scan")
            if let obj = res.objectValue {
                nvqs17 = (obj["nvqs_17"]?.arrayValue ?? []).compactMap { $0.objectValue }
                nvqs1827 = (obj["nvqs_18_27"]?.arrayValue ?? []).compactMap { $0.objectValue }
                dqEligible = (obj["dq_eligible"]?.arrayValue ?? []).compactMap { $0.objectValue }
            }
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func bulkEnroll(target: String) async {
        do {
            let res = try await APIClient.shared.requestJSON(
                "/api/citizens/bulk-enroll",
                method: "POST",
                body: ["target": target, "citizen_ids": Array(selectedIds)]
            )
            let added = res.objectValue?.int("added") ?? 0
            selectedIds.removeAll()
            statusMsg = "Đã đưa \(added) công dân vào nguồn \(target.uppercased())."
            await loadAgeScan()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func loadDanCu() async {
        var q: [URLQueryItem] = []
        if !danCuQuery.isEmpty { q.append(URLQueryItem(name: "q", value: danCuQuery)) }
        if !danCuAgeGroup.isEmpty { q.append(URLQueryItem(name: "age_group", value: danCuAgeGroup)) }
        do {
            let res = try await APIClient.shared.requestJSON("/api/dan-cu/preview", queryItems: q)
            danCuItems = (res.objectValue?["items"]?.arrayValue ?? []).compactMap { $0.objectValue }
            danCuSelected.removeAll()
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func importSelectedDanCu() async {
        let chosen: [[String: Any]] = danCuSelected.compactMap { idx in
            guard idx < danCuItems.count else { return nil }
            let item = danCuItems[idx]
            var dict: [String: Any] = [:]
            for (k, v) in item { dict[k] = v.stringValue }
            return dict
        }
        do {
            let res = try await APIClient.shared.requestJSON(
                "/api/dan-cu/import-selected",
                method: "POST",
                body: ["items": chosen]
            )
            let ins = res.objectValue?.int("inserted") ?? 0
            let upd = res.objectValue?.int("updated") ?? 0
            statusMsg = "Đã nhập \(ins) mới, cập nhật \(upd) công dân từ API Dân cư."
            danCuSelected.removeAll()
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func downloadTemplate() async {
        do {
            shareURL = try await APIClient.shared.downloadFile("/api/citizens/template", suggestedName: "Mau_Nhap_Cong_Dan.xlsx")
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func importExcel(_ url: URL) async {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        do {
            let data = try Data(contentsOf: url)
            let res = try await APIClient.shared.uploadMultipart(
                "/api/citizens/import",
                fileData: data,
                fileName: url.lastPathComponent,
                mimeType: "application/octet-stream",
                fields: [:]
            )
            let ins = res.objectValue?.int("inserted") ?? 0
            let skip = res.objectValue?.int("skipped") ?? 0
            statusMsg = "Nhập thành công \(ins) công dân, bỏ qua \(skip)."
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
