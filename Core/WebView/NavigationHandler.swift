import WebKit

/// WKNavigationDelegate for the browser. Holds the store weakly; the store owns this object.
@MainActor
final class NavigationHandler: NSObject, WKNavigationDelegate {
    weak var store: WebViewStore?

    deinit {
        Lifecycle.deinitialized("NavigationHandler")
    }

    /// Responses for these types go to the native player instead of WebKit's media document.
    static let mediaMIMETypes: Set<String> = [
        "video/mp4", "video/quicktime", "video/x-m4v",
        "application/vnd.apple.mpegurl", "application/x-mpegurl",
    ]

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        preferences: WKWebpagePreferences,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy, WKWebpagePreferences) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel, preferences)
            return
        }
        // A nil target frame means a new window (target=_blank), which loads in this view.
        let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? true

        if URLResolver.shouldOpenExternally(url) {
            decisionHandler(.cancel, preferences)
            // Don't let background iframes launch other apps without the user acting.
            if isMainFrame || navigationAction.navigationType == .linkActivated {
                store?.openExternally(url)
            }
            return
        }

        if isMainFrame, URLResolver.isDirectMedia(url) {
            decisionHandler(.cancel, preferences)
            store?.presentMedia(url)
            return
        }

        preferences.allowsContentJavaScript = store?.javaScriptEnabled ?? true
        preferences.preferredContentMode = (store?.desktopMode ?? false) ? .desktop : .mobile
        decisionHandler(.allow, preferences)
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse,
        decisionHandler: @escaping @MainActor (WKNavigationResponsePolicy) -> Void
    ) {
        guard navigationResponse.isForMainFrame else {
            decisionHandler(.allow)
            return
        }
        if let mimeType = navigationResponse.response.mimeType?.lowercased(),
           Self.mediaMIMETypes.contains(mimeType),
           let url = navigationResponse.response.url {
            decisionHandler(.cancel)
            store?.presentMedia(url)
            return
        }
        // Downloads are out of scope; let WebKit report the type as unsupported.
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        store?.navigationDidCommit()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        store?.navigationDidFinish()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        store?.navigationDidFail(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        store?.navigationDidFail(error)
    }

    func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {
        // WebKit follows redirects itself and runs each hop through decidePolicyFor
        // navigationAction, so external-app and media redirects are already handled there.
        Log.web.debug("Server redirect")
    }

    func webView(
        _ webView: WKWebView,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping @MainActor (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        let space = challenge.protectionSpace
        switch space.authenticationMethod {
        case NSURLAuthenticationMethodHTTPBasic, NSURLAuthenticationMethodHTTPDigest, NSURLAuthenticationMethodNTLM:
            guard let store else {
                completionHandler(.cancelAuthenticationChallenge, nil)
                return
            }
            Task {
                let credential = await store.requestCredential(
                    host: space.host,
                    realm: space.realm,
                    isRetry: challenge.previousFailureCount > 0,
                    proposedUser: challenge.proposedCredential?.user
                )
                if let credential {
                    completionHandler(.useCredential, credential)
                } else {
                    completionHandler(.cancelAuthenticationChallenge, nil)
                }
            }
        default:
            // Includes server trust: certificate validation is never bypassed.
            completionHandler(.performDefaultHandling, nil)
        }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        store?.webContentProcessDidTerminate()
    }
}
