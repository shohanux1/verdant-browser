import SwiftUI

/// Start page (Comet / Brave style): mark, large search field, favorites grid, recent sites.
struct HomeView: View {
    @ObservedObject var library: LibraryStore
    let onOpen: (URL) -> Void
    let onSearchTap: () -> Void

    @State private var isEditingFavorites = false
    @State private var draft: FavoriteDraft?

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: Tokens.Spacing.m, alignment: .top),
        count: Tokens.Layout.favoriteColumns
    )

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Spacing.xxxl) {
                header
                searchField
                favorites
                if library.history.isEmpty {
                    EmptyState(symbol: "clock", title: "No recent sites", message: "Pages you visit will show up here.")
                        .frame(maxWidth: .infinity)
                        .padding(.top, Tokens.Spacing.l)
                } else {
                    recents
                }
            }
            .padding(.horizontal, Tokens.Layout.screenPadding)
            .padding(.top, Tokens.Spacing.huge)
            .padding(.bottom, Tokens.Layout.webBottomInset + Tokens.Spacing.l)
            .frame(maxWidth: Tokens.Size.maxReadableWidth)
            .frame(maxWidth: .infinity)
        }
        .background(Tokens.Colors.background.ignoresSafeArea())
        .sheet(item: $draft) { draft in
            FavoriteEditSheet(draft: draft) { saved in
                save(saved)
            } onDelete: { id in
                library.removeFavorite(id: id)
            }
        }
    }

    private var header: some View {
        HStack(spacing: Tokens.Spacing.m) {
            VerdantMark(size: Tokens.Size.markSmall)
            Text("Verdant")
                .font(Tokens.Typography.display)
                .foregroundStyle(Tokens.Colors.textPrimary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var searchField: some View {
        Button(action: onSearchTap) {
            HStack(spacing: Tokens.Spacing.m) {
                Image(systemName: "magnifyingglass")
                    .font(Tokens.Symbol.large)
                    .accentSymbol()
                Text("Search or enter address")
                    .font(Tokens.Typography.body)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Tokens.Spacing.xl)
            .frame(height: Tokens.Size.buttonHeight + Tokens.Spacing.xs)
            .background(Tokens.Colors.surface, in: RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous))
            .overlay { Hairline(shape: RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous)) }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("Search or enter address")
    }

    private var favorites: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.l) {
            SectionHeader(title: "Favorites") {
                Button(isEditingFavorites ? "Done" : "Edit") { isEditingFavorites.toggle() }
                    .font(Tokens.Typography.sectionHeader)
                    .foregroundStyle(Tokens.Colors.accent)
            }

            LazyVGrid(columns: columns, spacing: Tokens.Spacing.l) {
                ForEach(library.favorites) { favorite in
                    FavoriteTile(favorite: favorite, isEditing: isEditingFavorites) {
                        if isEditingFavorites {
                            draft = FavoriteDraft(favorite: favorite)
                        } else {
                            onOpen(favorite.url)
                        }
                    } onDelete: {
                        library.removeFavorite(id: favorite.id)
                    }
                    .contextMenu {
                        Button { draft = FavoriteDraft(favorite: favorite) } label: { Label("Edit", systemImage: "pencil") }
                        Button(role: .destructive) { library.removeFavorite(id: favorite.id) } label: {
                            Label("Remove", systemImage: "trash")
                        }
                    }
                }
                AddFavoriteTile { draft = FavoriteDraft() }
            }
        }
    }

    private var recents: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.m) {
            SectionHeader(title: "Recent") {
                Button("Clear") { library.clearHistory() }
                    .font(Tokens.Typography.sectionHeader)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            VStack(spacing: 0) {
                let entries = Array(library.history.prefix(8))
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    RecentRow(entry: entry) { onOpen(entry.url) }
                    if index < entries.count - 1 {
                        Rectangle()
                            .fill(Tokens.Colors.border)
                            .frame(height: Tokens.Stroke.midrib)
                            .padding(.leading, Tokens.Spacing.l + Tokens.Size.rowIcon + Tokens.Spacing.m)
                    }
                }
            }
            .background(Tokens.Colors.surface, in: RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous))
            .overlay { Hairline(shape: RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous)) }
        }
    }

    private func save(_ saved: FavoriteDraft) {
        guard let url = saved.resolvedURL else { return }
        if let id = saved.favoriteID {
            library.updateFavorite(Favorite(id: id, title: saved.title, url: url))
        } else {
            library.addFavorite(title: saved.title, url: url)
        }
    }
}

