import SwiftUI
import UIKit

enum AppTheme {
    // Primary Vietnamese Military Command palette (adaptive for Light & Dark)
    static let primary = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 52/255, green: 168/255, blue: 102/255, alpha: 1)
            : UIColor(red: 15/255, green: 68/255, blue: 38/255, alpha: 1)
    })

    static let primaryDeep = Color(red: 11/255, green: 52/255, blue: 29/255)
    static let primaryLight = Color(red: 28/255, green: 108/255, blue: 58/255)
    static let primaryBright = Color(red: 40/255, green: 145/255, blue: 82/255)

    // Ceremonial Gold accents
    static let gold = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 245/255, green: 196/255, blue: 67/255, alpha: 1)
            : UIColor(red: 194/255, green: 132/255, blue: 8/255, alpha: 1)
    })
    static let goldSoft = Color(red: 250/255, green: 204/255, blue: 21/255)

    // Adaptive Surfaces
    static let background = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 11/255, green: 16/255, blue: 13/255, alpha: 1)
            : UIColor(red: 243/255, green: 246/255, blue: 243/255, alpha: 1)
    })

    static let surface = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 20/255, green: 29/255, blue: 24/255, alpha: 1)
            : UIColor.white
    })

    static let surfaceSecondary = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(red: 28/255, green: 40/255, blue: 33/255, alpha: 1)
            : UIColor(red: 235/255, green: 240/255, blue: 236/255, alpha: 1)
    })

    static let border = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(white: 1.0, alpha: 0.09)
            : UIColor(red: 15/255, green: 61/255, blue: 33/255, alpha: 0.08)
    })

    // Semantic Status
    static let success = Color(red: 22/255, green: 163/255, blue: 74/255)
    static let danger = Color(red: 220/255, green: 38/255, blue: 38/255)
    static let warning = Color(red: 217/255, green: 119/255, blue: 6/255)
    static let info = Color(red: 2/255, green: 132/255, blue: 199/255)
    static let indigo = Color(red: 79/255, green: 70/255, blue: 229/255)
    static let teal = Color(red: 13/255, green: 148/255, blue: 136/255)

    // Gradients
    static let heroGradient = LinearGradient(
        colors: [primaryDeep, primaryLight],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let goldGradient = LinearGradient(
        colors: [Color(red: 202/255, green: 138/255, blue: 4/255), goldSoft],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let subtleCardShadow = Color.black.opacity(0.05)

    // Layout constants
    static let radiusSmall: CGFloat = 12
    static let radiusMedium: CGFloat = 16
    static let radiusLarge: CGFloat = 22
}

// MARK: - Haptic Feedback Helper (iOS 16+ safe)
enum Haptics {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}

// MARK: - Formatting Helpers
func formatVND(_ value: Int) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.groupingSeparator = "."
    return (formatter.string(from: NSNumber(value: value)) ?? "\(value)") + " đ"
}

func formatCompactVND(_ value: Int) -> String {
    if value >= 1_000_000_000 {
        return String(format: "%.1f tỷ", Double(value) / 1_000_000_000)
    } else if value >= 1_000_000 {
        return String(format: "%.1f tr", Double(value) / 1_000_000)
    } else if value >= 1_000 {
        return String(format: "%.0fk", Double(value) / 1_000)
    }
    return "\(value) đ"
}

func vietnameseTodayString() -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "vi_VN")
    formatter.dateFormat = "EEEE, dd/MM/yyyy"
    let raw = formatter.string(from: Date())
    return raw.prefix(1).uppercased() + raw.dropFirst()
}

func nameInitials(_ name: String) -> String {
    let parts = name
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .split(separator: " ")
        .map(String.init)
    if parts.isEmpty { return "?" }
    if parts.count == 1 { return String(parts[0].prefix(2)).uppercased() }
    let first = parts.first?.first.map(String.init) ?? ""
    let last = parts.last?.first.map(String.init) ?? ""
    return (first + last).uppercased()
}
