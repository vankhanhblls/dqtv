import SwiftUI
import UniformTypeIdentifiers

struct CitizenToolsView: View {
    @EnvironmentObject var router: AppRouter

    @State private var selectedTab = 0
    @State private var nvqs17: [JSONRecord] = []
    @State private var nvqs1827: [JSONRecord] = []
    @State private var dqEligible: [JSONRecord] = []
    @State private var selectedIds: Set<Int> = []
    @State private var isLoadingScan = true

    @State private var danCuItems: [JSONRecord] = []
    @State private var danCuSelected: Set<Int> = []
    @State private var danCuQuery = ""
    @State private var danCuAgeGroup = ""
    @State private var isLoadingDanCu = false

    @State private var showExcelImporter = false
    @State private var isImportingExcel = false
    @State private var shareURL: URL?
    @State private var errorMsg: String?

    var body: some View {
        ZStack(alignment: .bottom) {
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

            // Sticky Floating Selection Bar
            if selectedTab == 0 && !selectedIds.isEmpty {
                floatingAgeBar
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if selectedTab == 1 && !danCuSelected.isEmpty {
                floatingDanCuBar
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: selectedIds.count)
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: danCuSelected.count)
        .background(AppTheme.background.ignoresSafeArea())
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

    // MARK: - Tab 1: Age Scan
    private var ageScanView: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                if let err = errorMsg {
                    ErrorBannerView(message: err) { Task { await loadAgeScan() } }
                }

                // Summary Strip
                HStack(spacing: 10) {
                    miniAgePill("Nam 17t", count: nvqs17.count, color: AppTheme.warning)
                    miniAgePill("Nam 18-27t", count: nvqs1827.count, color: AppTheme.gold)
                    miniAgePill("DQTV 18-45t", count: dqEligible.count, color: AppTheme.primary)
                }

                if isLoadingScan && nvqs17.isEmpty && nvqs1827.isEmpty && dqEligible.isEmpty {
                    ShimmerBox(height: 150, cornerRadius: 16)
                    ShimmerBox(height: 150, cornerRadius: 16)
                } else {
                    citizenScanCard("Nam đủ 17 tuổi chưa ĐK NVQS", icon: "17.circle.fill", color: AppTheme.warning, items: nvqs17)
                    citizenScanCard("Nam 18–27 tuổi chưa vào NVQS", icon: "star.circle.fill", color: AppTheme.gold, items: nvqs1827)
                    citizenScanCard("Đủ tuổi tham gia DQTV (18–45)", icon: "shield.checkered", color: AppTheme.primary, items: dqEligible)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, selectedIds.isEmpty ? 24 : 96)
        }
        .refreshable { await loadAgeScan() }
    }

