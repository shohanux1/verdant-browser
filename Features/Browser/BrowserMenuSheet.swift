import SwiftUI

/// The ••• menu as a Suno-style action sheet: page header, three action tiles, then a
/// grouped list.
struct BrowserMenuSheet: View {
    let url: URL?
    let title: String?
    let isFavorite: Bool
    let desktopMode: Bool
    let onToggleFavorite: () -> Void
    let onToggleDesktopMode: () -> Void
    let onHome: () -> Void
    let onSettings: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: Tokens.Spacing.l) {
            header

            HStack(spacing: Tokens.Spacing.m) {
                shareTile
                Button {
                    onToggleFavorite()
                } label: {
                    ActionTile {
                        ActionTileLabel(title: isFavorite ? "Favorited" : "Favorite", symbol: isFavorite ? "star.fill" : "star", isActive: isFavorite)
                    }
                }
                .buttonStyle(PressableButtonStyle())
                .disabled(url == nil)
                .opacity(url == nil ? Tokens.Opacity.disabled : 1)

                Button {
                    onToggleDesktopMode()
                    dismiss()
                } label: {
                    ActionTile {
                        ActionTileLabel(title: desktopMode ? "Mobile Site" : "Desktop Site", symbol: desktopMode ? "iphone" : "desktopcomputer")
                    }
                }
                .buttonStyle(PressableButtonStyle())
                .disabled(url == nil)
                .opacity(url == nil ? Tokens.Opacity.disabled : 1)
            }

            GroupedCard {
                Button {
                    dismiss()
                    onHome()
                } label: {
                    ListRow(title: "Home", symbol: "house", accessory: .chevron)
                }
                .buttonStyle(.plain)
                RowDivider()
                Button(action: onSettings) {
                    ListRow(title: "Settings", symbol: "gearshape", accessory: .chevron)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("menu-settings")
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Tokens.Layout.screenPadding)
        .padding(.top, Tokens.Spacing.l)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Tokens.Radius.sheet)
        .presentationBackground(Tokens.Colors.background)
    }

    private var header: some View {
        HStack(spacing: Tokens.Spacing.m) {
            Group {
                if let url {
                    FaviconImage(url: url, size: Tokens.Size.markSmall) { VerdantMark(size: Tokens.Size.markSmall) }
                } else {
                    VerdantMark(size: Tokens.Size.markSmall)
                }
            }
            .frame(width: Tokens.Size.markSmall, height: Tokens.Size.markSmall)

            VStack(alignment: .leading, spacing: Tokens.Spacing.xxs) {
                Text(pageTitle)
                    .font(Tokens.Typography.bodyEmphasized)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .lineLimit(1)
                Text(url?.displayHost ?? "Start page")
                    .font(Tokens.Typography.footnote)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: Tokens.Spacing.s)
            CloseButton { dismiss() }
        }
    }

    private var pageTitle: String {
        if let title, !title.isEmpty { return title }
        return url == nil ? "Verdant" : (url?.displayHost ?? "Verdant")
    }

    @ViewBuilder
    private var shareTile: some View {
        if let url {
            ShareLink(item: url) {
                ActionTile { ActionTileLabel(title: "Share", symbol: "square.and.arrow.up") }
            }
            .buttonStyle(PressableButtonStyle())
        } else {
            ActionTile { ActionTileLabel(title: "Share", symbol: "square.and.arrow.up") }
                .opacity(Tokens.Opacity.disabled)
                .accessibilityHidden(true)
        }
    }
}
