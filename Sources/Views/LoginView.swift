import SwiftUI

struct LoginView: View {
    @EnvironmentObject var auth: AuthManager
    @EnvironmentObject var router: AppRouter
    @AppStorage("saved_username") private var savedUsername = ""

    @State private var username = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var isLoading = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case username, password
    }

    var body: some View {
        ZStack(alignment: .top) {
            AppTheme.background.ignoresSafeArea()

            // Top tactical hero backdrop
            ZStack {
                AppTheme.heroGradient
                Circle()
                    .fill(Color.white.opacity(0.05))
                    .frame(width: 280, height: 280)
                    .offset(x: 120, y: -60)
                Circle()
                    .stroke(AppTheme.goldSoft.opacity(0.16), lineWidth: 1)
                    .frame(width: 220, height: 220)
                    .offset(x: -130, y: 70)
            }
            .frame(height: 310)
            .clipShape(
                UnevenRoundedShape(bottomLeading: 34, bottomTrailing: 34)
            )
            .ignoresSafeArea(edges: .top)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    // Header brand emblem
                    VStack(spacing: 14) {
                        BrandLogoView(size: 86)

                        VStack(spacing: 6) {
                            Text("THÔN ĐỘI TRƯỞNG")
                                .font(.title2.weight(.heavy))
                                .tracking(1.2)
                                .foregroundColor(.white)

                            Text("Quản lý Dân quân tự vệ & Nghĩa vụ quân sự")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.84))
                                .multilineTextAlignment(.center)
                        }

                        HStack(spacing: 6) {
                            Circle()
                                .fill(AppTheme.goldSoft)
                                .frame(width: 7, height: 7)
                            Text("dqtv.vankhanh2001.io.vn")
                                .font(.caption.monospaced())
                                .foregroundColor(.white.opacity(0.92))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Capsule())
                    }
                    .padding(.top, 36)

                    // Elevated Sign-In Card
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Đăng nhập cán bộ")
                                .font(.title3.weight(.bold))
                                .foregroundColor(.primary)
                            Text("Sử dụng tài khoản đơn vị đã được cấp để truy cập dữ liệu thôn.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        // Username field
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Tên đăng nhập")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.secondary)

                            HStack(spacing: 10) {
                                Image(systemName: "person.fill")
                                    .foregroundColor(focusedField == .username ? AppTheme.primary : .secondary)
                                    .frame(width: 20)
                                TextField("Nhập tên đăng nhập", text: $username)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .submitLabel(.next)
                                    .focused($focusedField, equals: .username)
                                    .onSubmit { focusedField = .password }
                                if !username.isEmpty {
                                    Button {
                                        username = ""
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.secondary.opacity(0.7))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(AppTheme.surfaceSecondary)
                            .overlay(
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .strokeBorder(
                                        focusedField == .username ? AppTheme.primary : Color.clear,
                                        lineWidth: 1.5
                                    )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        }

                        // Password field
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Mật khẩu")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.secondary)

                            HStack(spacing: 10) {
                                Image(systemName: "lock.fill")
                                    .foregroundColor(focusedField == .password ? AppTheme.primary : .secondary)
                                    .frame(width: 20)
                                Group {
                                    if showPassword {
                                        TextField("Nhập mật khẩu", text: $password)
                                            .textInputAutocapitalization(.never)
                                            .autocorrectionDisabled()
                                    } else {
                                        SecureField("Nhập mật khẩu", text: $password)
                                    }
                                }
                                .submitLabel(.go)
                                .focused($focusedField, equals: .password)
                                .onSubmit {
                                    Task { await performLogin() }
                                }

                                Button {
                                    showPassword.toggle()
                                } label: {
                                    Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                        .foregroundColor(.secondary)
                                        .font(.subheadline)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(AppTheme.surfaceSecondary)
                            .overlay(
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .strokeBorder(
                                        focusedField == .password ? AppTheme.primary : Color.clear,
                                        lineWidth: 1.5
                                    )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        }

                        if let err = auth.errorMessage, !err.isEmpty {
                            ErrorBannerView(message: err)
                        }

                        Button {
                            Task { await performLogin() }
                        } label: {
                            HStack(spacing: 10) {
                                if isLoading {
                                    ProgressView()
                                        .tint(.white)
                                    Text("Đang xác thực...")
                                        .font(.headline)
                                } else {
                                    Text("Đăng nhập hệ thống")
                                        .font(.headline)
                                    Image(systemName: "arrow.right")
                                        .font(.subheadline.weight(.bold))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(AppTheme.heroGradient)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                            .shadow(color: AppTheme.primaryDeep.opacity(0.28), radius: 10, x: 0, y: 5)
                        }
                        .disabled(isLoading || username.trimmingCharacters(in: .whitespaces).isEmpty || password.isEmpty)
                        .opacity((username.trimmingCharacters(in: .whitespaces).isEmpty || password.isEmpty) ? 0.55 : 1)
                        .padding(.top, 4)
                    }
                    .padding(22)
                    .background(AppTheme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: Color.black.opacity(0.08), radius: 18, x: 0, y: 8)
                    .padding(.horizontal, 20)

                    VStack(spacing: 4) {
                        Text("Phiên bản iOS Native 2.0")
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(.secondary)
                        Text("Kết nối bảo mật HTTPS • Đồng bộ thời gian thực")
                            .font(.caption2)
                            .foregroundColor(.secondary.opacity(0.8))
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .onAppear {
            if username.isEmpty && !savedUsername.isEmpty {
                username = savedUsername
            }
        }
    }

    private func performLogin() async {
        let trimmedUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedUser.isEmpty, !password.isEmpty, !isLoading else { return }
        focusedField = nil
        isLoading = true
        Haptics.medium()
        let ok = await auth.login(username: trimmedUser, password: password)
        isLoading = false
        if ok {
            savedUsername = trimmedUser
            router.showToast("Đăng nhập thành công. Chào mừng đồng chí!", style: .success)
        } else {
            Haptics.error()
        }
    }
}

private struct UnevenRoundedShape: Shape {
    var bottomLeading: CGFloat
    var bottomTrailing: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - bottomTrailing))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - bottomTrailing, y: rect.maxY),
            control: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.minX + bottomLeading, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY - bottomLeading),
            control: CGPoint(x: rect.minX, y: rect.maxY)
        )
        path.closeSubpath()
        return path
    }
}
