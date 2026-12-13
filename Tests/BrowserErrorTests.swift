@testable import Verdant
import XCTest

final class BrowserErrorTests: XCTestCase {
    private func map(_ code: Int, domain: String = NSURLErrorDomain) -> BrowserError? {
        BrowserError(NSError(domain: domain, code: code))
    }

    func testCancelledAndPolicyInterruptionsAreIgnored() {
        XCTAssertNil(map(NSURLErrorCancelled))
        XCTAssertNil(map(102, domain: BrowserError.webKitErrorDomain))
        XCTAssertNil(map(204, domain: BrowserError.webKitErrorDomain))
    }

    func testURLErrorsMapToFriendlyCases() {
        XCTAssertEqual(map(NSURLErrorNotConnectedToInternet), .offline)
        XCTAssertEqual(map(NSURLErrorNetworkConnectionLost), .offline)
        XCTAssertEqual(map(NSURLErrorTimedOut), .timedOut)
        XCTAssertEqual(map(NSURLErrorCannotFindHost), .hostNotFound)
        XCTAssertEqual(map(NSURLErrorDNSLookupFailed), .hostNotFound)
        XCTAssertEqual(map(NSURLErrorCannotConnectToHost), .cannotConnect)
        XCTAssertEqual(map(NSURLErrorServerCertificateUntrusted), .secureConnectionFailed)
        XCTAssertEqual(map(NSURLErrorSecureConnectionFailed), .secureConnectionFailed)
        XCTAssertEqual(map(NSURLErrorAppTransportSecurityRequiresSecureConnection), .insecureConnection)
        XCTAssertEqual(map(NSURLErrorHTTPTooManyRedirects), .tooManyRedirects)
        XCTAssertEqual(map(NSURLErrorBadURL), .badURL)
        XCTAssertEqual(map(NSURLErrorZeroByteResource), .generic(code: NSURLErrorZeroByteResource))
    }

    func testWebKitAndOtherDomains() {
        XCTAssertEqual(map(100, domain: BrowserError.webKitErrorDomain), .unsupportedContent)
        XCTAssertEqual(map(7, domain: "SomeDomain"), .generic(code: 7))
    }

    func testEveryCaseHasCopyAndSymbol() {
        let cases: [BrowserError] = [.offline, .timedOut, .hostNotFound, .cannotConnect, .secureConnectionFailed,
                                     .insecureConnection, .tooManyRedirects, .badURL, .unsupportedContent, .generic(code: 1)]
        for error in cases {
            XCTAssertFalse(error.message.isEmpty)
            XCTAssertNotNil(UIImage(systemName: error.symbolName), error.symbolName)
        }
    }
}
