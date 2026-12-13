import SwiftUI

/// Frosted, dark-tinted background with a hairline border, used by the floating chrome.
struct ChromeBackground<S: InsettableShape>: View {
    let shape: S
    var showsShadow = true

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        shape
            .fill(.ultraThinMaterial)
            .overlay { shape.fill(Tokens.Colors.chromeTint) }
            .overlay { shape.strokeBorder(Tokens.Colors.border, lineWidth: Tokens.Stroke.hairlinePixels / displayScale) }
            .shadow(showsShadow ? .chrome : Tokens.Shadow(color: .clear, radius: 0, y: 0))
    }
}

/// A hairline border on any shape, sized in physical pixels.
struct Hairline<S: InsettableShape>: View {
    let shape: S
    var color: Color = Tokens.Colors.border

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        shape.strokeBorder(color, lineWidth: Tokens.Stroke.hairlinePixels / displayScale)
    }
}

/// Scales down slightly while pressed, or only dims when Reduce Motion is on.
struct PressableButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? Tokens.Motion.pressScale : 1)
            .opacity(configuration.isPressed ? Tokens.Opacity.pressed : 1)
            .animation(Tokens.Motion.press, value: configuration.isPressed)
    }
}

/// Full-width capsule button in the accent color.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tokens.Typography.bodyEmphasized)
            .foregroundStyle(isEnabled ? Tokens.Colors.onAccent : Tokens.Colors.textSecondary)
            .frame(maxWidth: .infinity, minHeight: Tokens.Size.buttonHeight)
            .background(isEnabled ? Tokens.Colors.accent : Tokens.Colors.elevated, in: Capsule())
            .opacity(configuration.isPressed ? Tokens.Opacity.pressed : 1)
            .animation(Tokens.Motion.press, value: configuration.isPressed)
    }
}

/// Circular close button used on sheets (Rivian / Arc Search style).
struct CloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(Tokens.Symbol.chromeSmall)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .frame(width: Tokens.Size.closeButton, height: Tokens.Size.closeButton)
                .background(Tokens.Colors.elevated, in: Circle())
                .frame(width: Tokens.Size.minTapTarget, height: Tokens.Size.minTapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("Close")
        .accessibilityIdentifier("sheet-close")
    }
}
