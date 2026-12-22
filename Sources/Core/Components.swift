import SwiftUI

// MARK: - Brand Emblem (Heraldic Shield + Gold Star)
struct BrandLogoView: View {
    var size: CGFloat = 88

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .fill(AppTheme.heroGradient)
                .frame(width: size, height: size)
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                        .strokeBorder(AppTheme.goldSoft.opacity(0.45), lineWidth: max(1.5, size * 0.025))
                )
                .shadow(color: AppTheme.primaryDeep.opacity(0.35), radius: size * 0.16, x: 0, y: size * 0.08)

            Circle()
                .strokeBorder(AppTheme.goldSoft.opacity(0.28), lineWidth: max(1, size * 0.018))
                .frame(width: size * 0.72, height: size * 0.72)

            Image(systemName: "star.fill")
                .font(.system(size: size * 0.44, weight: .bold))
                .foregroundStyle(AppTheme.goldGradient)
                .shadow(color: Color.black.opacity(0.25), radius: 3, x: 0, y: 2)
        }
    }
}

// MARK: - Status Badge
struct StatusBadge: View {
    let text: String
    var color: Color = AppTheme.primary
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
            }
            Text(text)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(color.opacity(0.13))
        .foregroundColor(color)
        .overlay(
            Capsule().strokeBorder(color.opacity(0.22), lineWidth: 0.7)
        )
        .clipShape(Capsule())
    }
}

// MARK: - Elevated Card Container
struct SectionCard<Content: View>: View {
    let title: String?
    let subtitle: String?
    let icon: String?
    let accent: Color
    let trailing: AnyView?
    @ViewBuilder let content: Content

    init(
        title: String? = nil,
        subtitle: String? = nil,
        icon: String? = nil,
        accent: Color = AppTheme.primary,
        trailing: AnyView? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.accent = accent
        self.trailing = trailing
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title = title {
                HStack(spacing: 10) {
                    if let icon = icon {
                        Image(systemName: icon)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(accent)
                            .frame(width: 30, height: 30)
                            .background(accent.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title)
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.primary)
                        if let subtitle = subtitle {
                            Text(subtitle)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                    if let trailing = trailing {
                        trailing
                    }
                }
            }
            content
        }
        .padding(16)
        .background(AppTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous))
        .shadow(color: AppTheme.subtleCardShadow, radius: 10, x: 0, y: 3)
    }
}

// MARK: - Interactive KPI Card
struct KPICard: View {
    let title: String
    let value: String
    var subtitle: String? = nil
    let icon: String
    let color: Color
    var showChevron: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(color)
                    .frame(width: 36, height: 36)
                    .background(color.opacity(0.13))
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                Spacer()
                if showChevron {
                    Image(systemName: "arrow.up.right")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary.opacity(0.6))
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                if let sub = subtitle, !sub.isEmpty {
                    Text(sub)
                        .font(.caption2)
                        .foregroundColor(color)
                        .lineLimit(1)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous))
        .shadow(color: AppTheme.subtleCardShadow, radius: 8, x: 0, y: 2)
    }
}

// MARK: - Initials Avatar
struct InitialsAvatar: View {
    let name: String
    var size: CGFloat = 42
    var tint: Color? = nil

    private var resolvedColor: Color {
        if let tint = tint { return tint }
        let palette: [Color] = [
            AppTheme.primary, AppTheme.info, AppTheme.teal,
            AppTheme.indigo, AppTheme.gold, Color(red: 180/255, green: 83/255, blue: 9/255)
        ]
        let hash = abs(name.hashValue)
        return palette[hash % palette.count]
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(resolvedColor.opacity(0.15))
            Text(nameInitials(name))
                .font(.system(size: size * 0.36, weight: .bold, design: .rounded))
                .foregroundColor(resolvedColor)
        }
        .frame(width: size, height: size)
        .overlay(
            Circle().strokeBorder(resolvedColor.opacity(0.22), lineWidth: 1)
        )
    }
}

