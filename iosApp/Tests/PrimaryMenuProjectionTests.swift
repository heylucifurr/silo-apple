import XCTest
@testable import WeFlix

/// The bottom bar and the sidebar both render this projection, so these pin the
/// WeFlix bar's tabs, order, labels and bundled artwork.
final class PrimaryMenuProjectionTests: XCTestCase {
    private let libraries = [
        Library(id: 1, name: "Movies", type: "movies", sortOrder: 0, posterUrl: nil),
        Library(id: 2, name: "TV Shows", type: "series", sortOrder: 1, posterUrl: nil),
        Library(id: 3, name: "Anime", type: "series", sortOrder: 2, posterUrl: nil),
    ]

    /// The menu the WeFlix server carries: Home, the Movies type root, the
    /// TV Shows and Anime libraries, with each library's own label.
    private var menu: PrimaryMenuPreference {
        PrimaryMenuPreference(items: [
            .builtin(.home),
            .builtin(.movies),
            .library(libraryId: 2, label: "TV Shows"),
            .library(libraryId: 3, label: "Anime"),
        ])
    }

    func testTheMenuOrdersTheBarAndKeepsEachLibrarysLabel() {
        let destinations = projectedMainTabDestinations(
            primaryMenu: menu,
            availableLibraries: libraries
        )
        XCTAssertEqual(
            destinations.map(\.title),
            ["Home", "Movies", "TV Shows", "Anime"]
        )
        XCTAssertEqual(
            destinations.map(\.id),
            [.app(.home), .libraryCategory(.movies), .library(2), .library(3)]
        )
    }

    func testMediaRootsAndLibrariesCarryTheBundledArtwork() {
        let destinations = projectedMainTabDestinations(
            primaryMenu: menu,
            availableLibraries: libraries
        )
        XCTAssertEqual(destinations[0].icon, AppTab.home.icon)
        XCTAssertEqual(destinations[1].icon, MenuIconAsset.movies)
        XCTAssertEqual(destinations[2].icon, MenuIconAsset.shows)
        // Anime is a series library matched by name, so it takes its own art.
        XCTAssertEqual(destinations[3].icon, MenuIconAsset.anime)
    }

    func testAMenuItemWhoseLibraryIsGoneIsDropped() {
        let destinations = projectedMainTabDestinations(
            primaryMenu: PrimaryMenuPreference(items: [
                .builtin(.home),
                .builtin(.movies),
                .library(libraryId: 99, label: "Gone"),
            ]),
            availableLibraries: libraries
        )
        XCTAssertEqual(destinations.map(\.title), ["Home", "Movies"])
    }

    func testNoAuthoredMenuFallsBackToTheDefaultOrder() {
        let destinations = projectedMainTabDestinations(
            primaryMenu: nil,
            availableLibraries: libraries
        )
        XCTAssertEqual(
            destinations.map(\.id),
            [.app(.home), .app(.libraries), .app(.recommendations), .app(.calendar)]
        )
    }

    /// A Movies root with no movie library leaves only Home, and a bar of one
    /// root falls back to the app's own roots rather than showing a lone tab.
    func testAMenuThatLeavesOnlyHomeFallsBackToTheAppRoots() {
        let destinations = projectedMainTabDestinations(
            primaryMenu: PrimaryMenuPreference(items: [.builtin(.home), .builtin(.movies)]),
            availableLibraries: [libraries[1]]
        )
        XCTAssertEqual(
            destinations.map(\.id),
            [.app(.home), .libraryCategory(.series),
             .app(.recommendations), .app(.calendar)]
        )
    }

    func testARootThatLostEveryLibraryFallsBackToTheAppRoots() {
        let destinations = projectedMainTabDestinations(
            primaryMenu: PrimaryMenuPreference(items: [.builtin(.home)]),
            availableLibraries: libraries
        )
        XCTAssertEqual(
            destinations.map(\.id),
            [.app(.home), .libraryCategory(.movies), .libraryCategory(.series),
             .app(.recommendations), .app(.calendar)]
        )
    }

    #if os(iOS)
    /// Leaving a library's own sidebar row must land on a tab the bar shows.
    @MainActor
    func testALibraryWithoutItsOwnTabOpensUnderItsMediaType() {
        let bar = projectedMainTabDestinations(primaryMenu: menu, availableLibraries: libraries)
        XCTAssertEqual(MainTabView.barRoot(forLibrary: 3, in: bar, libraries: libraries), .library(3))
        XCTAssertEqual(MainTabView.barRoot(forLibrary: 1, in: bar, libraries: libraries), .libraryCategory(.movies))
        XCTAssertNil(MainTabView.barRoot(forLibrary: 99, in: bar, libraries: libraries))
    }

    /// A sixth tab would fold Requests under More, so Calendar makes way.
    @MainActor
    func testCalendarLeavesAFullPhoneBarSoRequestsKeepsItsTab() {
        let five: [MainTabDestination] = [
            .app(.home), .libraryCategory(.movies), .libraryCategory(.series), .app(.recommendations), .app(.requests),
        ]
        var six = five
        six.insert(.app(.calendar), at: 4)
        XCTAssertEqual(MainTabView.keepingRequestsOnTheBar(six).map(\.id), five.map(\.id))

        let withCalendar: [MainTabDestination] = [
            .app(.home), .libraryCategory(.movies), .libraryCategory(.series), .app(.calendar), .app(.requests),
        ]
        XCTAssertEqual(MainTabView.keepingRequestsOnTheBar(withCalendar).map(\.id), withCalendar.map(\.id))
    }

    /// The bar trades Downloads for Requests, so an offline launch pushes it.
    @MainActor
    func testOfflineLaunchPushesDownloadsWithoutADownloadsTab() {
        let router = AppRouter()
        router.authState = .authenticated
        MainTabView.routeOfflineLaunch(on: router, opensTab: false)
        XCTAssertEqual(router.activeDestinationID, .app(.home))
        XCTAssertEqual(router.visiblePushedRoutes, [.downloads])
    }
    #endif

    /// A Coming Soon card's state arrives as `anticipated_availability`, or as
    /// text in `availability` from an older weflix server. A season-count
    /// object in `availability` must not fail the card.
    func testComingSoonStateDecodesFromEitherServerShape() throws {
        func card(_ fields: String) throws -> SectionItem {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            return try decoder.decode(
                SectionItem.self,
                from: Data(#"{"content_id":"movie-1","type":"movie","title":"T","item_source":null\#(fields)}"#.utf8)
            )
        }
        XCTAssertTrue(try card(#","anticipated_availability":"unreleased""#).isComingSoon)
        XCTAssertTrue(try card(#","availability":"released_unowned""#).isComingSoon)
        XCTAssertFalse(try card(#","availability":{"seasons":3}"#).isComingSoon)
        XCTAssertFalse(try card("").isComingSoon)
        let owned = try card(#","availability":{"seasons":3},"anticipated_availability":"in_library""#)
        XCTAssertFalse(owned.isComingSoon)
        // The season-count object is dropped on the way to the cache; the state stays.
        let cached = try JSONDecoder().decode(SectionItem.self, from: JSONEncoder().encode(owned))
        XCTAssertEqual(cached.anticipatedState, "in_library")
        XCTAssertFalse(cached.isComingSoon)
    }
}
