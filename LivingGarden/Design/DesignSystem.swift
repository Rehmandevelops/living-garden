import SwiftUI
import UIKit

/// Living Garden design tokens.
///
/// Palette: warm garden cream in Day, deep forest green in Night, with
/// ink-green text and moss / sage / clay / gold accents. Colors are dynamic
/// so they follow the Auto / Day / Night theme applied in `RootView`
/// (via `preferredColorScheme`) without each view branching on the theme.
enum GardenColor {
    /// Page background.
    static let background = adaptive(light: 0xFAF6EC, dark: 0x0E1F18)
    /// Card / raised surface.
    static let surface = adaptive(light: 0xFFFDF6, dark: 0x173026)
    /// Lower-emphasis surface (chips, inset rows).
    static let surfaceMuted = adaptive(light: 0xF0E9D8, dark: 0x1E3A2C)
    /// Primary text: ink green on cream, cream on forest.
    static let ink = adaptive(light: 0x1E3A2F, dark: 0xF3EDDC)
    /// Secondary text.
    static let inkMuted = adaptive(light: 0x5A6E62, dark: 0xB9C6B4)
    /// Primary accent: moss green.
    static let moss = adaptive(light: 0x3E7C4F, dark: 0x7FBF8E)
    /// Soft sage for fills and tracks.
    static let sage = adaptive(light: 0xA8C3A0, dark: 0x4A6B52)
    /// Warm clay accent (warnings, highlights).
    static let clay = adaptive(light: 0xC0563B, dark: 0xE08A6D)
    /// Golden accent (late-pregnancy tree, milestones).
    static let gold = adaptive(light: 0xC9972F, dark: 0xE3B95C)
    /// Blossom pink accent.
    static let blossom = adaptive(light: 0xE5A3B4, dark: 0xEFB7C6)
    /// Hairline borders.
    static let border = adaptive(light: 0xE2D9C4, dark: 0x2C4A38)

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// Rounded, Dynamic Type friendly type ramp. Always use these (or other
/// text styles) rather than fixed point sizes so text scales with the
/// user's accessibility settings.
enum GardenFont {
    static let display = Font.system(.largeTitle, design: .rounded, weight: .bold)
    static let title = Font.system(.title2, design: .rounded, weight: .bold)
    static let headline = Font.system(.headline, design: .rounded, weight: .semibold)
    static let body = Font.body
    static let caption = Font.caption
}

enum GardenLayout {
    static let pagePadding: CGFloat = 20
    static let cardPadding: CGFloat = 16
    static let cardRadius: CGFloat = 20
    static let sectionSpacing: CGFloat = 20
    static let chipRadius: CGFloat = 999
}

/// Standard garden card: raised surface, hairline border, soft shadow.
struct GardenCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(GardenLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(GardenColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: GardenLayout.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: GardenLayout.cardRadius, style: .continuous)
                    .stroke(GardenColor.border, lineWidth: 1)
            )
            .shadow(color: GardenColor.ink.opacity(0.06), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func gardenCard() -> some View {
        modifier(GardenCardModifier())
    }

    /// Page background that fills the safe area behind scroll content.
    func gardenBackground() -> some View {
        background(GardenColor.background.ignoresSafeArea())
    }
}

/// Small pill label, e.g. trimester or "Preview".
struct GardenChip: View {
    let text: String
    var systemImage: String? = nil
    var tint: Color = GardenColor.moss

    var body: some View {
        HStack(spacing: 5) {
            if let systemImage {
                Image(systemName: systemImage)
                    .imageScale(.small)
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(tint.opacity(0.14))
        .clipShape(Capsule())
    }
}

/// Plain section heading used across Log / Tools / More / Safety.
struct SectionTitle: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(GardenFont.headline)
            .foregroundStyle(GardenColor.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Section heading with an optional trailing accessory.
struct GardenSectionHeader: View {
    let title: String
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 8) {
            if let systemImage {
                Image(systemName: systemImage)
                    .foregroundStyle(GardenColor.moss)
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(GardenFont.headline)
                .foregroundStyle(GardenColor.ink)
            Spacer()
        }
        .accessibilityAddTraits(.isHeader)
    }
}
