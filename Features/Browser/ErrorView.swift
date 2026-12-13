import SwiftUI

/// Binance-style failure screen: a muted symbol, one line of copy, one accent action.
struct ErrorView: View {
    let error: BrowserError
    let isRetrying: Bool
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: Tokens.Spacing.xl) {
            Image(systemName: error.symbolName)
                .font(Tokens.Symbol.hero)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .accessibilityHidden(true)

            Text(error.message)
                .font(Tokens.Typography.callout)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: Tokens.Size.maxReadableWidth)

            Button(action: onRetry) {
                HStack(spacing: Tokens.Spacing.s) {
                    if isRetrying {
                        ProgressView().tint(Tokens.Colors.accent)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                    Text("Try Again")
                }
                .font(Tokens.Typography.bodyEmphasized)
                .foregroundStyle(Tokens.Colors.accent)
                .frame(minHeight: Tokens.Size.minTapTarget)
                .padding(.horizontal, Tokens.Spacing.l)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(isRetrying)
        }
        .padding(Tokens.Spacing.xxxl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tokens.Colors.background.ignoresSafeArea())
    }
}
