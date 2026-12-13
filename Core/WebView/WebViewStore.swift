import Combine
import UIKit
import WebKit

struct MediaItem: Identifiable, Equatable {
    let id = UUID()
    let url: URL
}

/// An HTTP auth challenge waiting for the user. Resolved exactly once.
struct AuthRequest: Identifiable {
    let id = UUID()
    let host: String
    let realm: String?
    let isRetry: Bool
    let proposedUser: String?
    fileprivate let completion: (URLCredential?) -> Void
}

/// A JavaScript alert/confirm/prompt waiting for the user. Resolved exactly once.
struct JSDialog: Identifiable {
    enum Kind {
        case alert
        case confirm
        case prompt(defaultText: String)
    }

    enum Result {
        case dismissed
        case confirmed(text: String?)
    }

    let id = UUID()
    let kind: Kind
    let host: String
    let message: String
    fileprivate let completion: (Result) -> Void
}

/// Load progress, split from `WebViewStore` so its frequent updates only redraw the
/// progress line instead of the whole browser.
@MainActor
final class LoadProgress: ObservableObject {
    /// At most this many progress updates reach SwiftUI per second.
    static let updatesPerSecond = 10

    @Published fileprivate(set) var value: Double = 0
    @Published fileprivate(set) var isLoading = false

    var isVisible: Bool { isLoading && value < 1 }
}

/// Owns the browser's single WKWebView and exposes its state to SwiftUI.
///
/// The web view is created on the first navigation, so no WebKit processes run while
/// only the start page has been shown.
@MainActor
final class WebViewStore: NSObject, ObservableObject {
    @Published private(set) var webView: WKWebView?
    let loadProgress = LoadProgress()

    @Published private(set) var isLoading = false
    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false
    @Published private(set) var currentURL: URL?
    @Published private(set) var pageTitle: String?
    @Published private(set) var error: BrowserError?
    @Published private(set) var showsStartPage = true
    @Published private(set) var isChromeCollapsed = false
    @Published private(set) var isMediaFullscreen = false
    @Published private(set) var authRequest: AuthRequest?
    @Published private(set) var jsDialog: JSDialog?
    @Published var mediaItem: MediaItem?

    /// Back also works from the start page, returning to the page underneath.
    var canNavigateBack: Bool { showsStartPage ? currentURL != nil : canGoBack }
    var isShowingWebPage: Bool { !showsStartPage && currentURL != nil }

    private let settings: SettingsViewModel
    private let library: LibraryStore
    private let navigationHandler = NavigationHandler()
    private let uiHandler = UIHandler()
    private let scrollObserver = ScrollObserver()
    private let messageProxy = WeakScriptMessageHandler()
    private let refreshControl = UIRefreshControl()
    private var webViewObservers = Set<AnyCancellable>()
    private var appObservers = Set<AnyCancellable>()

    private var failedURL: URL?
    private var needsReloadAfterTermination = false
    private var elementFullscreen = false
    private var videoFullscreen = false
    private var nativePlayerActive = false
    private var lastScrollOffset: CGFloat = 0
    private var scrollAccumulator: CGFloat = 0

    init(settings: SettingsViewModel, library: LibraryStore) {
        self.settings = settings
        self.library = library
        super.init()

        messageProxy.delegate = self
        navigationHandler.store = self
        uiHandler.store = self
        scrollObserver.store = self
        refreshControl.tintColor = Tokens.UIColors.accent
        refreshControl.addTarget(self, action: #selector(handlePullToRefresh), for: .valueChanged)

        NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)
            .sink { [weak self] _ in self?.handleMemoryWarning() }
            .store(in: &appObservers)

        if settings.alwaysImmersive { isChromeCollapsed = true }
    }

    deinit {
        Lifecycle.deinitialized("WebViewStore")
    }

    // MARK: - Settings passthrough

    var javaScriptEnabled: Bool { settings.javaScriptEnabled }
    var desktopMode: Bool { settings.desktopMode }

    // MARK: - Commands

    /// Opens a launch page: the last page or the homepage, depending on settings.
    func restoreSession() {
        if settings.launchBehavior == .reopenLastPage, let url = settings.lastVisitedURL {
            load(url)
        } else {
            goHome()
        }
    }