private struct SectionHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack {
            Text(title.uppercased())
                .font(Tokens.Typography.sectionHeader)
                .tracking(0.6)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            trailing()
        }
    }
}

private struct FavoriteTile: View {
    let favorite: Favorite
    let isEditing: Bool
    let onTap: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: Tokens.Spacing.s) {
                FaviconImage(url: favorite.url, size: Tokens.Size.favoriteIcon) {
                    Text(initial)
                        .font(Tokens.Typography.tileLetter)
                        .foregroundStyle(tint)
                }
                    .frame(width: Tokens.Size.favoriteTile, height: Tokens.Size.favoriteTile)
                    .background(Tokens.Colors.elevated, in: RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous))
                    .overlay { Hairline(shape: RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous)) }
                    .overlay(alignment: .topLeading) {
                        if isEditing {
                            Image(systemName: "minus.circle.fill")
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(Tokens.Colors.textPrimary, Tokens.Colors.destructive)
                                .font(.title3)
                                .offset(x: -Tokens.Spacing.s, y: -Tokens.Spacing.s)
                                .onTapGesture(perform: onDelete)
                                .accessibilityLabel("Remove \(favorite.title)")
                                .accessibilityAddTraits(.isButton)
                        }
                    }
                Text(favorite.title)
                    .font(Tokens.Typography.caption)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(favorite.title)
        .accessibilityHint(isEditing ? "Double tap to edit" : "Double tap to open")
    }

    private var initial: String {
        String(favorite.title.first ?? favorite.url.displayHost.first ?? "•").uppercased()
    }

    /// Stable across launches (unlike `hashValue`), so a site keeps its color.
    private var tint: Color {
        let tints = Tokens.Colors.favoriteTints
        let hash = favorite.url.displayHost.unicodeScalars.reduce(UInt32(5381)) { ($0 &* 33) &+ $1.value }
        return tints[Int(hash % UInt32(tints.count))]
    }
}

private struct AddFavoriteTile: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Tokens.Spacing.s) {
                Image(systemName: "plus")
                    .font(Tokens.Symbol.large)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .frame(width: Tokens.Size.favoriteTile, height: Tokens.Size.favoriteTile)
                    .overlay {
                        RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous)
                            .strokeBorder(Tokens.Colors.border, style: StrokeStyle(lineWidth: Tokens.Stroke.focus, dash: [Tokens.Spacing.xs]))
                    }
                Text("Add")
                    .font(Tokens.Typography.caption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("Add favorite")
        .accessibilityIdentifier("home-add-favorite")
    }
}

private struct RecentRow: View {
    let entry: HistoryEntry
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Tokens.Spacing.m) {
                FaviconImage(url: entry.url, size: Tokens.Size.rowFavicon) {
                    Image(systemName: "clock")
                        .font(Tokens.Symbol.row)
                        .accentSymbol()
                }
                    .frame(width: Tokens.Size.rowIcon, height: Tokens.Size.rowIcon)
                    .background(Tokens.Colors.elevated, in: RoundedRectangle(cornerRadius: Tokens.Radius.icon, style: .continuous))
                VStack(alignment: .leading, spacing: Tokens.Spacing.xxs) {
                    Text(entry.title)
                        .font(Tokens.Typography.callout.weight(.medium))
                        .foregroundStyle(Tokens.Colors.textPrimary)
                        .lineLimit(1)
                    Text(entry.url.displayHost)
                        .font(Tokens.Typography.caption)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Tokens.Spacing.l)
            .padding(.vertical, Tokens.Spacing.m - Tokens.Spacing.xxs)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
