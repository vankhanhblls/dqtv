import SwiftUI

struct LoginView: View {
    @EnvironmentObject var auth: AuthManager
    @State private var username = ""
    @State private var password = ""
    @State private var isLoading = false

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 28) {
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(AppTheme.heroGradient)
                                .frame(width: 92, height: 92)
                                .shadow(color: AppTheme.primary.opacity(0.35), radius: 14, x: 0, y: 8)
                            Image(systemName: "star.fill")
                                .font(.system(size: 42))
                                .foregroundColor(AppTheme.goldSoft)
                        }

                        VStack(spacing: 6) {
                            Text("THÔN ĐỘI TRƯỞNG")
                                .font(.title2.weight(.bold))
                                .foregroundColor(AppTheme.primary)
                            Text("Hệ thống Quản lý DQTV & NVQS cấp Thôn")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            HStack(spacing: 6) {
                                Image(systemName: "server.rack")
                                    .font(.caption2)
                                Text("dqtv.vankhanh2001.io.vn")
                                    .font(.caption.monospaced())
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(AppTheme.primary.opacity(0.1))
                            .foregroundColor(AppTheme.primary)
                            .clipShape(Capsule())
                            .padding(.top, 4)
                        }
                    }
                    .padding(.top, 44)

                    VStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Tài khoản")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.secondary)
                            HStack(spacing: 10) {
                                Image(systemName: "person.fill")
                                    .foregroundColor(.secondary)
                                TextField("Nhập tên đăng nhập", text: $username)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                            }
                            .padding(14)
                            .background(Color(.tertiarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Mật khẩu")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.secondary)
                            HStack(spacing: 10) {
                                Image(systemName: "lock.fill")
                                    .foregroundColor(.secondary)
                                SecureField("Nhập mật khẩu", text: $password)
                            }
                            .padding(14)
                            .background(Color(.tertiarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        if let err = auth.errorMessage, !err.isEmpty {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                Text(err)
                                    .font(.footnote)
                            }
                            .foregroundColor(AppTheme.danger)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(AppTheme.danger.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }

                        Button {
                            Task {
                                isLoading = true
                                _ = await auth.login(username: username.trimmingCharacters(in: .whitespaces), password: password)
                                isLoading = false
                            }
                        } label: {
                            HStack {
                                if isLoading {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text("Đăng nhập hệ thống")
                                        .font(.headline)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(AppTheme.heroGradient)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .disabled(isLoading || username.isEmpty || password.isEmpty)
                        .opacity((username.isEmpty || password.isEmpty) ? 0.6 : 1)
                    }
                    .padding(20)
                    .background(AppTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: Color.black.opacity(0.05), radius: 12, x: 0, y: 4)
                    .padding(.horizontal, 20)
                }
            }
        }
    }
}