    func submit(_ text: String) {
        guard let resolution = URLResolver.resolve(text, searchEngine: settings.searchEngine) else { return }
        load(resolution.url)
    }

    func load(_ url: URL) {
        setChromeCollapsed(settings.alwaysImmersive)
        if URLResolver.isDirectMedia(url) {
            presentMedia(url)
            return
        }
        if URLResolver.shouldOpenExternally(url) {
            openExternally(url)
            return
        }
        showsStartPage = false
        error = nil
        failedURL = nil
        needsReloadAfterTermination = false
        makeWebViewIfNeeded().load(URLRequest(url: url))
    }

    func goBack() {
        if showsStartPage, currentURL != nil {
            showsStartPage = false
            reloadAfterTerminationIfPossible()
        } else {
            webView?.goBack()
        }
    }

    func goForward() {
        webView?.goForward()
    }

    func reloadOrStop() {
        if isLoading {
            webView?.stopLoading()
        } else {
            reload()
        }
    }

    func reload() {
        if error != nil {
            retry()
        } else if webView?.url != nil {
            webView?.reload()
        }
    }

    func retry() {
        guard let target = failedURL ?? webView?.url else { return }
        makeWebViewIfNeeded().load(URLRequest(url: target))
    }

    func goHome() {
        if let homepage = settings.homepageURL {
            load(homepage)
        } else {
            showStartPage()
        }
    }

    func showStartPage() {
        showsStartPage = true
        error = nil
        failedURL = nil
        setChromeCollapsed(false)
    }

    func expandChrome() {
        setChromeCollapsed(false)
    }

    func setChromeCollapsed(_ collapsed: Bool) {
        guard collapsed != isChromeCollapsed else { return }
        isChromeCollapsed = collapsed
        scrollAccumulator = 0
    }

    /// Called when the scene becomes active.
    func handleBecameActive(isOnline: Bool) {
        syncWebContentAppearance()
        reloadAfterTerminationIfPossible()
        if isOnline { retryAfterFailureIfNeeded() }
    }

    /// Called when connectivity returns or the app comes back to the foreground.
    func retryAfterFailureIfNeeded() {
        guard error != nil, !showsStartPage, !isLoading else { return }
        retry()
    }

    /// Web content follows the system appearance; the app theme only styles Verdant's chrome.
    func syncWebContentAppearance() {
        webView?.overrideUserInterfaceStyle = AppearanceManager.systemStyle
    }

    func setNativePlayerActive(_ active: Bool) {
        nativePlayerActive = active
        updateMediaFullscreen()
    }

    /// Adds or removes the tracker rule list to match the setting, then reloads if asked.
    func applyContentBlocking(reload shouldReload: Bool = false) {
        guard let webView else { return }
        let controller = webView.configuration.userContentController
        controller.removeAllContentRuleLists()
        guard settings.blockTrackers else {
            if shouldReload { reload() }
            return
        }
        Task { [weak self] in
            guard let list = await ContentBlocker.ruleList(), let self, self.settings.blockTrackers,
                  let webView = self.webView else { return }
            webView.configuration.userContentController.removeAllContentRuleLists()
            webView.configuration.userContentController.add(list)
            if shouldReload { self.reload() }
        }
    }

    /// Releases the web view and everything attached to it: observers, delegates, the script
    /// message handler and content rules. Pending dialogs and auth prompts are answered so
    /// WebKit's completion handlers always run.
    func teardown() {
        resolveDialog(.dismissed)
        resolveAuth(nil)
        webViewObservers.removeAll()
        appObservers.removeAll()
        guard let webView else { return }
        webView.stopLoading()
        let controller = webView.configuration.userContentController
        controller.removeScriptMessageHandler(forName: WebViewConfigurationFactory.mediaMessageName, contentWorld: .defaultClient)
        controller.removeAllUserScripts()
        controller.removeAllContentRuleLists()
        webView.navigationDelegate = nil
        webView.uiDelegate = nil
        webView.scrollView.delegate = nil
        webView.scrollView.refreshControl = nil
        webView.removeFromSuperview()
        self.webView = nil
    }

    // MARK: - Dialogs and auth (async/await bridged for WKUIDelegate / WKNavigationDelegate)

