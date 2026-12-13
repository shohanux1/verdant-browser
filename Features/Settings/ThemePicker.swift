import SwiftUI

/// "App Theme" (Starling style): a description, then one card with three phone previews
/// and radio indicators.
struct ThemePicker: View {
    @Binding var selection: AppTheme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Spacing.l) {
                Text("Choose how Verdant looks. Light, dark, or match your device. Websites keep their own appearance.")
                    .font(Tokens.Typography.callout)
                    .foregroundStyle(Tokens.Colors.textSecondary)

                HStack(alignment: .top, spacing: Tokens.Spacing.m) {
                    ForEach(AppTheme.allCases) { theme in
                        ThemeOption(theme: theme, isSelected: selection == theme) {
                            Haptics.tap()
                            selection = theme
                        }
                    }
                }
                .padding(Tokens.Spacing.l)
                .background(Tokens.Colors.surface, in: RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous))
                .overlay { Hairline(shape: RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous)) }
            }
            .padding(Tokens.Layout.screenPadding)
        }
        .background(Tokens.Colors.background.ignoresSafeArea())
        .navigationTitle("App Theme")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ThemeOption: View {
    let theme: AppTheme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Tokens.Spacing.m) {
                preview
                    .frame(height: Tokens.Size.themePreviewHeight)
                    .clipShape(RoundedRectangle(cornerRadius: Tokens.Radius.field, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: Tokens.Radius.field, style: .continuous)
                            .strokeBorder(isSelected ? Tokens.Colors.accent : Tokens.Colors.border, lineWidth: Tokens.Stroke.focus)
                    }
                Text(theme.title)
                    .font(Tokens.Typography.callout.weight(.semibold))
                    .foregroundStyle(Tokens.Colors.textPrimary)
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(Tokens.Symbol.radio)
                    .foregroundStyle(isSelected ? Tokens.Colors.accent : Tokens.Colors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(theme.title)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    @ViewBuilder
    private var preview: some View {
        switch theme {
        case .light:
            MiniBrowser(palette: .light)
        case .dark:
            MiniBrowser(palette: .dark)
        case .system:
            HStack(spacing: 0) {
                MiniBrowser(palette: .light)
                    .frame(maxWidth: .infinity)
                    .clipped()
                MiniBrowser(palette: .dark)
                    .frame(maxWidth: .infinity)
                    .clipped()
            }
        }
    }
}

/// A tiny drawing of Verdant's start page in a given palette.
private struct MiniBrowser: View {
    let palette: Tokens.PreviewPalette

    var body: some View {
        ZStack(alignment: .bottom) {
            palette.background
            VStack(alignment: .leading, spacing: Tokens.Spacing.xs + Tokens.Spacing.xxs) {
                Circle()
                    .fill(Tokens.Colors.accent)
                    .frame(width: Tokens.Spacing.m, height: Tokens.Spacing.m)
                    .frame(maxWidth: .infinity)
                Capsule().fill(palette.elevated).frame(height: Tokens.Spacing.s)
                ForEach(0..<4, id: \.self) { index in
                    HStack(spacing: Tokens.Spacing.xs) {
                        Circle().fill(palette.secondary.opacity(0.6)).frame(width: Tokens.Spacing.xs + Tokens.Spacing.xxs)
                        Capsule().fill(palette.secondary.opacity(0.35))
                            .frame(height: Tokens.Spacing.xs)
                            .padding(.trailing, CGFloat(index % 2) * Tokens.Spacing.m)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(Tokens.Spacing.s)
            Capsule()
                .fill(palette.surface)
                .overlay { Capsule().strokeBorder(palette.secondary.opacity(0.3), lineWidth: Tokens.Stroke.midrib) }
                .frame(height: Tokens.Spacing.m)
                .padding(Tokens.Spacing.s)
        }
        .accessibilityHidden(true)
    }
}
