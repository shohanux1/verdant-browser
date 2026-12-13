import WebKit

/// WKUIDelegate for the browser. JS dialogs are bridged to SwiftUI alerts with async/await.
@MainActor
final class UIHandler: NSObject, WKUIDelegate {
    weak var store: WebViewStore?

    deinit {
        Lifecycle.deinitialized("UIHandler")
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        // Verdant is single-view: target=_blank and window.open load here instead.
        if navigationAction.targetFrame == nil || navigationAction.targetFrame?.isMainFrame == false {
            webView.load(navigationAction.request)
        }
        return nil
    }

    func webViewDidClose(_ webView: WKWebView) {
        store?.handleWindowClose()
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping @MainActor () -> Void
    ) {
        guard let store else {
            completionHandler()
            return
        }
        Task {
            _ = await store.presentDialog(.alert, message: message, host: frame.securityOrigin.host)
            completionHandler()
        }
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping @MainActor (Bool) -> Void
    ) {
        guard let store else {
            completionHandler(false)
            return
        }
        Task {
            let result = await store.presentDialog(.confirm, message: message, host: frame.securityOrigin.host)
            if case .confirmed = result {
                completionHandler(true)
            } else {
                completionHandler(false)
            }
        }
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping @MainActor (String?) -> Void
    ) {
        guard let store else {
            completionHandler(nil)
            return
        }
        Task {
            let result = await store.presentDialog(
                .prompt(defaultText: defaultText ?? ""),
                message: prompt,
                host: frame.securityOrigin.host
            )
            if case .confirmed(let text) = result {
                completionHandler(text ?? "")
            } else {
                completionHandler(nil)
            }
        }
    }
}