    private func miniAgePill(_ label: String, count: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundColor(color)
            Text(label)
                .font(.caption2.weight(.medium))
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(AppTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private func citizenScanCard(_ title: String, icon: String, color: Color, items: [JSONRecord]) -> some View {
        let ids = items.map { $0.int("id") }
        let allSelected = !ids.isEmpty && ids.allSatisfy { selectedIds.contains($0) }

        SectionCard(
            title: "\(title) (\(items.count))",
            icon: icon,
            accent: color,
            trailing: items.isEmpty ? nil : AnyView(
                Button(allSelected ? "Bỏ chọn" : "Chọn hết") {
                    Haptics.light()
                    if allSelected {
                        ids.forEach { selectedIds.remove($0) }
                    } else {
                        ids.forEach { selectedIds.insert($0) }
                    }
                }
                .font(.caption.weight(.bold))
                .foregroundColor(color)
            )
        ) {
            if items.isEmpty {
                Text("Không có công dân nào trong nhóm này.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 8) {
                    ForEach(Array(items.enumerated()), id: \.offset) { idx, c in
                        let cid = c.int("id")
                        let isSel = selectedIds.contains(cid)
                        if idx > 0 { Divider() }
                        Button {
                            Haptics.light()
                            if isSel { selectedIds.remove(cid) } else { selectedIds.insert(cid) }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: isSel ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundColor(isSel ? color : .secondary.opacity(0.6))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(c.str("ho_ten"))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(.primary)
                                    Text("NS: \(c.str("ngay_sinh")) • CCCD: \(c.str("cccd"))")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            .padding(.vertical, 2)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var floatingAgeBar: some View {
        HStack(spacing: 10) {
            Text("Đã chọn \(selectedIds.count)")
                .font(.caption.weight(.bold))
                .foregroundColor(.primary)
            Spacer()
            Button {
                Task { await bulkEnroll(target: "nvqs") }
            } label: {
                Text("Vào NVQS")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(AppTheme.heroGradient)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
            }
            Button {
                Task { await bulkEnroll(target: "dq") }
            } label: {
                Text("Vào DQTV")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(AppTheme.info)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(AppTheme.primary.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.black.opacity(0.14), radius: 14, x: 0, y: 6)
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    // MARK: - Tab 2: API Dan Cu
    private var danCuView: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                if let err = errorMsg {
                    ErrorBannerView(message: err)
                }

                SectionCard(title: "Truy vấn API Dân cư quốc gia / xã", icon: "network", accent: AppTheme.info) {
                    VStack(spacing: 12) {
                        TextField("Tìm họ tên, CCCD, mã hộ...", text: $danCuQuery)
                            .padding(12)
                            .background(AppTheme.surfaceSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                        HStack {
                            Text("Nhóm độ tuổi")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                            Picker("Nhóm tuổi", selection: $danCuAgeGroup) {
                                Text("Tất cả").tag("")
                                Text("Nam 17 tuổi").tag("nvqs_17")
                                Text("Nam 18–27 tuổi").tag("nvqs_18_27")
                                Text("Độ tuổi DQTV").tag("dq_18_45")
                            }
                            .pickerStyle(.menu)
                        }

                        Button {
                            Task { await loadDanCu() }
                        } label: {
                            HStack {
                                if isLoadingDanCu {
                                    ProgressView().tint(.white)
                                } else {
                                    Image(systemName: "arrow.down.circle.fill")
                                    Text("Tải danh sách từ API Dân cư")
                                        .font(.subheadline.weight(.bold))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(AppTheme.heroGradient)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .disabled(isLoadingDanCu)
                    }
                }

                if !danCuItems.isEmpty {
                    SectionCard(title: "Kết quả API Dân cư (\(danCuItems.count))", icon: "person.2.fill", accent: AppTheme.primary) {
                        VStack(spacing: 10) {
                            ForEach(Array(danCuItems.enumerated()), id: \.offset) { idx, item in
                                let isSel = danCuSelected.contains(idx)
                                if idx > 0 { Divider() }
                                Button {
                                    Haptics.light()
                                    if isSel { danCuSelected.remove(idx) } else { danCuSelected.insert(idx) }
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: isSel ? "checkmark.circle.fill" : "circle")
                                            .font(.title3)
                                            .foregroundColor(isSel ? AppTheme.primary : .secondary.opacity(0.6))
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.str("ho_ten"))
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundColor(.primary)
                                            Text("NS: \(item.str("ngay_sinh")) • CCCD: \(item.str("cccd"))")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        if item.bool("already_exists") {
                                            StatusBadge(text: "Đã có", color: .secondary)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, danCuSelected.isEmpty ? 24 : 96)
        }
    }

    private var floatingDanCuBar: some View {
        HStack {
            Text("Đã chọn \(danCuSelected.count) nhân khẩu")
                .font(.caption.weight(.bold))
            Spacer()
            Button {
                Task { await importSelectedDanCu() }
            } label: {
                Label("Nhập vào Hồ sơ gốc", systemImage: "square.and.arrow.down.fill")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(AppTheme.heroGradient)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(AppTheme.primary.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.black.opacity(0.14), radius: 14, x: 0, y: 6)
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    // MARK: - Tab 3: Excel Import
    private var excelImportView: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                if let err = errorMsg {
                    ErrorBannerView(message: err)
                }

                SectionCard(
                    title: "Nhập Công dân từ Excel / CSV",
                    subtitle: "Hỗ trợ định dạng .xlsx và .csv chuẩn cột hệ thống",
                    icon: "tablecells.fill",
                    accent: AppTheme.primary
                ) {
                    VStack(spacing: 14) {
                        VStack(spacing: 10) {
                            Image(systemName: "doc.badge.arrow.up.fill")
                                .font(.system(size: 38))
                                .foregroundColor(AppTheme.primary)
                            Text("Chọn tệp Excel danh sách công dân")
                                .font(.subheadline.weight(.bold))
                            Text("Tải file mẫu trước để điền đúng tên cột, sau đó tải lên để tự động đồng bộ hàng loạt.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                        .padding(.horizontal, 12)
                        .background(AppTheme.surfaceSecondary.opacity(0.65))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        Button {
                            Haptics.light()
                            showExcelImporter = true
                        } label: {
                            HStack {
                                if isImportingExcel {
                                    ProgressView().tint(.white)
                                } else {
                                    Image(systemName: "square.and.arrow.up.fill")
                                    Text("Chọn file .xlsx / .csv để nhập")
                                        .font(.subheadline.weight(.bold))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(AppTheme.heroGradient)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        }
                        .disabled(isImportingExcel)

                        Button {
                            Task { await downloadTemplate() }
                        } label: {
                            Label("Tải file Excel mẫu (Mau_Nhap_Cong_Dan.xlsx)", systemImage: "arrow.down.doc.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(AppTheme.info.opacity(0.12))
                                .foregroundColor(AppTheme.info)
                                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
    }

    // MARK: - API Calls
    private func loadAgeScan() async {
        isLoadingScan = true
        defer { isLoadingScan = false }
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
            router.showToast("Đã đưa \(added) công dân vào nguồn \(target.uppercased()).", style: .success)
            await loadAgeScan()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func loadDanCu() async {
        isLoadingDanCu = true
        defer { isLoadingDanCu = false }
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
            router.showToast("Đã nhập \(ins) mới, cập nhật \(upd) công dân.", style: .success)
            danCuSelected.removeAll()
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func downloadTemplate() async {
        do {
            shareURL = try await APIClient.shared.downloadFile("/api/citizens/template", suggestedName: "Mau_Nhap_Cong_Dan.xlsx")
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func importExcel(_ url: URL) async {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }
        isImportingExcel = true
        defer { isImportingExcel = false }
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
            router.showToast("Nhập thành công \(ins) công dân (bỏ qua \(skip)).", style: .success)
            errorMsg = nil
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }
}
