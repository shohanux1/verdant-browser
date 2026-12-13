import SwiftUI
import UIKit

/// Expanded address entry (Opera-style): field pinned to the top with a clear button,
/// a suggestions card from homepage/favorites/history, and quick chips above the keyboard.
struct AddressBar: View {
    let initialText: String
    let searchEngine: SearchEngine
    let suggestions: (String) -> [Suggestion]
    let onSubmit: (String) -> Void
    let onSelect: (URL) -> Void
    let onCancel: () -> Void

    @State private var text: String
    @State private var canPaste = UIPasteboard.general.hasStrings
    @FocusState private var isFocused: Bool

    init(
        initialText: String,
        searchEngine: SearchEngine,
        suggestions: @escaping (String) -> [Suggestion],
        onSubmit: @escaping (String) -> Void,
        onSelect: @escaping (URL) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.initialText = initialText
        self.searchEngine = searchEngine
        self.suggestions = suggestions
        self.onSubmit = onSubmit
        self.onSelect = onSelect
        self.onCancel = onCancel
        _text = State(initialValue: initialText)
    }

    private var query: String {
        text == initialText ? "" : text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ZStack(alignment: .top) {
            Tokens.Colors.scrim
                .ignoresSafeArea()
                .onTapGesture(perform: onCancel)
                .accessibilityHidden(true)

            VStack(spacing: Tokens.Spacing.m) {
                HStack(spacing: Tokens.Spacing.m) {
                    field
                    Button("Cancel", action: onCancel)
                        .accessibilityIdentifier("address-cancel")
                        .font(Tokens.Typography.body)
                        .foregroundStyle(Tokens.Colors.accent)
                }
                suggestionCard
                Spacer(minLength: 0)
                chips
            }
            .padding(.horizontal, Tokens.Spacing.l)
            .padding(.top, Tokens.Spacing.s)
            .padding(.bottom, Tokens.Spacing.s)
        }
        .task {
            canPaste = UIPasteboard.general.hasStrings
            isFocused = true
        }
    }

    private var field: some View {
        HStack(spacing: Tokens.Spacing.s) {
            Image(systemName: "magnifyingglass")
                .font(Tokens.Symbol.chromeSmall)
                .accentSymbol()
            TextField("Search or enter address", text: $text)
                .font(Tokens.Typography.body)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .keyboardType(.webSearch)
                .textContentType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .focused($isFocused)
                .onSubmit { onSubmit(text) }
                .accessibilityIdentifier("address-field")
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Tokens.Colors.textSecondary)
                        .frame(width: Tokens.Size.minTapTarget, height: Tokens.Size.minTapTarget)
                }
                .accessibilityLabel("Clear text")
            }
        }
        .padding(.leading, Tokens.Spacing.l)
        .frame(height: Tokens.Size.fieldHeight)
        .background(Tokens.Colors.surface, in: Capsule())
        .overlay { Capsule().strokeBorder(Tokens.Colors.accent.opacity(0.6), lineWidth: Tokens.Stroke.focus) }
    }

    @ViewBuilder
    private var suggestionCard: some View {
        let items = suggestions(query)
        if !query.isEmpty || !items.isEmpty {
            VStack(spacing: 0) {
                if !query.isEmpty {
                    SuggestionRow(symbol: "magnifyingglass", title: query, subtitle: "Search \(searchEngine.displayName)") {
                        onSubmit(query)
                    }
                    if !items.isEmpty { divider }
                }
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    SuggestionRow(symbol: item.source.symbolName, title: item.title, subtitle: item.url.displayHost) {
                        onSelect(item.url)
                    }
                    if index < items.count - 1 { divider }
                }
            }
            .background(Tokens.Colors.surface, in: RoundedRectangle(cornerRadius: Tokens.Radius.sheet, style: .continuous))
            .overlay { Hairline(shape: RoundedRectangle(cornerRadius: Tokens.Radius.sheet, style: .continuous)) }
            .shadow(.card)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("address-suggestions")
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(Tokens.Colors.border)
            .frame(height: Tokens.Stroke.midrib)
            .padding(.leading, Tokens.Spacing.l + Tokens.Size.rowIcon + Tokens.Spacing.m)
    }

    /// Chips above the keyboard: dismiss, Paste & Go (system PasteButton, no permission prompt),
    /// and shortcuts for typing addresses.
    private var chips: some View {
        HStack(spacing: Tokens.Spacing.s) {
            Button(action: onCancel) {
                Image(systemName: "chevron.down")
                    .font(Tokens.Symbol.chromeSmall)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .frame(width: Tokens.Size.minTapTarget, height: Tokens.Size.minTapTarget)
                    .background(Tokens.Colors.elevated, in: Circle())
            }
            .accessibilityLabel("Dismiss")

            if canPaste {
                PasteButton(payloadType: String.self) { strings in
                    guard let pasted = strings.first else { return }
                    Task { @MainActor in onSubmit(pasted) }
                }
                .buttonBorderShape(.capsule)
                .labelStyle(.titleAndIcon)
                .tint(Tokens.Colors.accent)
                .accessibilityHint("Pastes and opens the copied text")
            }

            ForEach(["www.", ".com", "https://"], id: \.self) { snippet in
                Button(snippet) { insert(snippet) }
                    .font(Tokens.Typography.captionEmphasized)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .padding(.horizontal, Tokens.Spacing.m)
                    .frame(minHeight: Tokens.Size.collapsedPillHeight + Tokens.Spacing.xs)
                    .background(Tokens.Colors.elevated, in: Capsule())
            }
            Spacer(minLength: 0)
        }
    }

    private func insert(_ snippet: String) {
        if snippet == "https://" {
            if !text.hasPrefix("https://") { text = snippet + text }
        } else {
            text += snippet
        }
    }
}

private struct SuggestionRow: View {
    let symbol: String
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Tokens.Spacing.m) {
                Image(systemName: symbol)
                    .font(Tokens.Symbol.row)
                    .accentSymbol()
                    .frame(width: Tokens.Size.rowIcon, height: Tokens.Size.rowIcon)
                    .background(Tokens.Colors.elevated, in: RoundedRectangle(cornerRadius: Tokens.Radius.icon, style: .continuous))
                VStack(alignment: .leading, spacing: Tokens.Spacing.xxs) {
                    Text(title)
                        .font(Tokens.Typography.callout.weight(.semibold))
                        .foregroundStyle(Tokens.Colors.textPrimary)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(Tokens.Typography.caption)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.left")
                    .font(Tokens.Symbol.chromeCaption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            .padding(.horizontal, Tokens.Spacing.l)
            .padding(.vertical, Tokens.Spacing.m - Tokens.Spacing.xxs)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
