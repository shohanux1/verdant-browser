import SwiftUI

// Shared building blocks. Patterns adapted from the Mobbin references:
// Comet (sheet header, grouped rows), BeReal (choice rows), Suno (action tiles),
// Coinbase Wallet / Ladder / Disney+ (empty states). Only Verdant's own tokens are used.

// MARK: - Sheet header (Comet)

/// Circular close button at the leading edge with a centered title.
struct SheetHeader: View {
    let title: String
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Text(title)
                .font(Tokens.Typography.sheetTitle)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            HStack {
                CloseButton(action: onClose)
                Spacer()
            }
        }
        .padding(.horizontal, Tokens.Spacing.s)
        .padding(.top, Tokens.Spacing.s)
    }
}

// MARK: - Grouped list (Comet)

/// A rounded card holding rows separated by inset dividers.
struct GroupedCard<Content: View>: View {
    var label: String?
    var footer: String?
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.s) {
            if let label {
                Text(label)
                    .font(Tokens.Typography.groupLabel)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .padding(.leading, Tokens.Spacing.xs)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(spacing: 0) {
                content()
            }
            .background(Tokens.Colors.surface, in: RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous))
            .overlay { Hairline(shape: RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous)) }
            if let footer {
                Text(footer)
                    .font(Tokens.Typography.footnote)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .padding(.horizontal, Tokens.Spacing.xs)
            }
        }
    }
}

/// Divider inset to line up with row titles.
struct RowDivider: View {
    var body: some View {
        Rectangle()
            .fill(Tokens.Colors.border)
            .frame(height: Tokens.Stroke.midrib)
            .padding(.leading, Tokens.Spacing.l + Tokens.Size.listIcon + Tokens.Spacing.m)
    }
}

/// What appears at the trailing edge of a list row.
enum RowAccessory {
    case none
    case chevron
    case external
    case value(String)
    case valueChevron(String)
}

/// Monochrome outline icon, title and accessory (Comet settings row).
struct ListRow: View {
    let title: String
    let symbol: String
    var accessory: RowAccessory = .none
    var role: ButtonRole?

    var body: some View {
        HStack(spacing: Tokens.Spacing.m) {
            Image(systemName: symbol)
                .font(Tokens.Symbol.listIcon)
                .foregroundStyle(role == .destructive ? Tokens.Colors.destructive : Tokens.Colors.textPrimary)
                .frame(width: Tokens.Size.listIcon)
                .accessibilityHidden(true)
            Text(title)
                .font(Tokens.Typography.rowTitle)
                .foregroundStyle(role == .destructive ? Tokens.Colors.destructive : Tokens.Colors.textPrimary)
            Spacer(minLength: Tokens.Spacing.s)
            accessoryView
        }
        .padding(.horizontal, Tokens.Spacing.l)
        .frame(minHeight: Tokens.Size.listRowHeight)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var accessoryView: some View {
        switch accessory {
        case .none:
            EmptyView()
        case .chevron:
            chevron
        case .external:
            Image(systemName: "arrow.up.right.square")
                .font(Tokens.Symbol.chevron)
                .foregroundStyle(Tokens.Colors.textSecondary)
        case .value(let value):
            valueText(value)
        case .valueChevron(let value):
            HStack(spacing: Tokens.Spacing.s) {
                valueText(value)
                chevron
            }
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(Tokens.Symbol.chevron)
            .foregroundStyle(Tokens.Colors.textSecondary)
    }

    private func valueText(_ value: String) -> some View {
        Text(value)
            .font(Tokens.Typography.rowTitle)
            .foregroundStyle(Tokens.Colors.textSecondary)
            .lineLimit(1)
    }
}

/// A list row with a trailing switch.
struct ToggleRow: View {
    let title: String
    let symbol: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: Tokens.Spacing.m) {
                Image(systemName: symbol)
                    .font(Tokens.Symbol.listIcon)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .frame(width: Tokens.Size.listIcon)
                    .accessibilityHidden(true)
                Text(title)
                    .font(Tokens.Typography.rowTitle)
                    .foregroundStyle(Tokens.Colors.textPrimary)
            }
        }
        .tint(Tokens.Colors.accent)
        .padding(.horizontal, Tokens.Spacing.l)
        .frame(minHeight: Tokens.Size.listRowHeight)
    }
}

// MARK: - Choice rows (BeReal)

