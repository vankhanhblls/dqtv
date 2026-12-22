import SwiftUI

// MARK: - Main Tab Enum
enum MainTab: Int, Hashable {
    case dashboard = 0
    case dqtv = 1
    case nvqs = 2
    case operations = 3
    case assistant = 4
}

// MARK: - Appearance Preference
enum AppColorSchemeOption: String, CaseIterable, Identifiable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "Theo hệ thống"
        case .light: return "Giao diện Sáng"
        case .dark: return "Giao diện Tối"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - Toast Notification Model
struct ToastMessage: Identifiable, Equatable {
    enum Style {
        case success
        case info
        case warning
        case error

        var icon: String {
            switch self {
            case .success: return "checkmark.circle.fill"
            case .info: return "info.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .error: return "xmark.octagon.fill"
            }
        }

        var color: Color {
            switch self {
            case .success: return AppTheme.success
            case .info: return AppTheme.info
            case .warning: return AppTheme.warning
            case .error: return AppTheme.danger
            }
        }
    }

    let id = UUID()
    let text: String
    let style: Style

    static func == (lhs: ToastMessage, rhs: ToastMessage) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Global App Router & Toast Coordinator
@MainActor
final class AppRouter: ObservableObject {
    @Published var selectedTab: MainTab = .dashboard
    @Published var pendingNVQSStage: String? = nil
    @Published var toast: ToastMessage? = nil

    private var toastDismissTask: Task<Void, Never>?

    func showToast(_ text: String, style: ToastMessage.Style = .success) {
        toastDismissTask?.cancel()
        switch style {
        case .success: Haptics.success()
        case .warning: Haptics.warning()
        case .error: Haptics.error()
        case .info: Haptics.light()
        }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            toast = ToastMessage(text: text, style: style)
        }
        toastDismissTask = Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self.toast = nil
            }
        }
    }

    func openNVQS(stage: String) {
        pendingNVQSStage = stage
        selectedTab = .nvqs
    }
}
