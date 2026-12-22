import SwiftUI

@main
struct ThonDoiTruongApp: App {
    @StateObject private var auth = AuthManager()
    @StateObject private var router = AppRouter()
    @AppStorage("app_color_scheme") private var colorSchemeRaw: String = AppColorSchemeOption.system.rawValue

    private var preferredScheme: ColorScheme? {
        (AppColorSchemeOption(rawValue: colorSchemeRaw) ?? .system).colorScheme
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                Group {
                    if auth.isCheckingSession {
                        SplashLoadingView()
                            .transition(.opacity)
                    } else if auth.isAuthenticated {
                        MainTabView()
                            .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    } else {
                        LoginView()
                            .transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.28), value: auth.isCheckingSession)
                .animation(.easeInOut(duration: 0.28), value: auth.isAuthenticated)

                ToastOverlayView(toast: router.toast)
            }
            .environmentObject(auth)
            .environmentObject(router)
            .tint(AppTheme.primary)
            .preferredColorScheme(preferredScheme)
            .task {
                await auth.checkSession()
            }
        }
    }
}

struct SplashLoadingView: View {
    @State private var pulse = false

    var body: some View {
        ZStack {
            AppTheme.heroGradient.ignoresSafeArea()

            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 1.5)
                .frame(width: 280, height: 280)
                .scaleEffect(pulse ? 1.12 : 0.92)
                .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: pulse)

            Circle()
                .stroke(AppTheme.goldSoft.opacity(0.14), lineWidth: 1)
                .frame(width: 200, height: 200)
                .scaleEffect(pulse ? 0.95 : 1.08)
                .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: pulse)

            VStack(spacing: 22) {
                BrandLogoView(size: 100)

                VStack(spacing: 6) {
                    Text("THÔN ĐỘI TRƯỞNG")
                        .font(.title2.weight(.heavy))
                        .tracking(1.4)
                        .foregroundColor(.white)
                    Text("Hệ thống Quản lý DQTV & NVQS cấp Thôn")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                }

                HStack(spacing: 10) {
                    ProgressView()
                        .tint(AppTheme.goldSoft)
                    Text("Đang kết nối máy chủ...")
                        .font(.caption.weight(.medium))
                        .foregroundColor(.white.opacity(0.9))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(Color.white.opacity(0.12))
                .clipShape(Capsule())
                .padding(.top, 8)
            }
            .padding(24)
        }
        .onAppear { pulse = true }
    }
}

struct MainTabView: View {
    @EnvironmentObject var router: AppRouter

    var body: some View {
        TabView(selection: $router.selectedTab) {
            DashboardView()
                .tag(MainTab.dashboard)
                .tabItem {
                    Label("Tổng quan", systemImage: "square.grid.2x2.fill")
                }

            DQTVHubView()
                .tag(MainTab.dqtv)
                .tabItem {
                    Label("DQTV", systemImage: "shield.checkered")
                }

            NVQSView()
                .tag(MainTab.nvqs)
                .tabItem {
                    Label("NVQS", systemImage: "star.circle.fill")
                }

            OperationsHubView()
                .tag(MainTab.operations)
                .tabItem {
                    Label("Nghiệp vụ", systemImage: "folder.fill")
                }

            SettingsView()
                .tag(MainTab.assistant)
                .tabItem {
                    Label("Trợ lý", systemImage: "sparkles")
                }
        }
        .tint(AppTheme.primary)
    }
}