// MARK: - Action Pill Button
struct ActionPillButton: View {
    let title: String
    let icon: String
    var color: Color = AppTheme.primary
    var isFilled: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.light()
            action()
        } label: {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(isFilled ? color : color.opacity(0.12))
                .foregroundColor(isFilled ? .white : color)
                .overlay(
                    Capsule().strokeBorder(isFilled ? Color.clear : color.opacity(0.22), lineWidth: 0.7)
                )
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Module Grid Card (For Hubs)
struct ModuleTileCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    var badgeCount: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(color)
                    .frame(width: 40, height: 40)
                    .background(color.opacity(0.13))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                Spacer()
                if let count = badgeCount, count > 0 {
                    Text("\(count)")
                        .font(.caption2.weight(.bold).monospacedDigit())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(color.opacity(0.14))
                        .foregroundColor(color)
                        .clipShape(Capsule())
                } else {
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.secondary.opacity(0.5))
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 124, alignment: .topLeading)
        .background(AppTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusMedium, style: .continuous))
        .shadow(color: AppTheme.subtleCardShadow, radius: 7, x: 0, y: 2)
    }
}

// MARK: - Empty State View (iOS 16 compatible)
struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var color: Color = AppTheme.primary
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.1))
                    .frame(width: 72, height: 72)
                Image(systemName: icon)
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundColor(color)
            }
            VStack(spacing: 5) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)
                Text(message)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            }
            if let actionTitle = actionTitle, let action = action {
                Button {
                    Haptics.light()
                    action()
                } label: {
                    Text(actionTitle)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(AppTheme.heroGradient)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 20)
    }
}

// MARK: - Inline Error Banner
struct ErrorBannerView: View {
    let message: String
    var onRetry: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(AppTheme.danger)
            Text(message)
                .font(.footnote)
                .foregroundColor(AppTheme.danger)
                .multilineTextAlignment(.leading)
            Spacer()
            if let onRetry = onRetry {
                Button("Thử lại", action: onRetry)
                    .font(.caption.weight(.bold))
                    .foregroundColor(AppTheme.danger)
            }
        }
        .padding(12)
        .background(AppTheme.danger.opacity(0.1))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(AppTheme.danger.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - Shimmer Loading Placeholder
struct ShimmerBox: View {
    var height: CGFloat = 80
    var cornerRadius: CGFloat = 14
    @State private var phase: CGFloat = 0

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(AppTheme.surfaceSecondary)
            .frame(height: height)
            .overlay(
                GeometryReader { geo in
                    LinearGradient(
                        colors: [.clear, Color.white.opacity(0.35), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 0.6)
                    .offset(x: -geo.size.width * 0.6 + phase * (geo.size.width * 1.6))
                }
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            )
            .onAppear {
                withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
    }
}

// MARK: - Floating Toast Overlay
struct ToastOverlayView: View {
    let toast: ToastMessage?

    var body: some View {
        VStack {
            if let toast = toast {
                HStack(spacing: 10) {
                    Image(systemName: toast.style.icon)
                        .font(.headline)
                        .foregroundColor(toast.style.color)
                    Text(toast.text)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.primary)
                        .lineLimit(3)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(toast.style.color.opacity(0.3), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: Color.black.opacity(0.14), radius: 14, x: 0, y: 6)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer()
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Editorial Section Header
struct EditorialSectionHeader: View {
    let title: String
    var icon: String? = nil
    var count: Int? = nil
    var color: Color = AppTheme.primary

    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.caption.weight(.bold))
                    .foregroundColor(color)
            }
            Text(title.uppercased())
                .font(.caption.weight(.bold))
                .tracking(0.6)
                .foregroundColor(.secondary)
            if let count = count {
                Text("\(count)")
                    .font(.caption2.weight(.bold).monospacedDigit())
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(color.opacity(0.12))
                    .foregroundColor(color)
                    .clipShape(Capsule())
            }
            Spacer()
        }
        .padding(.horizontal, 4)
    }
}

// MARK: - Optional Date Picker Field (YYYY-MM-DD)
struct OptionalDatePickerField: View {
    let label: String
    @Binding var dateString: String
    @State private var showPicker = false

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private var parsedDate: Date {
        Self.formatter.date(from: dateString) ?? Date()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.subheadline)
                    .foregroundColor(.primary)
                Spacer()
                if !dateString.isEmpty {
                    Button {
                        dateString = ""
                        showPicker = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    if dateString.isEmpty {
                        dateString = Self.formatter.string(from: Date())
                    }
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        showPicker.toggle()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "calendar")
                            .font(.caption)
                        Text(dateString.isEmpty ? "Chọn ngày" : dateString)
                            .font(.subheadline.monospacedDigit())
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppTheme.primary.opacity(0.1))
                    .foregroundColor(AppTheme.primary)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            if showPicker {
                DatePicker(
                    "",
                    selection: Binding(
                        get: { parsedDate },
                        set: { dateString = Self.formatter.string(from: $0) }
                    ),
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .tint(AppTheme.primary)
            }
        }
    }
}