/// One option in a single-choice list: icon, title, optional subtitle, trailing radio.
struct ChoiceRow: View {
    let title: String
    var subtitle: String?
    let symbol: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Tokens.Spacing.m) {
                Image(systemName: symbol)
                    .font(Tokens.Symbol.listIcon)
                    .foregroundStyle(isSelected ? Tokens.Colors.accent : Tokens.Colors.textPrimary)
                    .frame(width: Tokens.Size.listIcon)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Tokens.Spacing.xxs) {
                    Text(title)
                        .font(Tokens.Typography.rowTitle)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                    if let subtitle {
                        Text(subtitle)
                            .font(Tokens.Typography.rowSubtitle)
                            .foregroundStyle(Tokens.Colors.textSecondary)
                    }
                }
                Spacer(minLength: Tokens.Spacing.s)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(Tokens.Symbol.radio)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(isSelected ? Tokens.Colors.accent : Tokens.Colors.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Tokens.Spacing.l)
            .padding(.vertical, Tokens.Spacing.m)
            .frame(minHeight: Tokens.Size.listRowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// A full page that picks one value from a list of options.
struct ChoiceList<Value: Hashable>: View {
    struct Option {
        let value: Value
        let title: String
        var subtitle: String?
        let symbol: String
    }

    let title: String
    var message: String?
    let options: [Option]
    @Binding var selection: Value

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Spacing.l) {
                if let message {
                    Text(message)
                        .font(Tokens.Typography.callout)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                }
                GroupedCard {
                    ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                        ChoiceRow(title: option.title, subtitle: option.subtitle, symbol: option.symbol,
                                  isSelected: option.value == selection) {
                            Haptics.tap()
                            selection = option.value
                        }
                        if index < options.count - 1 { RowDivider() }
                    }
                }
            }
            .padding(Tokens.Layout.screenPadding)
        }
        .background(Tokens.Colors.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Action tiles (Suno)

/// Equal-width tile with an icon over a short label.
struct ActionTile<Label: View>: View {
    @ViewBuilder let label: () -> Label

    var body: some View {
        label()
            .frame(maxWidth: .infinity, minHeight: Tokens.Size.actionTileHeight)
            .background(Tokens.Colors.elevated, in: RoundedRectangle(cornerRadius: Tokens.Radius.card, style: .continuous))
            .contentShape(Rectangle())
    }
}

/// The standard content of an action tile.
struct ActionTileLabel: View {
    let title: String
    let symbol: String
    var isActive = false

    var body: some View {
        VStack(spacing: Tokens.Spacing.s) {
            Image(systemName: symbol)
                .font(Tokens.Symbol.tile)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(isActive ? Tokens.Colors.accent : Tokens.Colors.textPrimary)
            Text(title)
                .font(Tokens.Typography.captionEmphasized)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, Tokens.Spacing.xs)
    }
}

// MARK: - Empty state (Coinbase Wallet / Ladder / Disney+)

/// Symbol in a soft circle, optional title, one line of copy, optional action.
struct EmptyState: View {
    let symbol: String
    var title: String?
    let message: String
    var actionTitle: String?
    var actionSymbol: String?
    var isWorking = false
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: Tokens.Spacing.l) {
            Image(systemName: symbol)
                .font(Tokens.Symbol.emptyState)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .frame(width: Tokens.Size.emptyStateIcon, height: Tokens.Size.emptyStateIcon)
                .background(Tokens.Colors.elevated, in: Circle())
                .accessibilityHidden(true)

            VStack(spacing: Tokens.Spacing.s) {
                if let title {
                    Text(title)
                        .font(Tokens.Typography.title)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                }
                Text(message)
                    .font(Tokens.Typography.callout)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: Tokens.Size.maxReadableWidth)

            if let actionTitle, let action {
                Button(action: action) {
                    HStack(spacing: Tokens.Spacing.s) {
                        if isWorking {
                            ProgressView().tint(Tokens.Colors.accent)
                        } else if let actionSymbol {
                            Image(systemName: actionSymbol).font(Tokens.Symbol.chromeSmall)
                        }
                        Text(actionTitle)
                    }
                    .font(Tokens.Typography.bodyEmphasized)
                    .foregroundStyle(Tokens.Colors.accent)
                    .frame(minHeight: Tokens.Size.minTapTarget)
                    .padding(.horizontal, Tokens.Spacing.l)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())
                .disabled(isWorking)
            }
        }
    }
}
