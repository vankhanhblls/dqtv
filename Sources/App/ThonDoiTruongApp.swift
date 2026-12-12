import SwiftUI

@main
struct ThonDoiTruongApp: App {
    @StateObject private var auth = AuthManager()

    var body: some Scene {
        WindowGroup {
            Group {
                if auth.isCheckingSession {
                    VStack(spacing: 14) {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("Đang kết nối dqtv.vankhanh2001.io.vn...")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                } else if auth.isAuthenticated {
                    MainTabView()
                } else {
                    LoginView()
                }
            }
            .environmentObject(auth)
            .tint(AppTheme.primary)
            .task {
                await auth.checkSession()
            }
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label("Tổng quan", systemImage: "square.grid.2x2.fill")
                }

            DQTVHubView()
                .tabItem {
                    Label("DQTV", systemImage: "shield.checkered")
                }

            NVQSView()
                .tabItem {
                    Label("NVQS", systemImage: "star.circle.fill")
                }

            OperationsHubView()
                .tabItem {
                    Label("Nghiệp vụ", systemImage: "folder.fill")
                }

            SettingsView()
                .tabItem {
                    Label("Trợ lý", systemImage: "sparkles")
                }
        }
    }
}