    func presentDialog(_ kind: JSDialog.Kind, message: String, host: String) async -> JSDialog.Result {
        await withCheckedContinuation { continuation in
            guard jsDialog == nil else {
                // Only one dialog at a time; a page spamming dialogs gets the extras dismissed.
                continuation.resume(returning: .dismissed)
                return
            }
            jsDialog = JSDialog(kind: kind, host: host, message: message) { result in
                continuation.resume(returning: result)
            }
        }
    }

    func resolveDialog(_ result: JSDialog.Result) {
        guard let dialog = jsDialog else { return }
        jsDialog = nil
        dialog.completion(result)
    }

    func requestCredential(host: String, realm: String?, isRetry: Bool, proposedUser: String?) async -> URLCredential? {
        resolveAuth(nil)
        return await withCheckedContinuation { continuation in
            authRequest = AuthRequest(host: host, realm: realm, isRetry: isRetry, proposedUser: proposedUser) { credential in
                continuation.resume(returning: credential)
            }
        }
    }

    func resolveAuth(_ credential: URLCredential?) {
        guard let request = authRequest else { return }
        authRequest = nil
        request.completion(credential)
    }

    // MARK: - Delegate callbacks

    func navigationDidCommit() {
        error = nil
        failedURL = nil
    }

    func navigationDidFinish() {
        refreshControl.endRefreshing()
        guard let url = webView?.url, URLResolver.isWebPage(url) else { return }
        library.recordVisit(url: url, title: webView?.title)
        settings.lastVisitedURL = url
    }

    func navigationDidFail(_ failure: Error) {
        refreshControl.endRefreshing()
        guard let mapped = BrowserError(failure) else { return }
        let nsError = failure as NSError
        failedURL = nsError.userInfo[NSURLErrorFailingURLErrorKey] as? URL ?? webView?.url
        error = mapped
        setChromeCollapsed(false)
        Log.web.info("Load failed: \(nsError.domain, privacy: .public) \(nsError.code)")
    }

    func presentMedia(_ url: URL) {
        mediaItem = MediaItem(url: url)
    }

    func openExternally(_ url: URL) {
        UIApplication.shared.open(url) { opened in
            if !opened { Log.web.info("No app could open \(url.scheme ?? "?", privacy: .public) link") }
        }
    }

    func handleWindowClose() {
        if webView?.canGoBack == true {
            webView?.goBack()
        } else {
            showStartPage()
        }
    }

    /// Reloading right away would restart a heavy page in the background or behind the start
    /// page; instead the reload waits until the page is actually visible again.
    func webContentProcessDidTerminate() {
        Log.web.error("Web content process terminated")
        needsReloadAfterTermination = true
        reloadAfterTerminationIfPossible()
    }

    // MARK: - Scroll-driven immersive mode

    /// Publishes only when the collapsed state flips, never per offset.
    fileprivate func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let offset = scrollView.contentOffset.y
        defer { lastScrollOffset = offset }

        let top = -scrollView.adjustedContentInset.top
        if offset <= top + 1 {
            scrollAccumulator = 0
            if !settings.alwaysImmersive { setChromeCollapsed(false) }
            return
        }
        guard settings.hideToolbarOnScroll || settings.alwaysImmersive,
              scrollView.isDragging || scrollView.isDecelerating else { return }

        // Ignore rubber-banding past the bottom so the chrome doesn't flicker.
        let maxOffset = scrollView.contentSize.height - scrollView.bounds.height + scrollView.adjustedContentInset.bottom
        guard offset < maxOffset else { return }

