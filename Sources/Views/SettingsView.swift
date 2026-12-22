import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var router: AppRouter
    @AppStorage("app_color_scheme") private var colorSchemeRaw: String = AppColorSchemeOption.system.rawValue

    @State private var showChangePass = false
    @State private var showLogoutConfirm = false
    @State private var oldPassword = ""
    @State private var newPassword = ""
    @State private var isBusyAction = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    // Profile Hero Card
                    HStack(spacing: 14) {
                        InitialsAvatar(
                            name: auth.fullName.isEmpty ? auth.username : auth.fullName,
                            size: 56,
                            tint: AppTheme.goldSoft
                        )
                        VStack(alignment: .leading, spacing: 4) {
                            Text(auth.fullName.isEmpty ? auth.username : auth.fullName)
                                .font(.headline.weight(.bold))
                                .foregroundColor(.white)
                            Text("@\(auth.username) • \(auth.isAdmin ? "Quản trị viên" : auth.role)")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.84))
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 6, height: 6)
                                Text("dqtv.vankhanh2001.io.vn")
                                    .font(.caption2.monospaced())
                                    .foregroundColor(.white.opacity(0.9))
                            }
                            .padding(.top, 2)
                        }
                        Spacer()
                    }
                    .padding(18)
                    .background(AppTheme.heroGradient)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusLarge, style: .continuous))
                    .shadow(color: AppTheme.primaryDeep.opacity(0.24), radius: 12, x: 0, y: 5)

                    // Featured AI & Analytics Cards
                    VStack(spacing: 10) {
                        EditorialSectionHeader(title: "Trợ lý thông minh & Phân tích", icon: "sparkles", color: AppTheme.gold)

                        HStack(spacing: 12) {
                            NavigationLink {
                                AIChatView()
                            } label: {
                                ModuleTileCard(
                                    title: "Trợ lý AI Gemini",
                                    subtitle: "Tra cứu, tóm tắt & thao tác giọng lệnh",
                                    icon: "sparkles",
                                    color: AppTheme.primary
                                )
                            }
                            .buttonStyle(.plain)

                            NavigationLink {
                                StatisticsView()
                            } label: {
                                ModuleTileCard(
                                    title: "Biểu đồ Thống kê",
                                    subtitle: "Độ tuổi, biên chế, huấn luyện & phụ cấp",
                                    icon: "chart.pie.fill",
                                    color: AppTheme.info
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Appearance Switcher
                    SectionCard(title: "Giao diện hiển thị", icon: "paintbrush.fill", accent: AppTheme.indigo) {
                        Picker("Giao diện", selection: $colorSchemeRaw) {
                            ForEach(AppColorSchemeOption.allCases) { opt in
                                Text(opt.label).tag(opt.rawValue)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    // Admin Panel
                    if auth.isAdmin {
                        SectionCard(title: "Quản trị Hệ thống (Admin)", icon: "lock.shield.fill", accent: AppTheme.primary) {
                            VStack(spacing: 0) {
                                NavigationLink {
                                    AdminUsersPermissionsView()
                                } label: {
                                    settingsRow(
                                        icon: "person.2.badge.key.fill",
                                        color: AppTheme.primary,
                                        title: "Tài khoản & Ma trận phân quyền",
                                        subtitle: "Tạo cán bộ, đặt lại mật khẩu, phân quyền"
                                    )
                                }
                                .buttonStyle(.plain)

                                Divider().padding(.vertical, 10)

                                NavigationLink {
                                    SystemSettingsView()
                                } label: {
                                    settingsRow(
                                        icon: "gearshape.2.fill",
                                        color: AppTheme.info,
                                        title: "Cài đặt Đơn vị, AI & Sao lưu",
                                        subtitle: "Thông tin xã/thôn, Gemini, API Dân cư, Backup"
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // System & Linkage Tools
                    SectionCard(title: "Công cụ Hệ thống & Liên thông", icon: "wrench.and.screwdriver.fill", accent: AppTheme.teal) {
                        VStack(spacing: 0) {
                            Button {
                                Task { await runAudit() }
                            } label: {
                                settingsRow(
                                    icon: "checkmark.shield.fill",
                                    color: AppTheme.success,
                                    title: "Kiểm tra logic liên thông & Luật VN",
                                    subtitle: "Quét sai lệch giữa Công dân, DQTV & NVQS"
                                )
                            }
                            .buttonStyle(.plain)
                            .disabled(isBusyAction)

                            if auth.isAdmin {
                                Divider().padding(.vertical, 10)

                                Button {
                                    Task { await runRepair() }
                                } label: {
                                    settingsRow(
                                        icon: "arrow.triangle.2.circlepath.circle.fill",
                                        color: AppTheme.warning,
                                        title: "Tự động đồng bộ & Sửa lỗi liên thông",
                                        subtitle: "Khớp hồ sơ gốc và cập nhật liên kết"
                                    )
                                }
                                .buttonStyle(.plain)
                                .disabled(isBusyAction)

                                Divider().padding(.vertical, 10)

                                Button {
                                    Task { await sendAlerts() }
                                } label: {
                                    settingsRow(
                                        icon: "paperplane.fill",
                                        color: AppTheme.info,
                                        title: "Gửi cảnh báo Telegram / Zalo OA",
                                        subtitle: "Đẩy tổng hợp cảnh báo qua kênh đã cấu hình"
                                    )
                                }
                                .buttonStyle(.plain)
                                .disabled(isBusyAction)
                            }

                            Divider().padding(.vertical, 10)

                            NavigationLink {
                                AuditLogsView()
                            } label: {
                                settingsRow(
                                    icon: "clock.arrow.circlepath",
                                    color: AppTheme.indigo,
                                    title: "Nhật ký thao tác hệ thống",
                                    subtitle: "Lịch sử thay đổi dữ liệu của cán bộ"
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Account & Security
                    SectionCard(title: "Tài khoản & Bảo mật", icon: "key.fill", accent: AppTheme.warning) {
                        VStack(spacing: 0) {
                            Button {
                                Haptics.light()
                                showChangePass = true
                            } label: {
                                settingsRow(
                                    icon: "key.fill",
                                    color: AppTheme.primary,
                                    title: "Đổi mật khẩu",
                                    subtitle: "Cập nhật mật khẩu đăng nhập định kỳ"
                                )
                            }
                            .buttonStyle(.plain)

                            Divider().padding(.vertical, 10)

                            Button {
                                Haptics.warning()
                                showLogoutConfirm = true
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "rectangle.portrait.and.arrow.right")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(AppTheme.danger)
                                        .frame(width: 36, height: 36)
                                        .background(AppTheme.danger.opacity(0.12))
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    Text("Đăng xuất khỏi thiết bị")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(AppTheme.danger)
                                    Spacer()
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Trợ lý & Cài đặt")
            .sheet(isPresented: $showChangePass) {
                NavigationStack {
                    Form {
                        Section("Đổi mật khẩu tài khoản") {
                            SecureField("Mật khẩu cũ", text: $oldPassword)
                            SecureField("Mật khẩu mới (tối thiểu 4 ký tự)", text: $newPassword)
                        }
                    }
                    .navigationTitle("Đổi mật khẩu")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Hủy") { showChangePass = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Lưu") {
                                Task { await changePassword() }
                            }
                            .fontWeight(.bold)
                            .disabled(oldPassword.isEmpty || newPassword.count < 4)
                        }
                    }
                }
                .presentationDetents([.medium])
            }
            .alert("Đăng xuất khỏi hệ thống?", isPresented: $showLogoutConfirm) {
                Button("Hủy", role: .cancel) {}
                Button("Đăng xuất", role: .destructive) {
                    Task { await auth.logout() }
                }
            } message: {
                Text("Phiên làm việc hiện tại sẽ được đóng an toàn.")
            }
        }
    }

    private func settingsRow(icon: String, color: Color, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(color)
                .frame(width: 36, height: 36)
                .background(color.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundColor(.secondary.opacity(0.5))
        }
    }

    private func runAudit() async {
        isBusyAction = true
        defer { isBusyAction = false }
        do {
            let res = try await APIClient.shared.requestJSON("/api/tools/linkage-audit")
            let total = res.objectValue?.int("total_issues") ?? 0
            if total == 0 {
                router.showToast("Hệ thống liên thông chuẩn, không phát hiện lỗi.", style: .success)
            } else {
                router.showToast("Phát hiện \(total) vấn đề liên thông cần đồng bộ.", style: .warning)
            }
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func runRepair() async {
        isBusyAction = true
        defer { isBusyAction = false }
        do {
            _ = try await APIClient.shared.requestJSON("/api/tools/linkage-repair", method: "POST")
            router.showToast("Đã đồng bộ & sửa lỗi liên thông thành công.", style: .success)
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }

    private func sendAlerts() async {
        isBusyAction = true
        defer { isBusyAction = false }
        do {
            _ = try await APIClient.shared.requestJSON("/api/notifications/send-alerts", method: "POST")
            router.showToast("Đã gửi tổng hợp cảnh báo qua kênh đã cấu hình.", style: .success)
        } catch {
            router.showToast(error.localizedDescription, style: .error)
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
            router.showToast("Đổi mật khẩu thành công.", style: .success)
        } catch {
            router.showToast(error.localizedDescription, style: .error)
        }
    }
}

struct AuditLogsView: View {
    @State private var logs: [JSONRecord] = []
    @State private var isLoading = true

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 10) {
                if isLoading {
                    ShimmerBox(height: 74, cornerRadius: 14)
                    ShimmerBox(height: 74, cornerRadius: 14)
                    ShimmerBox(height: 74, cornerRadius: 14)
                } else if logs.isEmpty {
                    EmptyStateView(
                        icon: "clock.arrow.circlepath",
                        title: "Chưa có nhật ký",
                        message: "Lịch sử thao tác của cán bộ sẽ xuất hiện tại đây."
                    )
                } else {
                    ForEach(Array(logs.enumerated()), id: \.offset) { _, log in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(log.str("hanh_dong"))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.primary)
                                Spacer()
                                StatusBadge(text: log.str("username"), color: AppTheme.primary)
                            }
                            if !log.str("chi_tiet").isEmpty {
                                Text(log.str("chi_tiet"))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            HStack(spacing: 4) {
                                Image(systemName: "clock")
                                    .font(.caption2)
                                Text(log.str("thoi_gian"))
                                    .font(.caption2.monospacedDigit())
                            }
                            .foregroundColor(.secondary.opacity(0.8))
                        }
                        .padding(14)
                        .background(AppTheme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(AppTheme.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
            .padding(16)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Nhật ký thao tác")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            isLoading = true
            defer { isLoading = false }
            if let res = try? await APIClient.shared.requestJSON("/api/logs") {
                logs = res.arrayValue?.compactMap { $0.objectValue } ?? []
            }
        }
    }
}
