import SwiftUI
import UIKit

struct SystemSettingsView: View {
    @EnvironmentObject var router: AppRouter

    @State private var settings: [String: String] = [:]
    @State private var geminiModels: [(id: String, name: String)] = [
        ("gemini-2.5-flash", "Gemini 2.5 Flash"),
        ("gemini-2.5-pro", "Gemini 2.5 Pro"),
        ("gemini-2.0-flash", "Gemini 2.0 Flash")
    ]
    @State private var isLoading = true
    @State private var isSaving = false
    @State private var errorMsg: String?
    @State private var shareURL: URL?

    var body: some View {
        Form {
            if let err = errorMsg {
                Section {
                    ErrorBannerView(message: err)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }

            Section {
                settingField("ten_tinh", "Tên Tỉnh / TP")
                settingField("ten_huyen", "Tên Huyện / Quận")
                settingField("ten_xa", "Tên UBND Xã / Phường")
                settingField("ten_ban_chqs", "Tên Ban CHQS Xã")
                settingField("ten_thon", "Tên Thôn đội")
                settingField("dia_danh", "Địa danh ký văn bản")
                settingField("ten_thon_doi_truong", "Thôn đội trưởng")
                settingField("ten_thon_doi_pho", "Thôn đội phó")
                settingField("ten_chi_huy_truong_xa", "Chỉ huy trưởng xã")
                settingField("so_dien_thoai_truc", "SĐT trực ban")
            } header: {
                Label("Thông tin Đơn vị & Ký duyệt", systemImage: "building.2.fill")
            }

            Section {
                settingField("nam_hien_hanh", "Năm hiện hành")
                settingField("muc_tro_cap_ngay_cong", "Mức trợ cấp ngày công (VNĐ)")
                settingField("muc_an_huan_luyen", "Mức ăn huấn luyện (VNĐ)")
                settingField("thoi_han_phuc_vu_dq", "Thời hạn phục vụ DQ (năm)")
            } header: {
                Label("Định mức & Thời hạn phục vụ", systemImage: "banknote.fill")
            }

            Section {
                settingField("gemini_api_key", "Gemini API Key", isSecure: true)
                Picker("Model AI", selection: binding("gemini_model")) {
                    ForEach(geminiModels, id: \.id) { m in
                        Text(m.name).tag(m.id)
                    }
                }
                Button {
                    Task { await testGeminiModels() }
                } label: {
                    Label("Kiểm tra & Tải danh sách Model Gemini", systemImage: "sparkles")
                        .foregroundColor(AppTheme.primary)
                }
            } header: {
                Label("Cấu hình Trợ lý AI Gemini", systemImage: "cpu.fill")
            }

            Section {
                settingField("dan_cu_api_url", "URL API Dân cư")
                settingField("dan_cu_api_key", "X-API-Key Dân cư", isSecure: true)
                settingField("dan_cu_per_page", "Số bản ghi / trang")
                Button {
                    Task { await testDanCu() }
                } label: {
                    Label("Kiểm tra kết nối API Dân cư", systemImage: "network")
                        .foregroundColor(AppTheme.info)
                }
            } header: {
                Label("Liên thông API Dân cư", systemImage: "link")
            }

            Section {
                Toggle("Bật Telegram", isOn: boolBinding("telegram_enabled")).tint(AppTheme.primary)
                if settings["telegram_enabled"] == "1" {
                    settingField("telegram_bot_token", "Telegram Bot Token", isSecure: true)
                    settingField("telegram_chat_id", "Telegram Chat ID")
                }

                Toggle("Bật Zalo OA", isOn: boolBinding("zalo_enabled")).tint(AppTheme.primary)
                if settings["zalo_enabled"] == "1" {
                    settingField("zalo_oa_access_token", "Zalo OA Access Token", isSecure: true)
                    settingField("zalo_user_id", "Zalo User ID")
                }

                Toggle("Bật Webhook", isOn: boolBinding("webhook_enabled")).tint(AppTheme.primary)
                if settings["webhook_enabled"] == "1" {
                    settingField("webhook_url", "Webhook URL")
                }

                Button {
                    Task { await testNotification() }
                } label: {
                    Label("Gửi thông báo thử nghiệm", systemImage: "paperplane.fill")
                        .foregroundColor(AppTheme.primary)
                }
            } header: {
                Label("Kênh thông báo (Telegram / Zalo / Webhook)", systemImage: "bell.badge.fill")
            }

            Section {
                HStack {
                    Text("External API Key")
                        .font(.subheadline)
                    Spacer()
                    Text(settings["external_api_key"] ?? "Chưa cấp")
                        .font(.caption.monospaced())
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                    if let key = settings["external_api_key"], !key.isEmpty {
                        Button {
                            UIPasteboard.general.string = key
                            router.showToast("Đã sao chép External API Key.", style: .info)
                        } label: {
                            Image(systemName: "doc.on.doc")
                                .font(.caption)
                                .foregroundColor(AppTheme.primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                Button {
                    Task { await rotateExternalKey() }
                } label: {
                    Label("Cấp lại External API Key mới", systemImage: "key.radiowaves.forward.fill")
                }
                Button {
                    Task { await downloadBackup() }
                } label: {
                    Label("Tải bản sao lưu toàn bộ dữ liệu (JSON)", systemImage: "arrow.down.doc.fill")
                        .foregroundColor(AppTheme.primary)
                }
                NavigationLink {
                    ServerStorageBrowserView()
                } label: {
                    Label("Thư mục lưu trữ tài liệu máy chủ", systemImage: "externaldrive.fill")
                }
            } header: {
                Label("Tích hợp ngoài & Sao lưu", systemImage: "externaldrive.badge.checkmark")
            }
        }
        .navigationTitle("Cài đặt Hệ thống")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await saveSettings() }
                } label: {
                    if isSaving {
                        ProgressView()
                    } else {
                        Text("Lưu").fontWeight(.bold)
                    }
                }
                .disabled(isSaving)
            }
        }
        .task {
            await loadSettings()
        }
        .sheet(item: Binding(
            get: { shareURL.map { IdentifiableURL(url: $0) } },
            set: { shareURL = $0?.url }
        )) { item in
            ShareSheet(items: [item.url])
        }
    }

    private func settingField(_ key: String, _ label: String, isSecure: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundColor(.secondary)
            if isSecure {
                SecureField(label, text: binding(key))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } else {
                TextField(label, text: binding(key))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        }
        .padding(.vertical, 2)
    }

    private func binding(_ key: String) -> Binding<String> {
        Binding(
            get: { settings[key] ?? "" },
            set: { settings[key] = $0 }
        )
    }

    private func boolBinding(_ key: String) -> Binding<Bool> {
        Binding(
            get: { settings[key] == "1" },
            set: { settings[key] = $0 ? "1" : "0" }
        )
    }

    private func loadSettings() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let res = try await APIClient.shared.requestJSON("/api/settings")
            if let obj = res.objectValue {
                var map: [String: String] = [:]
                for (k, v) in obj { map[k] = v.stringValue }
                settings = map
            }
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func saveSettings() async {
        isSaving = true
        defer { isSaving = false }
        do {
            _ = try await APIClient.shared.requestJSON("/api/settings", method: "PUT", body: settings)
            router.showToast("Đã lưu cấu hình hệ thống thành công.", style: .success)
            errorMsg = nil
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func testGeminiModels() async {
        do {
            let res = try await APIClient.shared.requestJSON(
                "/api/ai/models",
                method: "POST",
                body: ["api_key": settings["gemini_api_key"] ?? ""]
            )
            if let obj = res.objectValue, let arr = obj["models"]?.arrayValue {
                geminiModels = arr.compactMap {
                    guard let m = $0.objectValue else { return nil }
                    return (m.str("id"), m.str("name"))
                }
                router.showToast("Đã tải \(geminiModels.count) model Gemini thành công.", style: .success)
                errorMsg = nil
            }
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func testDanCu() async {
        do {
            let res = try await APIClient.shared.requestJSON(
                "/api/dan-cu/test",
                method: "POST",
                body: [
                    "dan_cu_api_url": settings["dan_cu_api_url"] ?? "",
                    "dan_cu_api_key": settings["dan_cu_api_key"] ?? "",
                    "dan_cu_per_page": Int(settings["dan_cu_per_page"] ?? "100") ?? 100
                ]
            )
            let total = res.objectValue?.int("total") ?? 0
            router.showToast("Kết nối API Dân cư thành công (\(total) nhân khẩu).", style: .success)
            errorMsg = nil
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func testNotification() async {
        do {
            _ = try await APIClient.shared.requestJSON("/api/notifications/test", method: "POST", body: settings)
            router.showToast("Đã gửi thông báo thử nghiệm.", style: .success)
            errorMsg = nil
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func rotateExternalKey() async {
        do {
            let res = try await APIClient.shared.requestJSON("/api/settings/rotate-external-key", method: "POST")
            if let key = res.objectValue?.str("external_api_key"), !key.isEmpty {
                settings["external_api_key"] = key
                router.showToast("Đã cấp External API Key mới.", style: .success)
            }
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func downloadBackup() async {
        do {
            let url = try await APIClient.shared.downloadFile("/api/backup/json", suggestedName: "Backup_ThonDoiTruong.json")
            shareURL = url
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }
}

struct ServerStorageBrowserView: View {
    @EnvironmentObject var router: AppRouter

    @State private var currentUploadDir = ""
    @State private var currentPath = ""
    @State private var parentPath = ""
    @State private var roots: [(name: String, path: String)] = []
    @State private var folders: [(name: String, path: String)] = []
    @State private var newFolderName = ""
    @State private var errorMsg: String?

    var body: some View {
        List {
            Section("Thư mục lưu trữ hiện hành") {
                HStack(spacing: 10) {
                    Image(systemName: "externaldrive.fill.badge.checkmark")
                        .foregroundColor(AppTheme.primary)
                    Text(currentUploadDir.isEmpty ? "Mặc định máy chủ" : currentUploadDir)
                        .font(.caption.monospaced())
                        .foregroundColor(.primary)
                }
            }
            if let err = errorMsg {
                Section {
                    ErrorBannerView(message: err)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }
            if !currentPath.isEmpty {
                Section("Đang xem: \(currentPath)") {
                    if !parentPath.isEmpty {
                        Button {
                            Task { await browse(parentPath) }
                        } label: {
                            Label("Lên thư mục cha (..)", systemImage: "arrow.up.doc")
                        }
                    }
                    Button {
                        Task { await selectFolder(currentPath) }
                    } label: {
                        Label("Chọn thư mục này làm nơi lưu tài liệu", systemImage: "checkmark.circle.fill")
                            .foregroundColor(AppTheme.primary)
                            .fontWeight(.semibold)
                    }
                    HStack {
                        TextField("Tên thư mục mới...", text: $newFolderName)
                        Button("Tạo") {
                            Task { await createFolder() }
                        }
                        .fontWeight(.semibold)
                        .disabled(newFolderName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
            Section(currentPath.isEmpty ? "Ổ đĩa / Gốc máy chủ" : "Thư mục con") {
                let items = currentPath.isEmpty ? roots : folders
                ForEach(items, id: \.path) { item in
                    Button {
                        Task { await browse(item.path) }
                    } label: {
                        Label(item.name, systemImage: "folder.fill")
                            .foregroundColor(.primary)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Lưu trữ máy chủ")
        .navigationBarTitleDisplayMode(.inline)
        .task { await browse("") }
    }

    private func browse(_ path: String) async {
        do {
            let q = path.isEmpty ? [] : [URLQueryItem(name: "path", value: path)]
            let res = try await APIClient.shared.requestJSON("/api/admin/storage/browse", queryItems: q)
            if let obj = res.objectValue {
                currentUploadDir = obj.str("current_upload_dir")
                currentPath = obj.str("path")
                parentPath = obj.str("parent")
                roots = (obj["roots"]?.arrayValue ?? []).compactMap {
                    guard let o = $0.objectValue else { return nil }
                    return (o.str("name"), o.str("path"))
                }
                folders = (obj["folders"]?.arrayValue ?? []).compactMap {
                    guard let o = $0.objectValue else { return nil }
                    return (o.str("name"), o.str("path"))
                }
            }
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func createFolder() async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/admin/storage/mkdir",
                method: "POST",
                body: ["parent_path": currentPath, "folder_name": newFolderName]
            )
            newFolderName = ""
            router.showToast("Đã tạo thư mục mới.", style: .success)
            await browse(currentPath)
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func selectFolder(_ path: String) async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/admin/storage/select",
                method: "POST",
                body: ["path": path]
            )
            currentUploadDir = path
            router.showToast("Đã đổi thư mục lưu tài liệu thành công.", style: .success)
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }
}