        let delta = offset - lastScrollOffset
        if (delta > 0) != (scrollAccumulator > 0) { scrollAccumulator = 0 }
        scrollAccumulator += delta
        if scrollAccumulator > Tokens.Layout.chromeScrollThreshold {
            setChromeCollapsed(true)
        } else if scrollAccumulator < -Tokens.Layout.chromeScrollThreshold {
            setChromeCollapsed(false)
        }
    }

    fileprivate func scrollViewDidScrollToTop() {
        setChromeCollapsed(false)
    }

    // MARK: - Private

    @discardableResult
    private func makeWebViewIfNeeded() -> WKWebView {
        if let webView { return webView }

        let configuration = WebViewConfigurationFactory.make(
            options: .init(
                javaScriptEnabled: settings.javaScriptEnabled,
                autoplayEnabled: settings.autoplayEnabled,
                desktopMode: settings.desktopMode
            ),
            messageHandler: messageProxy
        )
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = navigationHandler
        webView.uiDelegate = uiHandler
        webView.scrollView.delegate = scrollObserver
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = true
        webView.isOpaque = false
        webView.backgroundColor = Tokens.UIColors.background
        webView.scrollView.backgroundColor = Tokens.UIColors.background
        webView.scrollView.contentInset.bottom = Tokens.Layout.webBottomInset
        webView.scrollView.verticalScrollIndicatorInsets.bottom = Tokens.Layout.webBottomInset
        webView.scrollView.refreshControl = refreshControl
        #if DEBUG
        webView.isInspectable = true
        #endif

        self.webView = webView
        observe(webView)
        syncWebContentAppearance()
        applyContentBlocking()
        return webView
    }

    private func reloadAfterTerminationIfPossible() {
        guard needsReloadAfterTermination,
              UIApplication.shared.applicationState == .active,
              !showsStartPage,
              let webView, webView.url != nil else { return }
        needsReloadAfterTermination = false
        webView.reload()
    }

    private func handleMemoryWarning() {
        Log.app.notice("Memory warning: purging caches")
        MemoryBudget.purgeCaches()
        // No snapshots are kept, and the native player only exists while it is on screen.
    }

    @objc private func handlePullToRefresh() {
        Haptics.tap()
        if webView?.url == nil || showsStartPage {
            refreshControl.endRefreshing()
        } else {
            reload()
        }
    }

    private func observe(_ webView: WKWebView) {
        webView.publisher(for: \.estimatedProgress)
            .removeDuplicates()
            .throttle(for: .milliseconds(1000 / LoadProgress.updatesPerSecond), scheduler: DispatchQueue.main, latest: true)
            .sink { [weak self] in self?.loadProgress.value = $0 }
            .store(in: &webViewObservers)
        webView.publisher(for: \.isLoading)
            .removeDuplicates()
            .sink { [weak self] loading in
                self?.isLoading = loading
                self?.loadProgress.isLoading = loading
            }
            .store(in: &webViewObservers)
        webView.publisher(for: \.canGoBack)
            .removeDuplicates()
            .sink { [weak self] in self?.canGoBack = $0 }
            .store(in: &webViewObservers)
        webView.publisher(for: \.canGoForward)
            .removeDuplicates()
            .sink { [weak self] in self?.canGoForward = $0 }
            .store(in: &webViewObservers)
        webView.publisher(for: \.url)
            .removeDuplicates()
            .sink { [weak self] in self?.currentURL = $0 }
            .store(in: &webViewObservers)
        webView.publisher(for: \.title)
            .removeDuplicates()
            .sink { [weak self] title in
                guard let self else { return }
                pageTitle = title
                if let title, !title.isEmpty, let url = self.webView?.url, URLResolver.isWebPage(url) {
                    library.updateTitle(title, for: url)
                }
            }
            .store(in: &webViewObservers)
        webView.publisher(for: \.fullscreenState)
            .removeDuplicates()
            .sink { [weak self] state in
                guard let self else { return }
                elementFullscreen = state == .enteringFullscreen || state == .inFullscreen
                updateMediaFullscreen()
            }
            .store(in: &webViewObservers)
    }

    private func updateMediaFullscreen() {
        let active = elementFullscreen || videoFullscreen || nativePlayerActive
        guard active != isMediaFullscreen else { return }
        isMediaFullscreen = active
        OrientationManager.shared.setMediaFullscreen(active)
    }
}

extension WebViewStore: WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == WebViewConfigurationFactory.mediaMessageName,
              let body = message.body as? [String: Any],
              let active = body["fullscreen"] as? Bool else { return }
        videoFullscreen = active
        updateMediaFullscreen()
    }
}

/// Forwards scroll events to the store. WebKit relays the scroll view's delegate
/// calls to this object while keeping its own zooming delegate internally.
@MainActor
private final class ScrollObserver: NSObject, UIScrollViewDelegate {
    weak var store: WebViewStore?

    deinit {
        Lifecycle.deinitialized("ScrollObserver")
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        store?.scrollViewDidScroll(scrollView)
    }

    func scrollViewDidScrollToTop(_ scrollView: UIScrollView) {
        store?.scrollViewDidScrollToTop()
    }
}
