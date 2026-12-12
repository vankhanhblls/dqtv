import SwiftUI

struct SystemSettingsView: View {
    @State private var settings: [String: String] = [:]
    @State private var geminiModels: [(id: String, name: String)] = [
        ("gemini-2.5-flash", "Gemini 2.5 Flash"),
        ("gemini-2.5-pro", "Gemini 2.5 Pro"),
        ("gemini-2.0-flash", "Gemini 2.0 Flash")
    ]
    @State private var isLoading = false
    @State private var statusMsg: String?
    @State private var errorMsg: String?
    @State private var shareURL: URL?

    var body: some View {
        Form {
            if let msg = statusMsg {
                Section {
                    Text(msg).font(.footnote).foregroundColor(AppTheme.primary)
                }
            }
            if let err = errorMsg {
                Section {
                    Text(err).font(.footnote).foregroundColor(AppTheme.danger)
                }
            }

            Section("Thông tin Đơn vị & Ký duyệt") {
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
            }

            Section("Định mức & Thời hạn phục vụ") {
                settingField("nam_hien_hanh", "Năm hiện hành")
                settingField("muc_tro_cap_ngay_cong", "Mức trợ cấp ngày công (VNĐ)")
                settingField("muc_an_huan_luyen", "Mức ăn huấn luyện (VNĐ)")
                settingField("thoi_han_phuc_vu_dq", "Thời hạn phục vụ DQ (năm)")
            }

            Section("Cấu hình Trợ lý AI Gemini") {
                settingField("gemini_api_key", "Gemini API Key")
                Picker("Model AI", selection: binding("gemini_model")) {
                    ForEach(geminiModels, id: \.id) { m in
                        Text(m.name).tag(m.id)
                    }
                }
                Button("Kiểm tra & Tải danh sách Model Gemini") {
                    Task { await testGeminiModels() }
                }
            }

            Section("Liên thông API Dân cư") {
                settingField("dan_cu_api_url", "URL API Dân cư")
                settingField("dan_cu_api_key", "X-API-Key Dân cư")
                settingField("dan_cu_per_page", "Số bản ghi / trang")
                Button("Kiểm tra kết nối API Dân cư") {
                    Task { await testDanCu() }
                }
            }

            Section("Kênh thông báo (Telegram / Zalo OA / Webhook)") {
                Toggle("Bật Telegram", isOn: boolBinding("telegram_enabled"))
                settingField("telegram_bot_token", "Telegram Bot Token")
                settingField("telegram_chat_id", "Telegram Chat ID")
                Toggle("Bật Zalo OA", isOn: boolBinding("zalo_enabled"))
                settingField("zalo_oa_access_token", "Zalo OA Access Token")
                settingField("zalo_user_id", "Zalo User ID")
                Toggle("Bật Webhook", isOn: boolBinding("webhook_enabled"))
                settingField("webhook_url", "Webhook URL")
                Button("Gửi thông báo thử nghiệm") {
                    Task { await testNotification() }
                }
            }

            Section("Tích hợp ngoài & Sao lưu dữ liệu") {
                HStack {
                    Text("External API Key")
                    Spacer()
                    Text(settings["external_api_key"] ?? "")
                        .font(.caption.monospaced())
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                Button("Cấp lại External API Key mới") {
                    Task { await rotateExternalKey() }
                }
                Button("Tải bản sao lưu toàn bộ dữ liệu (JSON)") {
                    Task { await downloadBackup() }
                }
                NavigationLink("Thư mục lưu trữ tài liệu máy chủ") {
                    ServerStorageBrowserView()
                }
            }
        }
        .navigationTitle("Cài đặt Hệ thống")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Lưu") {
                    Task { await saveSettings() }
                }
                .fontWeight(.semibold)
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

    private func settingField(_ key: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.caption).foregroundColor(.secondary)
            TextField(label, text: binding(key))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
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
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func saveSettings() async {
        do {
            _ = try await APIClient.shared.requestJSON("/api/settings", method: "PUT", body: settings)
            statusMsg = "Đã lưu cấu hình hệ thống thành công."
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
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
                statusMsg = "Đã tải \(geminiModels.count) model Gemini thành công."
                errorMsg = nil
            }
        } catch {
            errorMsg = error.localizedDescription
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
            statusMsg = "Kết nối API Dân cư thành công (\(total) nhân khẩu)."
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func testNotification() async {
        do {
            _ = try await APIClient.shared.requestJSON("/api/notifications/test", method: "POST", body: settings)
            statusMsg = "Đã gửi thông báo thử nghiệm."
            errorMsg = nil
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func rotateExternalKey() async {
        do {
            let res = try await APIClient.shared.requestJSON("/api/settings/rotate-external-key", method: "POST")
            if let key = res.objectValue?.str("external_api_key"), !key.isEmpty {
                settings["external_api_key"] = key
                statusMsg = "Đã cấp External API Key mới: \(key)"
            }
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    private func downloadBackup() async {
        do {
            let url = try await APIClient.shared.downloadFile("/api/backup/json", suggestedName: "Backup_ThonDoiTruong.json")
            shareURL = url
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}

struct ServerStorageBrowserView: View {
    @State private var currentUploadDir = ""
    @State private var currentPath = ""
    @State private var parentPath = ""
    @State private var roots: [(name: String, path: String)] = []
    @State private var folders: [(name: String, path: String)] = []
    @State private var newFolderName = ""
    @State private var statusMsg: String?
    @State private var errorMsg: String?

    var body: some View {
        List {
            Section("Đang lưu tại") {
                Text(currentUploadDir.isEmpty ? "Mặc định" : currentUploadDir)
                    .font(.caption.monospaced())
            }
            if let msg = statusMsg {
                Text(msg).font(.footnote).foregroundColor(AppTheme.primary)
            }
            if let err = errorMsg {
                Text(err).font(.footnote).foregroundColor(AppTheme.danger)
            }
            if !currentPath.isEmpty {
                Section("Thư mục hiện tại: \(currentPath)") {
                    if !parentPath.isEmpty {
                        Button(".. (Lên thư mục cha)") {
                            Task { await browse(parentPath) }
                        }
                    }
                    Button("Chọn thư mục này làm nơi lưu tài liệu") {
                        Task { await selectFolder(currentPath) }
                    }
                    .foregroundColor(AppTheme.primary)
                    HStack {
                        TextField("Tên thư mục mới...", text: $newFolderName)
                        Button("Tạo") {
                            Task { await createFolder() }
                        }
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
                    }
                }
            }
        }
        .navigationTitle("Lưu trữ máy chủ")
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
            statusMsg = "Đã tạo thư mục mới."
            await browse(currentPath)
        } catch {
            errorMsg = error.localizedDescription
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
            statusMsg = "Đã đổi thư mục lưu tài liệu thành công."
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
