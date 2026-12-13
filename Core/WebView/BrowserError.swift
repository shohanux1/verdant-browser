import Foundation

/// A load failure translated into something the user can act on.
enum BrowserError: Equatable {
    case offline
    case timedOut
    case hostNotFound
    case cannotConnect
    case secureConnectionFailed
    case insecureConnection
    case tooManyRedirects
    case badURL
    case unsupportedContent
    case generic(code: Int)

    /// WebKit's legacy error domain, used for policy-related failures.
    static let webKitErrorDomain = "WebKitErrorDomain"

    /// Returns nil for failures that aren't worth showing, such as a load the user
    /// replaced with another one, or a load Verdant cancelled itself (media, external apps).
    init?(_ error: Error) {
        let nsError = error as NSError
        switch nsError.domain {
        case NSURLErrorDomain:
            self.init(urlErrorCode: nsError.code)
        case Self.webKitErrorDomain:
            switch nsError.code {
            case 100: self = .unsupportedContent       // Cannot show MIME type
            case 101: self = .badURL                   // Cannot show URL
            case 102, 204: return nil                  // Interrupted by policy change / handled by plug-in
            default: self = .generic(code: nsError.code)
            }
        default:
            self = .generic(code: nsError.code)
        }
    }

    private init?(urlErrorCode code: Int) {
        switch code {
        case NSURLErrorCancelled:
            return nil
        case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost,
             NSURLErrorDataNotAllowed, NSURLErrorInternationalRoamingOff, NSURLErrorCallIsActive:
            self = .offline
        case NSURLErrorTimedOut:
            self = .timedOut
        case NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed:
            self = .hostNotFound
        case NSURLErrorCannotConnectToHost:
            self = .cannotConnect
        case NSURLErrorSecureConnectionFailed, NSURLErrorServerCertificateHasBadDate,
             NSURLErrorServerCertificateUntrusted, NSURLErrorServerCertificateHasUnknownRoot,
             NSURLErrorServerCertificateNotYetValid, NSURLErrorClientCertificateRejected,
             NSURLErrorClientCertificateRequired:
            self = .secureConnectionFailed
        case NSURLErrorAppTransportSecurityRequiresSecureConnection:
            self = .insecureConnection
        case NSURLErrorHTTPTooManyRedirects, NSURLErrorRedirectToNonExistentLocation:
            self = .tooManyRedirects
        case NSURLErrorBadURL, NSURLErrorUnsupportedURL:
            self = .badURL
        default:
            self = .generic(code: code)
        }
    }

    var symbolName: String {
        switch self {
        case .offline: "wifi.slash"
        case .timedOut: "hourglass"
        case .hostNotFound: "globe"
        case .cannotConnect: "bolt.horizontal"
        case .secureConnectionFailed: "lock.slash"
        case .insecureConnection: "lock.open"
        case .tooManyRedirects: "arrow.triangle.2.circlepath"
        case .badURL: "link"
        case .unsupportedContent: "doc"
        case .generic: "exclamationmark.triangle"
        }
    }

    /// One line of copy for the error screen.
    var message: String {
        switch self {
        case .offline: "You're offline. Verdant will reload when you're back online."
        case .timedOut: "The site took too long to respond."
        case .hostNotFound: "Verdant can't find this site. Check the address."
        case .cannotConnect: "The server isn't responding right now."
        case .secureConnectionFailed: "This site's certificate can't be verified, so it wasn't opened."
        case .insecureConnection: "This site doesn't offer a secure connection."
        case .tooManyRedirects: "This page keeps redirecting and can't load."
        case .badURL: "That address isn't valid."
        case .unsupportedContent: "Verdant can't display this type of file."
        case .generic(let code): "This page couldn't load (error \(code))."
        }
    }
}
