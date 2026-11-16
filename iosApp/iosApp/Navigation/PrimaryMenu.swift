import Foundation

// MARK: - The primary menu
//
// The server's `nav.primary_menu` setting orders the roots every Apple shell
// shows: built-in destinations (Home, Movies, Series, audiobooks, For You,
// Calendar), the profile's libraries where the menu pins one, and the
// shortcuts from `nav.shortcuts`. The rest of the app reads the menu through
// `UICustomizationPreferences` and projects it here.
//
// This file was restored after the upstream sync: upstream replaced the
// menu-driven bars with its own fixed tab set and page docks, and lost the
// menu with it.


enum PrimaryMenuBuiltin: String, Codable, CaseIterable, Identifiable, Sendable {
    case home
    case movies
    case series
    case music
    case audiobooks
    case forYou = "for_you"
    case calendar

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .movies: return "Movies"
        case .series: return "Series"
        case .music: return "Music"
        case .audiobooks: return "Audiobooks"
        case .forYou: return "For You"
        case .calendar: return "Calendar"
        }
    }

    var navigationIcon: String {
        switch self {
        case .home: return AppTab.home.icon
        // Bundled artwork, not SF Symbols: `menuIcon(_:)` draws these.
        case .movies: return MenuIconAsset.movies
        case .series: return MenuIconAsset.shows
        case .music: return "rectangle.stack"
        case .audiobooks: return "book.closed"
        case .forYou: return AppTab.recommendations.icon
        case .calendar: return AppTab.calendar.icon
        }
    }
}

func appleDefaultPrimaryMenuItems() -> [PrimaryMenuItem] {
    [
        .builtin(.home),
        .builtin(.movies),
        .builtin(.series),
        .builtin(.forYou),
        .builtin(.calendar),
    ]
}

/// One item in `nav.primary_menu` or `nav.shortcuts`.
///
/// The associated-value representation keeps impossible combinations out of
/// app state while custom coding preserves the contract's flat tagged object.
enum PrimaryMenuItem: Hashable, Identifiable, Sendable {
    case builtin(PrimaryMenuBuiltin)
    case library(libraryId: Int, label: String)
    case section(libraryId: Int, sectionId: String, label: String)
    case collection(collectionId: String, label: String, libraryId: Int?)

    var id: String {
        switch self {
        case .builtin(let destination):
            return "builtin:\(destination.rawValue)"
        case .library(let libraryId, _):
            return "library:\(libraryId)"
        case .section(let libraryId, let sectionId, _):
            return "section:\(libraryId):\(sectionId)"
        case .collection(let collectionId, _, let libraryId):
            let libraryValue = libraryId.map(String.init) ?? ""
            let libraryPresence = libraryId == nil ? "0" : "1"
            return "collection|\(libraryPresence)"
                + "|\(Self.identityComponent(libraryValue))"
                + "|\(Self.identityComponent(collectionId))"
        }
    }

    /// Pre-structured identity used by caches written before collection IDs
    /// became length-prefixed. It is accepted only while migrating an outbox;
    /// all live equality, deduplication, and focus identity uses ``id``.
    fileprivate var legacyUnstructuredId: String {
        switch self {
        case .collection(let collectionId, _, let libraryId):
            return "collection:\(libraryId.map(String.init) ?? "all"):\(collectionId)"
        default:
            return id
        }
    }

    var title: String {
        switch self {
        case .builtin(let destination): return destination.title
        case .library(_, let label), .section(_, _, let label), .collection(_, let label, _):
            return label
        }
    }

    var isHome: Bool { self == .builtin(.home) }

    var navigationIcon: String {
        switch self {
        case .builtin(let destination): return destination.navigationIcon
        case .library, .section, .collection: return "rectangle.stack"
        }
    }

    var isContractValid: Bool {
        switch self {
        case .builtin:
            return true
        case .library(let libraryId, let label):
            return libraryId > 0 && Self.isValidLabel(label)
        case .section(let libraryId, let sectionId, let label):
            return libraryId > 0
                && Self.isValidTargetId(sectionId)
                && Self.isValidLabel(label)
        case .collection(let collectionId, let label, let libraryId):
            return (libraryId.map { $0 > 0 } ?? true)
                && Self.isValidTargetId(collectionId)
                && Self.isValidLabel(label)
        }
    }

