import SwiftUI

/// Load failure (Binance-style): muted symbol, one line of copy, one accent action.
struct ErrorView: View {
    let error: BrowserError
    let isRetrying: Bool
    let onRetry: () -> Void

    var body: some View {
        EmptyState(
            symbol: error.symbolName,
            message: error.message,
            actionTitle: "Try Again",
            actionSymbol: "arrow.clockwise",
            isWorking: isRetrying,
            action: onRetry
        )
        .padding(Tokens.Spacing.xxxl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tokens.Colors.background.ignoresSafeArea())
    }
}
