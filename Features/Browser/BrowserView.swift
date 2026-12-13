import SwiftUI

/// The root screen: the web view fills the screen, with floating chrome and overlays on top.
struct BrowserView: View {
    @ObservedObject var store: WebViewStore
    @ObservedObject var settings: SettingsViewModel
    @ObservedObject var library: LibraryStore
    @ObservedObject var network: NetworkMonitor

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isEditingAddress = false
    @State private var isShowingSettings = false
    @State private var isShowingMenu = false
    @State private var opensSettingsAfterMenu = false
    @State private var didRestoreSession = false
    @State private var promptText = ""

    private var isImmersive: Bool { settings.alwaysImmersive || store.isChromeCollapsed }

    var body: some View {
        ZStack(alignment: .bottom) {
            Tokens.Colors.background.ignoresSafeArea()

            if let webView = store.webView {
                WebView(webView: webView)
                    .ignoresSafeArea(edges: .bottom)
            }

            if let error = store.error, !store.showsStartPage {
                ErrorView(error: network.isConnected ? error : .offline, isRetrying: store.isLoading, onRetry: store.retry)
                    .transition(.opacity)
            }

            if store.showsStartPage {
                HomeView(library: library, onOpen: store.load, onSearchTap: beginEditing)
                    .transition(.opacity)
            }

            if !isEditingAddress && !store.isMediaFullscreen {
                FloatingToolbar(
                    store: store,
                    onAddressTap: beginEditing,
                    onHome: store.goHome,
                    onOpenMenu: { isShowingMenu = true }
                )
                .padding(.horizontal, Tokens.Layout.chromeHorizontalInset)
                .padding(.bottom, Tokens.Spacing.xs)
                .transition(.opacity)
            }

            if isEditingAddress {
                AddressBar(
                    initialText: store.showsStartPage ? "" : (store.currentURL?.absoluteString ?? ""),
                    searchEngine: settings.searchEngine,
                    suggestions: { library.suggestions(matching: $0, homepage: settings.homepageURL) },
                    onSubmit: { text in
                        endEditing()
                        store.submit(text)
                    },
                    onSelect: { url in
                        endEditing()
                        store.load(url)
                    },
                    onCancel: endEditing
                )
                .transition(Tokens.Motion.slide(from: .top, reduceMotion: reduceMotion))
                .zIndex(1)
            }
        }
        .ignoresSafeArea(.keyboard)
        .overlay(alignment: .top) { topEdgeRevealZone }
        #if DEBUG
        .overlay(alignment: .topTrailing) {
            if settings.showsMemoryOverlay { MemoryOverlay() }
        }
        .overlay(alignment: .topLeading) {
            if TestHooks.showsMemoryProbe { MemoryProbe() }
        }
        #endif
        .animation(Tokens.Motion.spring(reduceMotion), value: isEditingAddress)
        .animation(Tokens.Motion.fade, value: store.showsStartPage)
        .animation(Tokens.Motion.fade, value: store.error)
        .statusBarHidden(settings.alwaysImmersive)
        .persistentSystemOverlays(isImmersive ? .hidden : .automatic)
        .sheet(isPresented: $isShowingMenu, onDismiss: {
            if opensSettingsAfterMenu {
                opensSettingsAfterMenu = false
                isShowingSettings = true
            }
        }) {
            BrowserMenuSheet(
                url: store.isShowingWebPage ? store.currentURL : nil,
                title: store.isShowingWebPage ? store.pageTitle : nil,
                isFavorite: store.currentURL.map(library.isFavorite) ?? false,
                desktopMode: settings.desktopMode,
                onToggleFavorite: toggleFavorite,
                onToggleDesktopMode: { settings.desktopMode.toggle() },
                onHome: store.goHome,
                onSettings: {
                    opensSettingsAfterMenu = true
                    isShowingMenu = false
                }
            )
        }
        .sheet(isPresented: $isShowingSettings) {
            SettingsView(settings: settings, library: library)
        }
        .sheet(item: authBinding) { request in
            AuthSheet(
                request: request,
                onSignIn: { user, password in
                    store.resolveAuth(URLCredential(user: user, password: password, persistence: .forSession))
                },
                onCancel: { store.resolveAuth(nil) }
            )
        }
        .fullScreenCover(item: $store.mediaItem) { item in
            NativePlayerView(url: item.url, onActiveChange: store.setNativePlayerActive)
        }
        .alert(dialogTitle, isPresented: dialogBinding, presenting: store.jsDialog) { dialog in
            dialogActions(for: dialog)
        } message: { dialog in
            Text(dialog.message)
        }
        .onChange(of: store.jsDialog?.id) { _ in
            if case .prompt(let defaultText) = store.jsDialog?.kind {
                promptText = defaultText
            }
        }
        .onAppear(perform: start)
        .onChange(of: network.isConnected) { connected in
            if connected { store.retryAfterFailureIfNeeded() }
        }
        .onChange(of: scenePhase) { phase in
            switch phase {
            case .active:
                store.handleBecameActive(isOnline: network.isConnected)
            case .background:
                Task { await library.flush() }
            default:
                break
            }
        }
        .onChange(of: settings.blockTrackers) { _ in store.applyContentBlocking(reload: true) }
        .onChange(of: settings.theme) { theme in
            AppearanceManager.apply(theme)
            store.syncWebContentAppearance()
        }
        .onChange(of: settings.orientation) { OrientationManager.shared.setPreference($0) }
        .onChange(of: settings.desktopMode) { _ in store.reload() }
        .onChange(of: settings.alwaysImmersive) { store.setChromeCollapsed($0) }
    }

