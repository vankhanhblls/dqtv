import Foundation
import SwiftUI

@MainActor
final class AuthManager: ObservableObject {
    @Published var isAuthenticated = false
    @Published var isCheckingSession = true
    @Published var username = ""
    @Published var fullName = ""
    @Published var role = ""
    @Published var isAdmin = false
    @Published var danCuConnected = false
    @Published var errorMessage: String?

    func checkSession() async {
        isCheckingSession = true
        defer { isCheckingSession = false }
        do {
            let res = try await APIClient.shared.requestJSON("/api/auth/me")
            guard let obj = res.objectValue, obj.bool("authenticated") else {
                isAuthenticated = false
                return
            }
            applyAuthPayload(obj)
            await loadBootstrap()
        } catch {
            isAuthenticated = false
        }
    }

    func login(username: String, password: String) async -> Bool {
        errorMessage = nil
        do {
            let res = try await APIClient.shared.requestJSON(
                "/api/auth/login",
                method: "POST",
                body: ["username": username, "password": password]
            )
            guard let obj = res.objectValue else {
                errorMessage = "Phản hồi đăng nhập không hợp lệ."
                return false
            }
            applyAuthPayload(obj)
            await loadBootstrap()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func logout() async {
        _ = try? await APIClient.shared.requestJSON("/api/auth/logout", method: "POST")
        APIClient.shared.csrfToken = ""
        isAuthenticated = false
        username = ""
        fullName = ""
        role = ""
        isAdmin = false
    }

    private func applyAuthPayload(_ obj: JSONRecord) {
        self.username = obj.str("username")
        self.fullName = obj.str("full_name")
        self.role = obj.str("role")
        self.isAdmin = obj.bool("is_admin")
        APIClient.shared.csrfToken = obj.str("csrf_token")
        self.isAuthenticated = true
    }

    private func loadBootstrap() async {
        if let res = try? await APIClient.shared.requestJSON("/api/bootstrap/config"),
           let obj = res.objectValue {
            self.danCuConnected = obj.bool("dan_cu_connected")
        }
    }
}
