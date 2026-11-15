#if os(iOS) || os(tvOS)
import AppIntents
import XCTest
@testable import WeFlix

/// Siri's in-app search reaches Search through a `weflix://search` link, so a
/// term has to survive the URL round trip unchanged.
@MainActor
final class SiriIntentTests: XCTestCase {
    func testTermSurvivesLinkRoundTrip() throws {
        for term in ["The Office", "Tom & Jerry", "50% off?", "Amélie", "a+b=c #1"] {
            let url = try XCTUnwrap(SiriSearchLink.url(term: term))
            XCTAssertEqual(url.scheme, "weflix")
            XCTAssertEqual(SiriSearchLink.term(from: url), term, "\(url)")
        }
    }

    func testTermIsTrimmedAndBlankOpensEmptySearch() throws {
        XCTAssertEqual(SiriSearchLink.term(from: try XCTUnwrap(URL(string: "weflix://search?q=%20Dune%0A"))), "Dune")
        XCTAssertEqual(SiriSearchLink.term(from: try XCTUnwrap(URL(string: "weflix://search"))), "")
        XCTAssertEqual(SiriSearchLink.term(from: try XCTUnwrap(URL(string: "continuum://search?q=Dune"))), "Dune")
    }

    func testOtherLinksAreNotSearchLinks() throws {
        XCTAssertNil(SiriSearchLink.term(from: try XCTUnwrap(URL(string: "weflix://item/abc?q=Dune"))))
        XCTAssertNil(SiriSearchLink.term(from: try XCTUnwrap(URL(string: "https://search?q=Dune"))))
    }

    /// App Store Connect rejects a build whose App Intents metadata contains
    /// "siri" (ITMS-90626). The metadata stores catalog keys, not English, so
    /// the keys must avoid the word too.
    func testIntentMetadataNeverMentionsSiri() throws {
        let url = Bundle.main.bundleURL.appendingPathComponent("Metadata.appintents/extract.actionsdata")
        let metadata = try XCTUnwrap(String(data: Data(contentsOf: url), encoding: .utf8))
        XCTAssertTrue(metadata.contains("SearchInWeFlixIntent"))
        XCTAssertNil(metadata.range(of: "siri", options: .caseInsensitive))
    }

    func testIntentHandsTermToDeepLinkInbox() async throws {
        let coordinator = WeFlixDeepLinkCoordinator.shared
        _ = coordinator.consumePendingURL()
        defer { _ = coordinator.consumePendingURL() }

        let intent = SearchInWeFlixIntent()
        intent.criteria = StringSearchCriteria(term: "Blade Runner")
        _ = try await intent.perform()

        let url = try XCTUnwrap(coordinator.consumePendingURL())
        XCTAssertEqual(SiriSearchLink.term(from: url), "Blade Runner")
    }
}
#endif
