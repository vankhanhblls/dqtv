import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var auth: AuthManager
    @State private var statusMsg: String?
    @State private var showChangePass = false
    @State private var oldPassword = ""
    @State private var newPassword = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 44))
                            .foregroundColor(AppTheme.primary)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(auth.fullName.isEmpty ? auth.username : auth.fullName)
                                .font(.headline)
                            Text("Vai trò: \(auth.role) • dqtv.vankhanh2001.io.vn")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                if let msg = statusMsg {
                    Section {
                        Text(msg)
                            .font(.footnote)
                            .foregroundColor(AppTheme.primary)
                    }
                }

                Section("Trợ lý thông minh & Thống kê") {
                    NavigationLink {
                        AIChatView()
                    } label: {
                        Label("Trợ lý AI Gemini (Tra cứu & Thao tác)", systemImage: "sparkles")
                            .foregroundColor(AppTheme.primary)
                    }
                    NavigationLink {
                        StatisticsView()
                    } label: {
                        Label("Thống kê chuyên sâu & Độ tuổi", systemImage: "chart.pie.fill")
                            .foregroundColor(AppTheme.info)
                    }
                }

                if auth.isAdmin {
                    Section("Quản trị Hệ thống (Admin)") {
                        NavigationLink {
                            AdminUsersPermissionsView()
                        } label: {
                            Label("Tài khoản & Ma trận phân quyền", systemImage: "person.2.badge.key.fill")
                                .foregroundColor(AppTheme.primary)
                        }
                        NavigationLink {
                            SystemSettingsView()
                        } label: {
                            Label("Cài đặt Đơn vị, AI, API Dân cư & Sao lưu", systemImage: "gearshape.2.fill")
                                .foregroundColor(AppTheme.info)
                        }
                    }
                }

                Section("Công cụ Hệ thống & Liên thông") {
                    Button {
                        Task { await runAudit() }
                    } label: {
                        Label("Kiểm tra logic liên thông & Luật VN", systemImage: "checkmark.shield")
                    }

                    if auth.isAdmin {
                        Button {
                            Task { await runRepair() }
                        } label: {
                            Label("Tự động đồng bộ & Sửa lỗi liên thông", systemImage: "wrench.and.screwdriver")
                        }
                        Button {
                            Task { await sendAlerts() }
                        } label: {
                            Label("Gửi cảnh báo Telegram / Zalo OA", systemImage: "paperplane")
                        }
                    }

                    NavigationLink {
                        AuditLogsView()
                    } label: {
                        Label("Nhật ký thao tác hệ thống", systemImage: "clock.arrow.circlepath")
                    }
                }

                Section("Tài khoản & Bảo mật") {
                    Button {
                        showChangePass = true
                    } label: {
                        Label("Đổi mật khẩu", systemImage: "key.fill")
                    }

                    Button(role: .destructive) {
                        Task { await auth.logout() }
                    } label: {
                        Label("Đăng xuất", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Trợ lý & Cài đặt")
            .sheet(isPresented: $showChangePass) {
                NavigationStack {
                    Form {
                        SecureField("Mật khẩu cũ", text: $oldPassword)
                        SecureField("Mật khẩu mới (tối thiểu 4 ký tự)", text: $newPassword)
                    }
                    .navigationTitle("Đổi mật khẩu")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Hủy") { showChangePass = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Lưu") {
                                Task { await changePassword() }
                            }
                        }
                    }
                }
            }
        }
    }

    private func runAudit() async {
        do {
            let res = try await APIClient.shared.requestJSON("/api/tools/linkage-audit")
            let total = res.objectValue?.int("total_issues") ?? 0
            statusMsg = total == 0 ? "Hệ thống liên thông chuẩn, không phát hiện lỗi." : "Phát hiện \(total) vấn đề liên thông cần đồng bộ."
        } catch {
            statusMsg = error.localizedDescription
        }
    }

    private func runRepair() async {
        do {
            _ = try await APIClient.shared.requestJSON("/api/tools/linkage-repair", method: "POST")
            statusMsg = "Đã đồng bộ & sửa lỗi liên thông thành công."
        } catch {
            statusMsg = error.localizedDescription
        }
    }

    private func sendAlerts() async {
        do {
            _ = try await APIClient.shared.requestJSON("/api/notifications/send-alerts", method: "POST")
            statusMsg = "Đã gửi tổng hợp cảnh báo qua kênh đã cấu hình."
        } catch {
            statusMsg = error.localizedDescription
        }
    }

    private func changePassword() async {
        do {
            _ = try await APIClient.shared.requestJSON(
                "/api/auth/change-password",
                method: "POST",
                body: ["old_password": oldPassword, "new_password": newPassword]
            )
            oldPassword = ""
            newPassword = ""
            showChangePass = false
            statusMsg = "Đổi mật khẩu thành công."
        } catch {
            statusMsg = error.localizedDescription
        }
    }
}

struct AuditLogsView: View {
    @State private var logs: [JSONRecord] = []

    var body: some View {
        List {
            ForEach(Array(logs.enumerated()), id: \.offset) { _, log in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(log.str("hanh_dong")).font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(log.str("username")).font(.caption).foregroundColor(AppTheme.primary)
                    }
                    Text(log.str("chi_tiet")).font(.caption).foregroundColor(.secondary)
                    Text(log.str("thoi_gian")).font(.caption2).foregroundColor(.secondary)
                }
                .padding(.vertical, 2)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Nhật ký thao tác")
        .task {
            if let res = try? await APIClient.shared.requestJSON("/api/logs") {
                logs = res.arrayValue?.compactMap { $0.objectValue } ?? []
            }
        }
    }
}