    var libraryId: Int? {
        switch self {
        case .library(let id, _), .section(let id, _, _): return id
        case .collection(_, _, let id): return id
        case .builtin: return nil
        }
    }

    private static func isValidLabel(_ value: String) -> Bool {
        value.count <= 256
            && !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private static func isValidTargetId(_ value: String) -> Bool {
        value.count <= 128
            && !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private static func identityComponent(_ value: String) -> String {
        "\(value.utf8.count)#\(value)"
    }
}

extension PrimaryMenuItem: Codable {
    private enum ItemType: String, Codable {
        case builtin
        case library
        case section
        case collection
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case destination
        case libraryId = "library_id"
        case sectionId = "section_id"
        case collectionId = "collection_id"
        case label
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(ItemType.self, forKey: .type) {
        case .builtin:
            self = .builtin(try container.decode(PrimaryMenuBuiltin.self, forKey: .destination))
        case .library:
            self = .library(
                libraryId: try container.decode(Int.self, forKey: .libraryId),
                label: try container.decode(String.self, forKey: .label)
            )
        case .section:
            self = .section(
                libraryId: try container.decode(Int.self, forKey: .libraryId),
                sectionId: try container.decode(String.self, forKey: .sectionId),
                label: try container.decode(String.self, forKey: .label)
            )
        case .collection:
            self = .collection(
                collectionId: try container.decode(String.self, forKey: .collectionId),
                label: try container.decode(String.self, forKey: .label),
                libraryId: try container.decodeIfPresent(Int.self, forKey: .libraryId)
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .builtin(let destination):
            try container.encode(ItemType.builtin, forKey: .type)
            try container.encode(destination, forKey: .destination)
        case .library(let libraryId, let label):
            try container.encode(ItemType.library, forKey: .type)
            try container.encode(libraryId, forKey: .libraryId)
            try container.encode(label, forKey: .label)
        case .section(let libraryId, let sectionId, let label):
            try container.encode(ItemType.section, forKey: .type)
            try container.encode(libraryId, forKey: .libraryId)
            try container.encode(sectionId, forKey: .sectionId)
            try container.encode(label, forKey: .label)
        case .collection(let collectionId, let label, let libraryId):
            try container.encode(ItemType.collection, forKey: .type)
            try container.encode(collectionId, forKey: .collectionId)
            try container.encode(label, forKey: .label)
            try container.encodeIfPresent(libraryId, forKey: .libraryId)
        }
    }
}

struct PrimaryMenuPreference: Codable, Equatable, Sendable {
    var items: [PrimaryMenuItem]

    /// The server validates this too. Rechecking at the client boundary makes
    /// a corrupt offline cache harmless instead of rendering a focus graph
    /// with no Home anchor or duplicate identities.
    var isValid: Bool {
        items.count >= 1
            && items.count <= 64
            && items.allSatisfy(\.isContractValid)
            && items.filter(\.isHome).count == 1
            && Set(items.map(\.id)).count == items.count
    }
}

struct NavigationShortcutsPreference: Codable, Equatable, Sendable {
    var items: [PrimaryMenuItem]

    static let empty = NavigationShortcutsPreference(items: [])
}

func libraryMatchesPrimaryMenuCategory(
    _ library: Library,
    category: PrimaryMenuBuiltin
) -> Bool {
    switch category {
    case .movies:
        return library.isMovieLibrary || library.isMixedLibrary
    case .series:
        return library.isSeriesLibrary || library.isMixedLibrary
    case .audiobooks:
        return library.isAudiobookLibrary
    case .home, .music, .forYou, .calendar:
        return false
    }
}

func primaryMenuParentCategory(
    for library: Library,
    among categories: [PrimaryMenuBuiltin]
) -> PrimaryMenuBuiltin? {
    guard !library.isMixedLibrary else { return nil }
    return categories.first {
        libraryMatchesPrimaryMenuCategory(library, category: $0)
    }
}

private func sharesPrimaryMenuCategory(_ lhs: Library, _ rhs: Library) -> Bool {
    // Mixed libraries participate in both authored Movies and Series roots,
    // but a pinned mixed-library root is its own scope. Treating its two
    // category memberships as sibling relationships would expose every movie
    // and series library from that direct root.
    if lhs.isMixedLibrary {
        return rhs.isMixedLibrary
    }
    let categories: [PrimaryMenuBuiltin] = [.movies, .series, .audiobooks]
    return categories.contains {
        libraryMatchesPrimaryMenuCategory(lhs, category: $0)
            && libraryMatchesPrimaryMenuCategory(rhs, category: $0)
    }
}

func projectedMainTabDestinations(
    primaryMenu: PrimaryMenuPreference?,
    availableLibraries: [Library] = [],
    showAudiobooks: Bool = true
) -> [MainTabDestination] {
    guard let primaryMenu else {
        return AppTab.visibleCases.map(MainTabDestination.app)
    }

    let menuItems = primaryMenu.items.count == 1 && primaryMenu.items[0].isHome
        ? appleDefaultPrimaryMenuItems()
        : primaryMenu.items
    var destinations: [MainTabDestination] = []
    for item in menuItems {
        guard mainTabSupportsDestination(
            item,
            availableLibraries: availableLibraries,
            showAudiobooks: showAudiobooks
        ) else {
            continue
        }
        let destination: MainTabDestination?
        switch item {
        case .builtin(.home): destination = .app(.home)
        case .builtin(.movies): destination = .libraryCategory(.movies)
        case .builtin(.series): destination = .libraryCategory(.series)
        case .builtin(.audiobooks): destination = .libraryCategory(.audiobooks)
        case .builtin(.music): destination = nil
        case .builtin(.forYou): destination = .app(.recommendations)
        case .builtin(.calendar): destination = .app(.calendar)
        case .library(let libraryId, let label):
            let library = availableLibraries.first(where: { $0.id == libraryId })
            // A library the profile can see takes its media type's artwork; one
            // it cannot yet keeps the generic stack.
            let icon = library.map(menuIconNames(for:))
                ?? (icon: "rectangle.stack", selectedIcon: "rectangle.stack.fill")
            destination = .library(
                id: libraryId,
                label: library?.name ?? label,
                icon: icon.icon,
                selectedIcon: icon.selectedIcon
            )
        case .section, .collection:
            destination = nil
        }
        if let destination,
           !destinations.contains(where: { $0.id == destination.id }) {
            destinations.append(destination)
        }
    }
    if !destinations.contains(where: { $0.id == .app(.home) }) {
        destinations.insert(.app(.home), at: 0)
    }
    if destinations.count == 1, destinations[0].id == .app(.home) {
        var defaults: [MainTabDestination] = [.app(.home)]
        if availableLibraries.contains(where: {
            libraryMatchesPrimaryMenuCategory($0, category: .movies)
        }) {
            defaults.append(.libraryCategory(.movies))
        }
        if availableLibraries.contains(where: {
            libraryMatchesPrimaryMenuCategory($0, category: .series)
        }) {
            defaults.append(.libraryCategory(.series))
        }
        defaults.append(contentsOf: [
            .app(.recommendations),
            .app(.calendar),
        ])
        return defaults
    }
    return destinations
}

func mainTabSupportsDestination(
    _ item: PrimaryMenuItem,
    availableLibraries: [Library],
    showAudiobooks: Bool = true
) -> Bool {
    switch item {
    case .builtin(.movies):
        return availableLibraries.contains {
            libraryMatchesPrimaryMenuCategory($0, category: .movies)
        }
    case .builtin(.series):
        return availableLibraries.contains {
            libraryMatchesPrimaryMenuCategory($0, category: .series)
        }
    case .builtin(.audiobooks):
        return showAudiobooks && availableLibraries.contains {
            libraryMatchesPrimaryMenuCategory($0, category: .audiobooks)
        }
    case .builtin(.music):
        return false
    case .builtin(.home), .builtin(.forYou), .builtin(.calendar):
        return true
    case .library(let libraryId, _):
        return availableLibraries.contains {
            $0.id == libraryId && (showAudiobooks || !$0.isAudiobookLibrary)
        }
    case .section, .collection:
        return false
    }
}