    /// In immersive mode, tapping the very top edge brings the chrome back.
    @ViewBuilder
    private var topEdgeRevealZone: some View {
        if store.isChromeCollapsed && !isEditingAddress {
            Color.clear
                .frame(height: 0)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .ignoresSafeArea(edges: .top)
                .onTapGesture { store.expandChrome() }
                .accessibilityHidden(true)
        }
    }

    // MARK: - Actions

    private func start() {
        AppearanceManager.apply(settings.theme)
        store.syncWebContentAppearance()
        OrientationManager.shared.setPreference(settings.orientation)
        guard !didRestoreSession else { return }
        didRestoreSession = true
        store.restoreSession()
    }

    private func beginEditing() {
        Haptics.tap()
        isEditingAddress = true
    }

    private func endEditing() {
        isEditingAddress = false
    }

    private func toggleFavorite() {
        guard let url = store.currentURL else { return }
        library.toggleFavorite(url: url, title: store.pageTitle)
        Haptics.success()
    }

    // MARK: - Sheets and dialogs

    /// Swiping the sheet away counts as Cancel, so WebKit always gets an answer.
    private var authBinding: Binding<AuthRequest?> {
        Binding(
            get: { store.authRequest },
            set: { if $0 == nil { store.resolveAuth(nil) } }
        )
    }

    /// Alerts are only dismissed through their buttons, and every button resolves the dialog.
    private var dialogBinding: Binding<Bool> {
        Binding(get: { store.jsDialog != nil }, set: { _ in })
    }

    private var dialogTitle: String {
        guard let host = store.jsDialog?.host, !host.isEmpty else { return "This page says" }
        return host
    }

    @ViewBuilder
    private func dialogActions(for dialog: JSDialog) -> some View {
        switch dialog.kind {
        case .alert:
            Button("OK") { store.resolveDialog(.confirmed(text: nil)) }
        case .confirm:
            Button("Cancel", role: .cancel) { store.resolveDialog(.dismissed) }
            Button("OK") { store.resolveDialog(.confirmed(text: nil)) }
        case .prompt:
            TextField("", text: $promptText)
            Button("Cancel", role: .cancel) { store.resolveDialog(.dismissed) }
            Button("OK") { store.resolveDialog(.confirmed(text: promptText)) }
        }
    }
}
