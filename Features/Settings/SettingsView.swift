import SwiftUI

/// Settings sheet (Arc Search / Comet style): quick actions on top, then grouped rows
/// with icons in rounded squares.
struct SettingsView: View {
    @ObservedObject var settings: SettingsViewModel
    @ObservedObject var library: LibraryStore

    @Environment(\.dismiss) private var dismiss
    @State private var isEditingHomepage = false
    @State private var isClearingData = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: Tokens.Spacing.m) {
                        QuickActionButton(title: "Homepage", symbol: "house") { isEditingHomepage = true }
                            .accessibilityIdentifier("settings-quick-homepage")
                        QuickActionButton(title: "Clear Data", symbol: "trash") { isClearingData = true }
                            .accessibilityIdentifier("settings-quick-clear-data")
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                Section("General") {
                    Button { isEditingHomepage = true } label: {
                        SettingsRow(title: "Homepage", symbol: "house.fill", tint: Tokens.Colors.Icon.green, value: settings.homepageDisplay, showsChevron: true)
                    }
                    Picker(selection: $settings.searchEngine) {
                        ForEach(SearchEngine.allCases) { Text($0.displayName).tag($0) }
                    } label: {
                        SettingsRow(title: "Search Engine", symbol: "magnifyingglass", tint: Tokens.Colors.Icon.blue)
                    }
                    Picker(selection: $settings.launchBehavior) {
                        ForEach(LaunchBehavior.allCases) { Text($0.title).tag($0) }
                    } label: {
                        SettingsRow(title: "On Launch", symbol: "clock.arrow.circlepath", tint: Tokens.Colors.Icon.indigo)
                    }
                }

                Section("Appearance") {
                    NavigationLink {
                        ThemePicker(selection: $settings.theme)
                    } label: {
                        SettingsRow(title: "Theme", symbol: "paintbrush.fill", tint: Tokens.Colors.Icon.purple, value: settings.theme.title)
                    }
                    .accessibilityIdentifier("settings-theme")
                }

                Section {
                    Toggle(isOn: $settings.javaScriptEnabled) {
                        SettingsRow(title: "JavaScript", symbol: "curlybraces", tint: Tokens.Colors.Icon.orange)
                    }
                    Toggle(isOn: $settings.autoplayEnabled) {
                        SettingsRow(title: "Autoplay Media", symbol: "play.rectangle.fill", tint: Tokens.Colors.Icon.pink)
                    }
                    Toggle(isOn: $settings.desktopMode) {
                        SettingsRow(title: "Desktop Sites", symbol: "desktopcomputer", tint: Tokens.Colors.Icon.indigo)
                    }
                } header: {
                    Text("Browsing")
                } footer: {
                    Text("JavaScript changes apply on the next page load. Autoplay applies the next time Verdant opens.")
                }

                Section {
                    Picker(selection: $settings.orientation) {
                        ForEach(OrientationPreference.allCases) { Text($0.title).tag($0) }
                    } label: {
                        SettingsRow(title: "Orientation", symbol: "rotate.right", tint: Tokens.Colors.Icon.teal)
                    }
                    Toggle(isOn: $settings.hideToolbarOnScroll) {
                        SettingsRow(title: "Hide Toolbar on Scroll", symbol: "arrow.up.and.down", tint: Tokens.Colors.Icon.green)
                    }
                    Toggle(isOn: $settings.alwaysImmersive) {
                        SettingsRow(title: "Always Immersive", symbol: "arrow.up.left.and.arrow.down.right", tint: Tokens.Colors.Icon.gray)
                    }
                } header: {
                    Text("Display")
                } footer: {
                    Text("Always Immersive keeps the toolbar collapsed and hides the status bar. Videos can always rotate in fullscreen.")
                }

                Section {
                    Toggle(isOn: $settings.blockTrackers) {
                        SettingsRow(title: "Block Trackers", symbol: "shield.lefthalf.filled", tint: Tokens.Colors.Icon.teal)
                    }
                    Button { isClearingData = true } label: {
                        SettingsRow(title: "Clear Website Data", symbol: "trash.fill", tint: Tokens.Colors.Icon.red, showsChevron: true)
                    }
                    NavigationLink {
                        PrivacyInfoView()
                    } label: {
                        SettingsRow(title: "Privacy", symbol: "hand.raised.fill", tint: Tokens.Colors.Icon.blue)
                    }
                } header: {
                    Text("Privacy")
                } footer: {
                    Text("Block Trackers stops common ad and analytics scripts from loading on other sites, which also saves memory. A few sites may not work fully with it on.")
                }

                #if DEBUG
                Section("Developer") {
                    Toggle(isOn: $settings.showsMemoryOverlay) {
                        SettingsRow(title: "Memory Overlay", symbol: "memorychip", tint: Tokens.Colors.Icon.gray)
                    }
                }
                #endif

                Section {
                    NavigationLink {
                        AboutView()
                    } label: {
                        SettingsRow(title: "About Verdant", symbol: "leaf.fill", tint: Tokens.Colors.Icon.green)
                    }
                    .accessibilityIdentifier("settings-about")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Tokens.Colors.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                        .accessibilityIdentifier("settings-done")
                }
            }
            .sheet(isPresented: $isEditingHomepage) {
                HomepageEditSheet(current: settings.homepage) { settings.homepage = $0 }
            }
            .sheet(isPresented: $isClearingData) {
                ClearDataSheet(library: library, settings: settings)
            }
        }
        .tint(Tokens.Colors.accent)
        .presentationCornerRadius(Tokens.Radius.sheet)
    }
}

/// A settings label: colored rounded-square icon, title, optional trailing value.
struct SettingsRow: View {
    let title: String
    let symbol: String
    let tint: Color
    var value: String?
    var showsChevron = false

    var body: some View {
        HStack(spacing: Tokens.Spacing.m) {
            SettingsIcon(symbol: symbol, tint: tint)
            Text(title)
                .font(Tokens.Typography.body)
                .foregroundStyle(Tokens.Colors.textPrimary)
            Spacer(minLength: Tokens.Spacing.s)
            if let value {
                Text(value)
                    .font(Tokens.Typography.body)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .lineLimit(1)
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(Tokens.Symbol.chevron)
                    .foregroundStyle(Tokens.Colors.textSecondary.opacity(0.6))
            }
        }
    }
}

struct SettingsIcon: View {
    let symbol: String
    let tint: Color

    var body: some View {
        Image(systemName: symbol)
            .font(Tokens.Symbol.settingsGlyph)
            .foregroundStyle(.white)
            .frame(width: Tokens.Size.settingsIcon, height: Tokens.Size.settingsIcon)
            .background(tint, in: RoundedRectangle(cornerRadius: Tokens.Radius.icon, style: .continuous))
            .accessibilityHidden(true)
    }
}

private struct QuickActionButton: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label {
                Text(title)
            } icon: {
                Image(systemName: symbol).font(Tokens.Symbol.row).accentSymbol()
            }
                .font(Tokens.Typography.callout.weight(.semibold))
                .foregroundStyle(Tokens.Colors.textPrimary)
                .frame(maxWidth: .infinity, minHeight: Tokens.Size.minTapTarget)
                .background(Tokens.Colors.surface, in: Capsule())
                .overlay { Hairline(shape: Capsule()) }
        }
        .buttonStyle(PressableButtonStyle())
    }
}
