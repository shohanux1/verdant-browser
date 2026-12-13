import SwiftUI
import UIKit

/// Verdant's design tokens: the single source for color, spacing, radius, size, type,
/// stroke, shadow, opacity and motion. Views use these instead of literal values.
///
/// Colors are dark-first. Light values serve the optional Light theme, and any trait
/// other than an explicit `.light` resolves to dark.
enum Tokens {
    // MARK: - Palette (raw values; prefer the semantic colors below)

    enum Palette {
        static let green900: UInt32 = 0x04140B
        static let green800: UInt32 = 0x0A3A21
        static let green600: UInt32 = 0x1C8F55
        static let green500: UInt32 = 0x1E9E5E
        static let green400: UInt32 = 0x34C77B
        static let green200: UInt32 = 0x6BEAA6

        static let ink950: UInt32 = 0x070B09
        static let ink900: UInt32 = 0x0F1612
        static let ink850: UInt32 = 0x16201B
        static let ink800: UInt32 = 0x18241E
        static let mist500: UInt32 = 0x8A9690
        static let mist600: UInt32 = 0x5C6862
        static let mist50: UInt32 = 0xF2F5F3
        static let ink: UInt32 = 0x0E1411

        static let paper: UInt32 = 0xF4F7F5
        static let white: UInt32 = 0xFFFFFF
        static let paperElevated: UInt32 = 0xE8EEEB

        static let amber: UInt32 = 0xF2A93B
        static let red: UInt32 = 0xF2545B
    }

    // MARK: - Semantic colors

    enum UIColors {
        static let background = UIColor.dynamic(dark: Palette.ink950, light: Palette.paper)
        static let surface = UIColor.dynamic(dark: Palette.ink900, light: Palette.white)
        static let elevated = UIColor.dynamic(dark: Palette.ink850, light: Palette.paperElevated)
        static let accent = UIColor.dynamic(dark: Palette.green400, light: Palette.green500)
        static let textPrimary = UIColor.dynamic(dark: Palette.mist50, light: Palette.ink)
        static let textSecondary = UIColor.dynamic(dark: Palette.mist500, light: Palette.mist600)
        static let border = UIColor { traits in
            traits.userInterfaceStyle == .light
                ? UIColor.black.withAlphaComponent(0.08)
                : UIColor.white.withAlphaComponent(0.08)
        }
        static let chromeTint = UIColor { traits in
            traits.userInterfaceStyle == .light
                ? UIColor.white.withAlphaComponent(0.55)
                : UIColor(hex: Palette.ink950).withAlphaComponent(0.55)
        }
    }

    enum Colors {
        static let background = Color(uiColor: UIColors.background)
        static let surface = Color(uiColor: UIColors.surface)
        static let elevated = Color(uiColor: UIColors.elevated)
        static let accent = Color(uiColor: UIColors.accent)
        static let textPrimary = Color(uiColor: UIColors.textPrimary)
        static let textSecondary = Color(uiColor: UIColors.textSecondary)
        static let border = Color(uiColor: UIColors.border)
        static let chromeTint = Color(uiColor: UIColors.chromeTint)
        /// Text and icons placed on the accent color.
        static let onAccent = Color(hex: Palette.green900)
        static let warning = Color(hex: Palette.amber)
        static let destructive = Color(hex: Palette.red)
        /// Dims content behind overlays such as address entry.
        static let scrim = Color.black.opacity(Opacity.scrim)
        static let shadow = Color.black.opacity(Opacity.shadow)

        /// Brand mark gradients (app icon and in-app mark).
        static let markBackground = [Color(hex: Palette.ink800), Color(hex: Palette.ink950)]
        static let markLeaf = [Color(hex: Palette.green200), Color(hex: Palette.green600)]

        /// Letter colors for favorite tiles, picked by a stable hash of the host.
        static let favoriteTints: [Color] = [
            Color(hex: Palette.green400), Color(hex: 0x2BB3A3), Color(hex: 0x4C8DF6),
            Color(hex: 0x9B7BF7), Color(hex: 0xF2994A), Color(hex: 0xEB5E8C),
        ]
    }

    /// Fixed palettes for theme preview cards, independent of the active theme.
    struct PreviewPalette {
        let background: Color
        let surface: Color
        let elevated: Color
        let text: Color
        let secondary: Color

        static let dark = PreviewPalette(
            background: Color(hex: Palette.ink950), surface: Color(hex: Palette.ink900),
            elevated: Color(hex: Palette.ink850), text: Color(hex: Palette.mist50),
            secondary: Color(hex: Palette.mist500)
        )
        static let light = PreviewPalette(
            background: Color(hex: Palette.paper), surface: Color(hex: Palette.white),
            elevated: Color(hex: Palette.paperElevated), text: Color(hex: Palette.ink),
            secondary: Color(hex: Palette.mist600)
        )
    }

    // MARK: - Spacing (4pt grid)

    enum Spacing {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
        static let xxxl: CGFloat = 32
        static let huge: CGFloat = 48
    }

    // MARK: - Corner radius (continuous)

    enum Radius {
        static let icon: CGFloat = 8
        static let field: CGFloat = 14
        static let card: CGFloat = 18
        static let sheet: CGFloat = 22
        static let chrome: CGFloat = 22
    }

    // MARK: - Sizes

