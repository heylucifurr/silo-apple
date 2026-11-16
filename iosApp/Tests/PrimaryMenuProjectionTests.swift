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
}
