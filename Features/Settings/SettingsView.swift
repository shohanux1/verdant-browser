import SwiftUI

/// Settings sheet. Comet-style grouped cards with monochrome outline icons, a circular
/// close button, action tiles for the two most-used actions, and BeReal-style choice pages.
struct SettingsView: View {
    @ObservedObject var settings: SettingsViewModel
    @ObservedObject var library: LibraryStore

    @Environment(\.dismiss) private var dismiss
    @State private var isEditingHomepage = false
    @State private var isClearingData = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Spacing.xxl) {
                    quickActions
                    general
                    appearance
                    browsing
                    display
                    privacy
                    about
                    #if DEBUG
                    developer
                    #endif
                }
                .padding(.horizontal, Tokens.Layout.screenPadding)
                .padding(.top, Tokens.Spacing.s)
                .padding(.bottom, Tokens.Spacing.xxxl)
            }
            .background(Tokens.Colors.background.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    CloseButton { dismiss() }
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
        .presentationDragIndicator(.visible)
    }

    // MARK: Sections

    private var quickActions: some View {
        HStack(spacing: Tokens.Spacing.m) {
            Button { isEditingHomepage = true } label: {
                ActionTile { ActionTileLabel(title: "Homepage", symbol: "house") }
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("settings-quick-homepage")

            Button { isClearingData = true } label: {
                ActionTile { ActionTileLabel(title: "Clear Data", symbol: "trash") }
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("settings-quick-clear-data")
        }
    }

    private var general: some View {
        GroupedCard(label: "General") {
            Button { isEditingHomepage = true } label: {
                ListRow(title: "Homepage", symbol: "house", accessory: .valueChevron(settings.homepageDisplay))
            }
            .buttonStyle(.plain)
            RowDivider()
            NavigationLink {
                ChoiceList(
                    title: "Search Engine",
                    message: "Used when what you type isn't a web address.",
                    options: SearchEngine.allCases.map { .init(value: $0, title: $0.displayName, symbol: "magnifyingglass") },
                    selection: $settings.searchEngine
                )
            } label: {
                ListRow(title: "Search Engine", symbol: "magnifyingglass", accessory: .valueChevron(settings.searchEngine.displayName))
            }
            .buttonStyle(.plain)
            RowDivider()
            NavigationLink {
                ChoiceList(
                    title: "On Launch",
                    options: [
                        .init(value: LaunchBehavior.reopenLastPage, title: LaunchBehavior.reopenLastPage.title,
                              subtitle: "Continue where you left off", symbol: "clock.arrow.circlepath"),
                        .init(value: LaunchBehavior.startOnHomepage, title: LaunchBehavior.startOnHomepage.title,
                              subtitle: "Open your homepage or the start page", symbol: "house"),
                    ],
                    selection: $settings.launchBehavior
                )
            } label: {
                ListRow(title: "On Launch", symbol: "clock.arrow.circlepath", accessory: .valueChevron(settings.launchBehavior.shortTitle))
            }
            .buttonStyle(.plain)
        }
    }

    private var appearance: some View {
        GroupedCard(label: "Appearance") {
            NavigationLink {
                ThemePicker(selection: $settings.theme)
            } label: {
                ListRow(title: "Theme", symbol: "circle.lefthalf.filled", accessory: .valueChevron(settings.theme.title))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings-theme")
        }
    }

    private var browsing: some View {
        GroupedCard(label: "Browsing",
                    footer: "JavaScript changes apply on the next page load. Autoplay applies the next time Verdant opens.") {
            ToggleRow(title: "JavaScript", symbol: "curlybraces", isOn: $settings.javaScriptEnabled)
            RowDivider()
            ToggleRow(title: "Autoplay Media", symbol: "play.rectangle", isOn: $settings.autoplayEnabled)
            RowDivider()
            ToggleRow(title: "Desktop Sites", symbol: "desktopcomputer", isOn: $settings.desktopMode)
        }
    }

    private var display: some View {
        GroupedCard(label: "Display",
                    footer: "Always Immersive keeps the toolbar collapsed and hides the status bar. Videos can always rotate in fullscreen.") {
            NavigationLink {
                ChoiceList(
                    title: "Orientation",
                    options: [
                        .init(value: OrientationPreference.auto, title: "Auto", subtitle: "Follow the device", symbol: "rotate.right"),
                        .init(value: OrientationPreference.portrait, title: "Portrait", subtitle: "Always upright", symbol: "rectangle.portrait"),
                        .init(value: OrientationPreference.landscape, title: "Landscape", subtitle: "Always sideways", symbol: "rectangle"),
                    ],
                    selection: $settings.orientation
                )
            } label: {
                ListRow(title: "Orientation", symbol: "rotate.right", accessory: .valueChevron(settings.orientation.title))
            }
            .buttonStyle(.plain)
            RowDivider()
            ToggleRow(title: "Hide Toolbar on Scroll", symbol: "arrow.up.and.down", isOn: $settings.hideToolbarOnScroll)
            RowDivider()
            ToggleRow(title: "Always Immersive", symbol: "arrow.up.left.and.arrow.down.right", isOn: $settings.alwaysImmersive)
        }
    }

    private var privacy: some View {
        GroupedCard(label: "Privacy",
                    footer: "Block Trackers stops common ad and analytics scripts from loading on other sites, which also saves memory. A few sites may not work fully with it on.") {
            ToggleRow(title: "Block Trackers", symbol: "shield.lefthalf.filled", isOn: $settings.blockTrackers)
            RowDivider()
            Button { isClearingData = true } label: {
                ListRow(title: "Clear Website Data", symbol: "trash", accessory: .chevron)
            }
            .buttonStyle(.plain)
            RowDivider()
            NavigationLink {
                PrivacyInfoView()
            } label: {
                ListRow(title: "Privacy", symbol: "hand.raised", accessory: .chevron)
            }
            .buttonStyle(.plain)
        }
    }

    private var about: some View {
        GroupedCard {
            NavigationLink {
                AboutView()
            } label: {
                ListRow(title: "About Verdant", symbol: "leaf", accessory: .chevron)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings-about")
        }
    }

    #if DEBUG
    private var developer: some View {
        GroupedCard(label: "Developer") {
            ToggleRow(title: "Memory Overlay", symbol: "memorychip", isOn: $settings.showsMemoryOverlay)
        }
    }
    #endif
}

private extension LaunchBehavior {
    var shortTitle: String {
        switch self {
        case .reopenLastPage: "Last Page"
        case .startOnHomepage: "Homepage"
        }
    }
}
