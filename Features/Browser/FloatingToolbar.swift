import SwiftUI

/// Comet-style floating chrome: a frosted card with the address pill on top and
/// navigation below. Collapses into a thin URL pill while scrolling (Solflare-style).
struct FloatingToolbar: View {
    @ObservedObject var store: WebViewStore
    let isFavorite: Bool
    let desktopMode: Bool
    let onAddressTap: () -> Void
    let onHome: () -> Void
    let onToggleFavorite: () -> Void
    let onToggleDesktopMode: () -> Void
    let onOpenSettings: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottom) {
            if store.isChromeCollapsed {
                collapsedPill
                    .transition(Tokens.Motion.slide(from: .bottom, reduceMotion: reduceMotion))
            } else {
                expandedCard
                    .transition(Tokens.Motion.slide(from: .bottom, reduceMotion: reduceMotion))
            }
        }
        .animation(Tokens.Motion.spring(reduceMotion), value: store.isChromeCollapsed)
    }

    // MARK: Expanded

    private var expandedCard: some View {
        VStack(spacing: Tokens.Spacing.s) {
            AddressPill(
                url: store.showsStartPage ? nil : store.currentURL,
                isLoading: store.isLoading,
                progress: store.loadProgress,
                hidesProgress: store.showsStartPage,
                canReload: store.isShowingWebPage || store.error != nil,
                onTap: onAddressTap,
                onReloadOrStop: store.reloadOrStop
            )

            HStack(spacing: 0) {
                ToolbarIconButton(symbol: "chevron.backward", label: "Back", isEnabled: store.canNavigateBack, action: store.goBack)
                    .accessibilityIdentifier("toolbar-back")
                ToolbarIconButton(symbol: "chevron.forward", label: "Forward", isEnabled: store.canGoForward, action: store.goForward)
                    .accessibilityIdentifier("toolbar-forward")
                ToolbarIconButton(symbol: "house", label: "Home", action: onHome)
                    .accessibilityIdentifier("toolbar-home")
                shareButton
                menu
            }
        }
        .padding(Tokens.Spacing.s)
        .background { ChromeBackground(shape: RoundedRectangle(cornerRadius: Tokens.Radius.chrome, style: .continuous)) }
    }

    @ViewBuilder
    private var shareButton: some View {
        if let url = store.currentURL, store.isShowingWebPage {
            ShareLink(item: url) {
                ToolbarIcon(symbol: "square.and.arrow.up", isEnabled: true)
            }
            .buttonStyle(PressableButtonStyle())
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Share")
        } else {
            ToolbarIconButton(symbol: "square.and.arrow.up", label: "Share", isEnabled: false) {}
        }
    }

    private var menu: some View {
        Menu {
            if store.isShowingWebPage {
                Button(action: onToggleFavorite) {
                    Label(isFavorite ? "Remove from Favorites" : "Add to Favorites", systemImage: isFavorite ? "star.slash" : "star")
                }
                Button(action: onToggleDesktopMode) {
                    Label(desktopMode ? "Request Mobile Site" : "Request Desktop Site", systemImage: desktopMode ? "iphone" : "desktopcomputer")
                }
                Divider()
            }
            Button(action: onOpenSettings) {
                Label("Settings", systemImage: "gearshape")
            }
            .accessibilityIdentifier("menu-settings")
        } label: {
            ToolbarIcon(symbol: "ellipsis", isEnabled: true)
        }
        .frame(maxWidth: .infinity)
        .accessibilityLabel("More")
        .accessibilityIdentifier("toolbar-menu")
    }

    // MARK: Collapsed

    private var collapsedPill: some View {
        Button(action: store.expandChrome) {
            HStack(spacing: Tokens.Spacing.xs + Tokens.Spacing.xxs) {
                if store.currentURL?.scheme == "https" {
                    Image(systemName: "lock.fill").font(Tokens.Symbol.chromeCaption)
                }
                Text(store.showsStartPage ? "Verdant" : (store.currentURL?.displayHost ?? "Verdant"))
                    .font(Tokens.Typography.captionEmphasized)
                    .lineLimit(1)
            }
            .foregroundStyle(Tokens.Colors.textPrimary)
            .padding(.horizontal, Tokens.Spacing.l)
            .frame(height: Tokens.Size.collapsedPillHeight)
            .background { ChromeBackground(shape: Capsule()) }
            .overlay(alignment: .bottom) {
                LoadProgressLine(progress: store.loadProgress, isHidden: store.showsStartPage)
                    .padding(.horizontal, Tokens.Spacing.m)
            }
            .frame(minHeight: Tokens.Size.minTapTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("Show toolbar")
        .accessibilityIdentifier("chrome-collapsed")
        .accessibilityValue(store.currentURL?.displayHost ?? "")
    }
}

/// The tappable address field inside the chrome.
private struct AddressPill: View {
    let url: URL?
    let isLoading: Bool
    let progress: LoadProgress
    let hidesProgress: Bool
    let canReload: Bool
    let onTap: () -> Void
    let onReloadOrStop: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onTap) {
                HStack(spacing: Tokens.Spacing.s) {
                    Image(systemName: leadingSymbol)
                        .font(Tokens.Symbol.chromeSmall)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                    Text(url?.displayHost ?? "Search or enter address")
                        .font(Tokens.Typography.address)
                        .foregroundStyle(url == nil ? Tokens.Colors.textSecondary : Tokens.Colors.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.leading, Tokens.Spacing.m + Tokens.Spacing.xxs)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Address")
            .accessibilityIdentifier("address-pill")
            .accessibilityValue(url?.absoluteString ?? "Search or enter address")
            .accessibilityHint("Double tap to edit")

            if canReload {
                Button(action: onReloadOrStop) {
                    Image(systemName: isLoading ? "xmark" : "arrow.clockwise")
                        .font(Tokens.Symbol.chromeSmall)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                        .frame(width: Tokens.Size.minTapTarget, height: Tokens.Size.addressPillHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel(isLoading ? "Stop" : "Reload")
                .accessibilityIdentifier("reload-stop")
            }
        }
        .frame(height: Tokens.Size.addressPillHeight)
        .background(Tokens.Colors.elevated, in: Capsule())
        .overlay { Hairline(shape: Capsule()) }
        .overlay(alignment: .bottom) {
            LoadProgressLine(progress: progress, isHidden: hidesProgress)
                .padding(.horizontal, Tokens.Spacing.l)
                .offset(y: Tokens.Spacing.xs)
        }
    }

    private var leadingSymbol: String {
        guard let url else { return "magnifyingglass" }
        return url.scheme == "https" ? "lock.fill" : "globe"
    }
}

private struct ToolbarIcon: View {
    let symbol: String
    let isEnabled: Bool

    var body: some View {
        Image(systemName: symbol)
            .font(Tokens.Symbol.toolbar)
            .foregroundStyle(Tokens.Colors.textPrimary)
            .opacity(isEnabled ? 1 : Tokens.Opacity.disabled)
            .frame(maxWidth: .infinity, minHeight: Tokens.Size.minTapTarget)
            .contentShape(Rectangle())
    }
}

private struct ToolbarIconButton: View {
    let symbol: String
    let label: String
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ToolbarIcon(symbol: symbol, isEnabled: isEnabled)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!isEnabled)
        .frame(maxWidth: .infinity)
        .accessibilityLabel(label)
    }
}