    enum Size {
        static let minTapTarget: CGFloat = 44
        static let toolbarIcon: CGFloat = 17
        static let addressPillHeight: CGFloat = 40
        static let collapsedPillHeight: CGFloat = 30
        static let fieldHeight: CGFloat = 50
        static let buttonHeight: CGFloat = 52
        static let progressLine: CGFloat = 2
        static let settingsIcon: CGFloat = 29
        static let settingsIconGlyph: CGFloat = 15
        static let favoriteTile: CGFloat = 60
        static let favoriteIcon: CGFloat = 34
        static let rowFavicon: CGFloat = 20
        static let rowIcon: CGFloat = 32
        static let errorSymbol: CGFloat = 44
        static let markSmall: CGFloat = 40
        static let markLarge: CGFloat = 88
        static let closeButton: CGFloat = 30
        static let radio: CGFloat = 22
        static let themePreviewHeight: CGFloat = 132
        static let listRowHeight: CGFloat = 52
        static let listIcon: CGFloat = 24
        static let actionTileHeight: CGFloat = 76
        static let emptyStateIcon: CGFloat = 72
        static let maxReadableWidth: CGFloat = 520
    }

    // MARK: - Typography (Dynamic Type text styles)

    enum Typography {
        static let display = Font.largeTitle.weight(.bold)
        static let title = Font.title3.weight(.semibold)
        static let headline = Font.headline
        static let body = Font.body
        static let bodyEmphasized = Font.body.weight(.semibold)
        static let callout = Font.callout
        static let address = Font.subheadline.weight(.medium)
        static let sectionHeader = Font.footnote.weight(.semibold)
        static let caption = Font.caption
        static let captionEmphasized = Font.caption.weight(.medium)
        static let footnote = Font.footnote
        static let tileLetter = Font.title2.weight(.bold)
        static let rowTitle = Font.body
        static let rowSubtitle = Font.footnote
        static let sheetTitle = Font.headline
        static let groupLabel = Font.footnote.weight(.medium)
    }

    // MARK: - SF Symbols (the only icon set)

    enum Symbol {
        /// Browser chrome: toolbar, address pill, address entry.
        static let chromeWeight: Font.Weight = .medium
        /// Settings, sheets and content rows.
        static let settingsWeight: Font.Weight = .regular

        static let toolbar = Font.system(size: Size.toolbarIcon, weight: chromeWeight)
        static let chromeSmall = Font.footnote.weight(chromeWeight)
        static let chromeCaption = Font.caption2.weight(chromeWeight)
        static let settingsGlyph = Font.system(size: Size.settingsIconGlyph, weight: settingsWeight)
        static let row = Font.footnote.weight(settingsWeight)
        static let chevron = Font.footnote.weight(settingsWeight)
        static let large = Font.title3.weight(settingsWeight)
        static let hero = Font.system(size: Size.errorSymbol, weight: .light)
        static let radio = Font.system(size: Size.radio, weight: settingsWeight)
        static let listIcon = Font.body.weight(settingsWeight)
        static let tile = Font.title3.weight(settingsWeight)
        static let emptyState = Font.system(size: Size.emptyStateIcon * 0.42, weight: .light)
    }

    // MARK: - Stroke, shadow, opacity

    enum Stroke {
        /// Physical pixels for hairlines; divide by `displayScale`.
        static let hairlinePixels: CGFloat = 1
        static let focus: CGFloat = 1.5
        static let midrib: CGFloat = 1
    }

    struct Shadow {
        let color: Color
        let radius: CGFloat
        let y: CGFloat

        static let chrome = Shadow(color: Colors.shadow, radius: 18, y: 8)
        static let card = Shadow(color: Colors.shadow.opacity(0.5), radius: 10, y: 4)
    }

    enum Opacity {
        static let disabled: Double = 0.35
        static let pressed: Double = 0.7
        static let scrim: Double = 0.45
        static let shadow: Double = 0.32
    }

    // MARK: - Motion (Reduce Motion aware)

    enum Motion {
        static let pressScale: CGFloat = 0.94

        static func spring(_ reduceMotion: Bool) -> Animation {
            reduceMotion ? .easeInOut(duration: 0.18) : .spring(response: 0.38, dampingFraction: 0.86)
        }

        static func slide(from edge: Edge, reduceMotion: Bool) -> AnyTransition {
            reduceMotion ? .opacity : .move(edge: edge).combined(with: .opacity)
        }

        static let press = Animation.easeOut(duration: 0.12)
        static let progress = Animation.easeOut(duration: 0.2)
        static let fade = Animation.easeOut(duration: 0.35)
    }

    // MARK: - Layout

    enum Layout {
        /// Space reserved under web content for the floating toolbar.
        static let webBottomInset: CGFloat = 112
        /// Points of continuous scrolling before the chrome collapses or expands.
        static let chromeScrollThreshold: CGFloat = 32
        static let screenPadding: CGFloat = Spacing.xl
        static let chromeHorizontalInset: CGFloat = Spacing.m
        static let favoriteColumns = 4
    }
}

extension View {
    /// Accent-green hierarchical rendering for decorative symbols (search, rows, about).
    func accentSymbol() -> some View {
        symbolRenderingMode(.hierarchical).foregroundStyle(Tokens.Colors.accent)
    }

    func shadow(_ token: Tokens.Shadow) -> some View {
        shadow(color: token.color, radius: token.radius, y: token.y)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    static func dynamic(dark: UInt32, light: UInt32) -> UIColor {
        UIColor { traits in
            traits.userInterfaceStyle == .light ? UIColor(hex: light) : UIColor(hex: dark)
        }
    }
}
