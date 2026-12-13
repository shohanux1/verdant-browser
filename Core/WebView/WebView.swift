import SwiftUI
import WebKit

/// Hosts the store's long-lived WKWebView in SwiftUI. `makeUIView` hands back the existing
/// instance and `updateUIView` does nothing, so SwiftUI never recreates or reloads it.
struct WebView: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView {
        webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}
}
