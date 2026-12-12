import SwiftUI

enum AppTheme {
    static let primary = Color(red: 15.0 / 255.0, green: 61.0 / 255.0, blue: 33.0 / 255.0)
    static let primaryLight = Color(red: 22.0 / 255.0, green: 92.0 / 255.0, blue: 48.0 / 255.0)
    static let gold = Color(red: 0.851, green: 0.569, blue: 0.024)
    static let goldSoft = Color(red: 250.0 / 255.0, green: 204.0 / 255.0, blue: 21.0 / 255.0)
    static let surface = Color(.secondarySystemGroupedBackground)
    static let background = Color(.systemGroupedBackground)
    static let danger = Color(red: 0.863, green: 0.149, blue: 0.149)
    static let warning = Color(red: 0.918, green: 0.345, blue: 0.047)
    static let info = Color(red: 0.012, green: 0.412, blue: 0.631)

    static let heroGradient = LinearGradient(
        colors: [primary, primaryLight],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

struct BrandLogoView: View {
    var size: CGFloat = 88

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .fill(AppTheme.primary)
                .frame(width: size, height: size)
                .shadow(color: AppTheme.primary.opacity(0.32), radius: size * 0.14, x: 0, y: size * 0.08)
            Image(systemName: "star.fill")
                .font(.system(size: size * 0.56, weight: .bold))
                .foregroundColor(AppTheme.goldSoft)
        }
    }
}

struct StatusBadge: View {
    let text: String
    var color: Color = AppTheme.primary

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.14))
            .foregroundColor(color)
            .clipShape(Capsule())
    }
}

struct SectionCard<Content: View>: View {
    let title: String?
    let icon: String?
    @ViewBuilder let content: Content

    init(title: String? = nil, icon: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title = title {
                HStack(spacing: 8) {
                    if let icon = icon {
                        Image(systemName: icon)
                            .foregroundColor(AppTheme.primary)
                            .font(.subheadline.weight(.semibold))
                    }
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Spacer()
                }
            }
            content
        }
        .padding(16)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}

struct KPICard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(color)
                    .frame(width: 34, height: 34)
                    .background(color.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                Spacer()
            }
            Text(value)
                .font(.title2.weight(.bold))
                .foregroundColor(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
    }
}

func formatVND(_ value: Int) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.groupingSeparator = "."
    return (formatter.string(from: NSNumber(value: value)) ?? "\(value)") + " đ"
}
