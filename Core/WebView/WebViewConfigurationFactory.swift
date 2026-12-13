import WebKit

/// Builds the single WKWebViewConfiguration Verdant uses.
///
/// Every web view shares `WKWebsiteDataStore.default()`, so cookies, localStorage,
/// sessionStorage and IndexedDB persist across launches. No custom WKProcessPool is set:
/// that API has been deprecated since iOS 15 and all web views share one pool anyway.
@MainActor
enum WebViewConfigurationFactory {
    struct Options {
        var javaScriptEnabled: Bool
        var autoplayEnabled: Bool
        var desktopMode: Bool
    }

    static let mediaMessageName = "verdantMedia"

    /// Reports native `<video>` fullscreen (which doesn't change `WKWebView.fullscreenState`)
    /// so orientation can be unlocked. Capture-phase listeners also catch these non-bubbling
    /// events from any video, including inside iframes. Runs in an isolated content world.
    static let mediaScript = """
    (function () {
      function post(active) {
        try { window.webkit.messageHandlers.\(mediaMessageName).postMessage({ fullscreen: active }); } catch (e) {}
      }
      document.addEventListener('webkitbeginfullscreen', function () { post(true); }, true);
      document.addEventListener('webkitendfullscreen', function () { post(false); }, true);
    })();
    """

    static func make(options: Options, messageHandler: WKScriptMessageHandler) -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.allowsAirPlayForMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = options.autoplayEnabled ? [] : .all
        configuration.preferences.isElementFullscreenEnabled = true
        configuration.defaultWebpagePreferences.allowsContentJavaScript = options.javaScriptEnabled
        configuration.defaultWebpagePreferences.preferredContentMode = options.desktopMode ? .desktop : .mobile

        let contentController = WKUserContentController()
        contentController.addUserScript(
            WKUserScript(source: mediaScript, injectionTime: .atDocumentStart, forMainFrameOnly: false, in: .defaultClient)
        )
        contentController.add(messageHandler, contentWorld: .defaultClient, name: mediaMessageName)
        configuration.userContentController = contentController
        return configuration
    }
}

/// WKUserContentController retains its handlers strongly; this proxy breaks that cycle.
@MainActor
final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var delegate: WKScriptMessageHandler?

    deinit {
        Lifecycle.deinitialized("WeakScriptMessageHandler")
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let delegate else {
            // The owner is gone; unregister so the controller stops routing to a dead end.
            userContentController.removeScriptMessageHandler(forName: message.name, contentWorld: message.world)
            return
        }
        delegate.userContentController(userContentController, didReceive: message)
    }
}
