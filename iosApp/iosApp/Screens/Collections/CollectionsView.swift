import SwiftUI

func libraryCollectionAccessibilityLabel(
    _ collection: LibraryCollection,
    showItemCount: Bool = true,
    byline: String? = nil,
    locale: Locale
) -> String {
    let type = byline ?? (collection.kind == .userCollections
        ? AppLanguage.string(.collectionsUserCollection, locale: locale)
        : collection.collectionType?.capitalized ?? AppLanguage.string(.collectionsCollection, locale: locale))
    let count = if let itemCount = collection.itemCount {
        AppLanguage.string(.collectionsItemCount(count: itemCount, LocaleFormat.groupedCount(itemCount, locale: locale)), locale: locale)
    } else {
        AppLanguage.string(.collectionsTypeSmart, locale: locale)
    }
    return (showItemCount ? [collection.name, type, count] : [collection.name, type]).joined(separator: ", ")
}

/// List of user-created collections, grouped into named buckets +
/// "Ungrouped". Mirrors the web app's `Collections` page.
struct CollectionsView: View {
    @State private var viewModel = CollectionsViewModel()
    @Environment(AppRouter.self) private var router
    @Environment(\.locale) private var locale

    var body: some View {
        Group {
            if !viewModel.collections.isEmpty || !viewModel.groups.isEmpty {
                sectionedList
            } else if let error = viewModel.error {
                ErrorView(state: error, onRetry: { Task { await viewModel.loadCollections() } })
            } else if viewModel.isLoading {
                Color.clear
            } else {
                EmptyStateView(
                    icon: "square.stack",
                    title: AppLanguage.string(.collectionsNone, locale: locale),
                    subtitle: AppLanguage.string(.collectionsNoneBody, locale: locale)
                )
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if case .unknown(let message) = viewModel.groupSupport {
                groupSupportNotice(message)
            }
        }
        .weFlixPageBackground()
        .navigationTitle(Text(.collectionsTitle))
        .weFlixNavigationTitleDisplayMode(.large)
        .toolbar {
            #if os(macOS)
            if viewModel.showsGroupControl {
                ToolbarItem {
                    Button {
                        viewModel.pendingGroupAction = .create
                    } label: {
                        Image(systemName: "folder.badge.plus")
                            .foregroundColor(.weFlixPrimary)
                    }
                    .disabled(!viewModel.canManageGroups)
                }
            }
            ToolbarItem {
                Button {
                    viewModel.showCreateSheet = true
                } label: {
                    Image(systemName: "plus")
                        .foregroundColor(.weFlixPrimary)
                }
            }
            #else
            if viewModel.showsGroupControl {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.pendingGroupAction = .create
                    } label: {
                        Image(systemName: "folder.badge.plus")
                            .foregroundColor(.weFlixPrimary)
                    }
                    .disabled(!viewModel.canManageGroups)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    viewModel.showCreateSheet = true
                } label: {
                    Image(systemName: "plus")
                        .foregroundColor(.weFlixPrimary)
                }
            }
            #endif
        }
        .sheet(isPresented: $viewModel.showCreateSheet) {
            createSheet
        }
        .sheet(item: $viewModel.pendingGroupAction) { action in
            GroupActionSheet(action: action, viewModel: viewModel)
        }
        .task {
            await viewModel.loadCollections()
        }
        .refreshable {
            await viewModel.loadCollections()
        }
    }

    // MARK: - Sectioned list

    private var sectionedList: some View {
        List {
            ForEach(viewModel.sections) { section in
                Section {
                    if section.collections.isEmpty {
                        Text(emptyGroupHint)
                            .font(.weFlixSmall)
                            .foregroundColor(.weFlixSecondaryText)
                            .listRowBackground(Color.weFlixSurface)
                    } else {
                        ForEach(section.collections) { collection in
                            collectionRow(collection)
                                .listRowBackground(Color.weFlixSurface)
                                #if !os(tvOS)
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        viewModel.pendingGroupAction = .deleteCollection(collection)
                                    } label: {
                                        Label(.collectionsDelete, systemImage: "trash")
                                    }
                                    if viewModel.canManageGroups {
                                        Button {
                                            viewModel.pendingGroupAction = .move(collection)
                                        } label: {
                                            Label(.collectionsMove, systemImage: "folder")
                                        }
                                        .tint(.weFlixPrimary)
                                    }
                                }
                                #endif
                        }
                    }
                } header: {
                    sectionHeader(section)
                }
            }
        }
        #if os(tvOS) || os(macOS)
        .listStyle(.plain)
        #else
        .listStyle(.insetGrouped)
        #endif
        .weFlixScrollContentBackgroundHidden()
    }

    /// tvOS has no Move action, so it only notes the group is empty.
    private var emptyGroupHint: LocalizedStringResource {
        #if os(tvOS)
        .collectionsGroupEmpty
        #else
        .collectionsGroupEmptyHint
        #endif
    }

    @ViewBuilder
    private func sectionHeader(_ section: UserCollectionSection) -> some View {
        HStack {
            Group {
                if let name = section.name {
                    Text(name)
                } else {
                    Text(.collectionsUngrouped)
                }
            }
                .font(.weFlixCaption)
                .foregroundColor(.weFlixSecondaryText)
            Spacer()
            if viewModel.canManageGroups, let groupId = section.groupId,
               let group = viewModel.groups.first(where: { $0.id == groupId }) {
                Menu {
                    Button {
                        viewModel.pendingGroupAction = .rename(group)
                    } label: {
                        Label(.collectionsGroupRename, systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        viewModel.pendingGroupAction = .delete(group)
                    } label: {
                        Label(.collectionsGroupDelete, systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.weFlixSecondaryText)
                }
            }
        }
    }

    /// The capability read failed: groups can't be managed until it is
    /// retried, but nothing concludes they are unsupported.
    private func groupSupportNotice(_ message: String) -> some View {
        HStack(spacing: WeFlixTheme.padding) {
            Text(message)
                .font(.weFlixCaption)
                .foregroundColor(.weFlixSecondaryText)
            Spacer()
            Button(.commonRetry) {
                Task { await viewModel.retryGroupSupport() }
            }
            .foregroundColor(.weFlixPrimary)
        }
        .padding(.horizontal, WeFlixTheme.padding)
        .padding(.vertical, 8)
        .background(Color.weFlixSurface)
    }

    private func collectionRow(_ collection: UserCollection) -> some View {
        Button {
            router.navigate(to: .collectionDetail(collectionId: collection.id, title: collection.name))
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(collection.name)
                        .font(.weFlixBody)
                        .foregroundColor(.weFlixOnSurface)

                    Text(rowSubtitle(for: collection))
                        .font(.weFlixCaption)
                        .foregroundColor(.weFlixSecondaryText)
                }

                Spacer()

                Image(systemName: "chevron.forward")
                    .font(.weFlixCaption)
                    .foregroundColor(.weFlixSecondaryText)
            }
            .padding(.vertical, 4)
        }
    }

    /// The kind is the server's collection type; a collection without one
    /// reads as Custom.
    private func rowSubtitle(for collection: UserCollection) -> String {
        let kind = collection.collectionType?.capitalized
            ?? AppLanguage.string(.collectionsTypeCustom, locale: locale)
        if let count = collection.itemCount, count > 0 {
            return AppLanguage.string(.collectionsRowKindCount(count: count, LocaleFormat.groupedCount(count, locale: locale), kind), locale: locale)
        }
        return kind
    }

    // MARK: - Create Sheet

    private var createSheet: some View {
        NavigationStack {
            VStack(spacing: WeFlixTheme.largePadding) {
                TextField(text: $viewModel.newCollectionName) { Text(.collectionsCreateNameLabel) }
                    .textFieldStyle(WeFlixTextFieldStyle())

                if let message = viewModel.createError {
                    Text(message)
                        .font(.weFlixCaption)
                        .foregroundColor(.weFlixError)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(.collectionsCreateAction) {
                    Task { await viewModel.createCollection() }
                }
                .weFlixPrimaryButton()
                .disabled(viewModel.isSaving
                    || viewModel.newCollectionName.trimmingCharacters(in: .whitespaces).isEmpty)

                Spacer()
            }
            .padding(WeFlixTheme.padding)
            .weFlixSheetBackground()
            .navigationTitle(Text(.collectionsCreateTitle))
            .weFlixNavigationTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(.commonCancel) {
                        viewModel.showCreateSheet = false
                    }
                    .foregroundColor(.weFlixSecondaryText)
                }
            }
            .weFlixNavigationBarSurfaceBackground()
        }
        .presentationDetents([.medium])
    }
}

/// Modal for create-group / rename-group / delete-group / move-collection /
/// delete-collection. Edits of an existing item read its current version when
/// the sheet opens and send that version; after a conflict or an unknown
/// outcome the sheet offers Reload instead of resending.
private struct GroupActionSheet: View {
    let action: CollectionsViewModel.GroupAction
    let viewModel: CollectionsViewModel

    @State private var name: String = ""
    @State private var pendingMoveTarget: String? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    var body: some View {
        NavigationStack {
            content
                .weFlixSheetBackground()
                .weFlixNavigationTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(.commonCancel) { dismiss() }
                            .foregroundColor(.weFlixSecondaryText)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(confirmLabel) { Task { await confirm() } }
                            .foregroundColor(.weFlixPrimary)
                            .disabled(!canConfirm)
                    }
                }
                .weFlixNavigationBarSurfaceBackground()
        }
        .presentationDetents([.medium])
        .task {
            await viewModel.loadEditor()
        }
        .onAppear {
            switch action {
            case .rename(let g): name = g.name
            case .move(let c): pendingMoveTarget = c.groupId
            default: break
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch action {
        case .create:
            nameForm(title: .collectionsGroupNewTitle, prompt: .collectionsGroupNamePrompt)
        case .rename(let group):
            nameForm(title: .collectionsGroupRenameTitle(group.name), prompt: .collectionsGroupNamePrompt)
        case .delete(let group):
            VStack(spacing: WeFlixTheme.padding) {
                Text(.collectionsDeleteNamed(group.name))
                    .font(.weFlixTitle)
                    .foregroundStyle(Color.weFlixOnSurface)
                Text(.collectionsGroupDeleteBody)
                    .font(.weFlixBody)
                    .foregroundStyle(Color.weFlixSecondaryText)
                    .multilineTextAlignment(.center)
                errorBanner
                Spacer()
            }
            .padding(WeFlixTheme.padding)
            .navigationTitle(Text(.collectionsGroupDelete))
        case .deleteCollection(let collection):
            VStack(spacing: WeFlixTheme.padding) {
                Text(.collectionsDeleteNamed(collection.name))
                    .font(.weFlixTitle)
                    .foregroundStyle(Color.weFlixOnSurface)
                Text(.collectionsDeleteBody)
                    .font(.weFlixBody)
                    .foregroundStyle(Color.weFlixSecondaryText)
                    .multilineTextAlignment(.center)
                errorBanner
                Spacer()
            }
            .padding(WeFlixTheme.padding)
            .navigationTitle(Text(.collectionsDeleteTitle))
        case .move(let collection):
            VStack(spacing: 0) {
                List {
                    Section {
                        Button {
                            pendingMoveTarget = nil
                        } label: {
                            moveOptionRow(
                                label: AppLanguage.string(.collectionsUngrouped, locale: locale),
                                selected: pendingMoveTarget == nil
                            )
                        }
                        .listRowBackground(Color.weFlixSurface)
                        ForEach(viewModel.groups) { group in
                            Button {
                                pendingMoveTarget = group.id
                            } label: {
                                moveOptionRow(label: group.name, selected: pendingMoveTarget == group.id)
                            }
                            .listRowBackground(Color.weFlixSurface)
                        }
                    } header: {
                        Text(.collectionsMoveTo(collection.name))
                    }
                }
                #if os(tvOS) || os(macOS)
                .listStyle(.plain)
                #else
                .listStyle(.insetGrouped)
                #endif
                .weFlixScrollContentBackgroundHidden()
                errorBanner
                    .padding(.horizontal, WeFlixTheme.padding)
                    .padding(.bottom, WeFlixTheme.padding)
            }
            .navigationTitle(Text(.collectionsMoveTitle))
        }
    }

    private func nameForm(title: LocalizedStringResource, prompt: LocalizedStringResource) -> some View {
        VStack(spacing: WeFlixTheme.largePadding) {
            TextField(text: $name) { Text(prompt) }
                .textFieldStyle(WeFlixTextFieldStyle())
            errorBanner
            Spacer()
        }
        .padding(WeFlixTheme.padding)
        .navigationTitle(Text(title))
    }

    @ViewBuilder
    private var errorBanner: some View {
        if let message = viewModel.groupError {
            Text(message)
                .font(.weFlixCaption)
                .foregroundColor(.weFlixError)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        if viewModel.editorNeedsReload {
            Button(.collectionsReload) {
                Task { await viewModel.loadEditor() }
            }
            .foregroundColor(.weFlixPrimary)
            .disabled(viewModel.isLoadingEditor)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func moveOptionRow(label: String, selected: Bool) -> some View {
        HStack {
            Text(label)
                .font(.weFlixBody)
                .foregroundColor(.weFlixOnSurface)
            Spacer()
            if selected {
                Image(systemName: "checkmark")
                    .foregroundColor(.weFlixPrimary)
            }
        }
    }

    private var confirmLabel: LocalizedStringResource {
        switch action {
        case .create: return .collectionsGroupCreate
        case .rename: return .commonSave
        case .delete, .deleteCollection: return .collectionsDelete
        case .move: return .collectionsMove
        }
    }

    private var canConfirm: Bool {
        guard viewModel.canSubmitGroupAction else { return false }
        switch action {
        case .create, .rename:
            return !name.trimmingCharacters(in: .whitespaces).isEmpty
        case .delete, .move, .deleteCollection:
            return true
        }
    }

    private func confirm() async {
        switch action {
        case .create:
            await viewModel.createGroup(name: name)
        case .rename:
            await viewModel.renameGroup(name: name)
        case .delete(let group):
            await viewModel.deleteGroup(id: group.id)
        case .move:
            await viewModel.moveCollection(toGroupId: pendingMoveTarget)
        case .deleteCollection(let collection):
            await viewModel.deleteCollection(id: collection.id)
        }
        // The view model clears `pendingGroupAction` only on success;
        // keep the sheet open on error so the failure and any Reload
        // action show in the sheet, with the draft intact.
        if viewModel.pendingGroupAction == nil {
            dismiss()
        }
    }
}

@Observable
@MainActor
private class LibraryCollectionsViewModel {
    /// Ordered render sections — either named groups from the server or
    /// a single anonymous section synthesized from a flat response.
    var sections: [LibraryCollectionSection] = []
    var isLoading = false
    var error: ErrorState?

    var isEmpty: Bool { sections.allSatisfy { $0.collections.isEmpty } }

    func loadCollections(libraryId: Int) async {
        let key = "library:\(libraryId):collections"
        if sections.isEmpty,
           let cached: [LibraryCollectionSection] = ResponseCache.shared.get(key) {
            sections = cached
        }
        isLoading = sections.isEmpty
        error = nil

        do {
            let response = try await WeFlixAPI.shared.libraryCollections(libraryId: libraryId)
            let resolved = response.resolvedSections
            ResponseCache.shared.set(resolved, for: key)
            sections = resolved
        } catch let err {
            if sections.isEmpty {
                error = ErrorState(err)
            }
        }

        isLoading = false
    }
}

struct LibraryCollectionsView: View {
    let libraryId: Int
    var mediaScope: LibraryVideoScope? = nil

    @Environment(\.libraryPageRefreshCount) private var pageRefreshCount
    @State private var viewModel = LibraryCollectionsViewModel()
    @State private var uiCustomization = UICustomizationPreferences.shared
    @State private var gridWidth: CGFloat = 0
    @Environment(AppRouter.self) private var router
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.verticalSizeClass) private var vSize
    @Environment(\.locale) private var locale

    #if os(iOS)
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var metrics: BrowseGridMetrics {
        BrowseGridMetrics.resolve(
            containerWidth: gridWidth,
            horizontalSizeClass: hSize,
            verticalSizeClass: vSize,
            dynamicTypeSize: dynamicTypeSize,
            posterSize: uiCustomization.cardPresentation.posterSize,
            forcesThreeColumnsOnPhone: true
        )
    }
    #endif

    private var columns: [GridItem] {
        #if os(iOS)
        metrics.columns
        #else
        AdaptiveColumns.posters(for: hSize, posterSize: uiCustomization.cardPresentation.posterSize)
        #endif
    }

    var body: some View {
        Group {
            if !viewModel.isEmpty {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: WeFlixTheme.padding) {
                        ForEach(viewModel.sections) { section in
                            sectionView(section)
                        }
                    }
                    .padding(WeFlixTheme.padding)
                    .padding(.bottom, WeFlixTheme.largePadding)
                }
                .reportsPageChromeScroll()
                .scrollsToTopOnLibraryDockRequest()
            } else if let error = viewModel.error {
                ErrorView(state: error, onRetry: { Task { await viewModel.loadCollections(libraryId: libraryId) } })
            } else if viewModel.isLoading {
                Color.clear
            } else {
                EmptyStateView(
                    icon: "square.stack.3d.up.fill",
                    title: AppLanguage.string(.collectionsEmpty, locale: locale),
                    subtitle: AppLanguage.string(.collectionsEmptyLibraryHint, locale: locale)
                )
            }
        }
        .weFlixPageBackground()
        .task(id: libraryId) {
            await viewModel.loadCollections(libraryId: libraryId)
        }
        .refreshable {
            await viewModel.loadCollections(libraryId: libraryId)
            pageRefreshCount?.wrappedValue += 1
        }
    }

    @ViewBuilder
    private func sectionView(_ section: LibraryCollectionSection) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if !section.name.isEmpty {
                Text(section.name)
                    .font(.weFlixTitle)
                    .foregroundColor(.weFlixOnSurface)
            }
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(section.collections) { collection in
                    // Through the router, not NavigationLink(value:), so the
                    // router's record of pushed routes stays in step with the
                    // stack: the Mac sidebar highlights from it, and closing
                    // Requests screens reads it.
                    Button {
                        router.navigate(to: .libraryCollection(
                            libraryId: libraryId,
                            collectionId: collection.id,
                            title: collection.name,
                            kind: collection.kind,
                            mediaScope: mediaScope
                        ))
                    } label: {
                        LibraryCollectionCard(
                            collection: collection,
                            cardWidthOverride: libraryCollectionCardWidthOverride,
                            showItemCount: mediaScope == nil
                        )
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(libraryCollectionAccessibilityLabel(
                        collection, showItemCount: mediaScope == nil, locale: locale
                    ))
                }
            }
            #if os(iOS)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { width in
                guard abs(width - gridWidth) >= 0.5 else { return }
                gridWidth = width
            }
            #endif
        }
    }

    private var libraryCollectionCardWidthOverride: CGFloat? {
        #if os(iOS)
        metrics.cardWidth
        #else
        nil
        #endif
    }
}

struct LibraryCollectionCard: View {
    let collection: LibraryCollection
    let cardWidthOverride: CGFloat?
    var showItemCount = true
    /// Replaces the type line under the name, as "by Name" does for another
    /// profile's collection in a Home or library row.
    var byline: String? = nil
    @State private var uiCustomization = UICustomizationPreferences.shared
    @Environment(\.locale) private var locale

    private var cardWidth: CGFloat {
        cardWidthOverride
            ?? (WeFlixTheme.posterCardWidth * uiCustomization.cardPresentation.posterSize.scale)
    }
    private var cardHeight: CGFloat {
        Self.artworkSize(width: cardWidth).height
    }

    /// The poster's size at `width`, as the card draws and decodes it.
    static func artworkSize(width: CGFloat) -> CGSize {
        MediaCardAspect.poster.artworkSize(width: width)
    }

    var body: some View {
        #if os(tvOS)
        VStack(alignment: .leading, spacing: 4) {
            artwork
            Text(collection.name).font(.weFlixCardTitle).lineLimit(1)
            metadata
        }
        .frame(width: cardWidth, alignment: .leading)
        #else
        PosterCardLayout(title: collection.name, width: cardWidth) {
            artwork
        } metadata: {
            metadata
        }
        #endif
    }

    private var artwork: some View {
        ZStack(alignment: .bottomTrailing) {
            poster

            if showItemCount {
                Text(countLabel)
                    .font(.weFlixSmall)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.black.opacity(0.65))
                    .clipShape(Capsule())
                    .padding(8)
            }
        }
        .frame(width: cardWidth, height: cardHeight)
        .clipShape(RoundedRectangle(cornerRadius: WeFlixTheme.posterCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: WeFlixTheme.posterCornerRadius, style: .continuous)
                .stroke(WeFlixTheme.cardBorderColor, lineWidth: WeFlixTheme.cardBorderWidth)
        )
    }

    private var metadata: some View {
        Text(typeLabel)
            .font(.weFlixCardMetadata)
            .foregroundStyle(Color.weFlixSecondaryText)
            .lineLimit(1)
    }

    @ViewBuilder
    private var poster: some View {
        if let posterUrl = collection.posterUrl, !posterUrl.isEmpty {
            AsyncImageView(
                url: posterUrl,
                thumbhash: collection.posterThumbhash,
                targetSize: CGSize(width: cardWidth, height: cardHeight),
                contentMode: .fill
            )
            .frame(width: cardWidth, height: cardHeight)
        } else {
            ZStack {
                Color.weFlixSurfaceVariant
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(.weFlixSecondaryText)
            }
            .frame(width: cardWidth, height: cardHeight)
        }
    }

    private var countLabel: String {
        if let itemCount = collection.itemCount {
            return LocaleFormat.groupedCount(itemCount, locale: locale)
        }
        return AppLanguage.string(.collectionsTypeSmart, locale: locale)
    }

    private var typeLabel: String {
        if let byline { return byline }
        if collection.kind == .userCollections {
            return AppLanguage.string(.collectionsUserCollection, locale: locale)
        }
        return collection.collectionType?.capitalized ?? AppLanguage.string(.collectionsCollection, locale: locale)
    }
}

struct LibraryCollectionDetailView: View {
    let libraryId: Int
    let collectionId: String
    let title: String?
    let kind: LibraryCollectionKind?
    var mediaScope: LibraryVideoScope? = nil

    @State private var viewModel = LibraryCollectionDetailViewModel()
    @State private var shuffleLauncher = ShuffleLauncher()
    @Environment(AppRouter.self) private var router
    @Environment(\.locale) private var locale

    private var shuffleKind: ShuffleScopeKind {
        (kind ?? .regular).shuffleScopeKind
    }

    /// A shuffle scope has no media type, so a Movies or Series view of a
    /// mixed library's collection would shuffle titles of both types.
    private var offersShuffle: Bool {
        mediaScope == nil && ShuffleFeatureStore.shared.supports(shuffleKind)
    }

    var body: some View {
        Group {
            #if os(tvOS)
            if viewModel.items.isEmpty, let error = viewModel.error {
                ErrorView(state: error, onRetry: { Task { await loadItems(reset: true) } })
                    .weFlixPageBackground()
            } else {
                tvContent.id("\(collectionId)-\(libraryId)")
            }
            #else
            if !viewModel.items.isEmpty {
                content
            } else if let error = viewModel.error {
                ErrorView(state: error, onRetry: { Task { await loadItems(reset: true) } })
            } else if viewModel.isLoading {
                Color.clear
            } else {
                EmptyStateView(
                    icon: "square.stack.3d.up.fill",
                    title: AppLanguage.string(.collectionsEmptyItemsTitle, locale: locale),
                    subtitle: AppLanguage.string(.collectionsEmptyItemsBody, locale: locale)
                )
            }
            #endif
        }
        #if !os(tvOS)
        .weFlixPageBackground()
        .navigationTitle(title.map { Text($0) } ?? Text(.collectionsCollection))
        .weFlixNavigationTitleDisplayMode(.large)
        #endif
        // Collection items can live in other libraries, and a library-scoped
        // item read 404s for those. Keep cards and play actions unscoped, like
        // the web client.
        .environment(\.browseLibraryId, nil)
        .task(id: "\(libraryId)-\(collectionId)-\(mediaScope?.rawValue ?? "all")-\(kind?.rawValue ?? "regular")") {
            await loadItems(reset: true, keepsLaterPages: true)
        }
        .shuffleFailureAlert(shuffleLauncher)
        .refreshable {
            await loadItems(reset: true)
        }
        // Adding or removing a title from this personal collection elsewhere
        // reloads the grid.
        .onReceive(NotificationCenter.default.publisher(for: .collectionItemsDidChange)) { note in
            guard kind == .userCollections, (note.object as? String) == collectionId else { return }
            Task { await loadItems(reset: true) }
        }
    }

    /// A profile's collection listed on a library page is pinned from its own page.
    private var isPinnable: Bool { kind == nil || kind == .regular }

    #if os(tvOS)
    private var tvContent: some View {
        TVCollectionPage(
            title: title,
            countText: CollectionCount.text(
                loaded: viewModel.items.count, total: viewModel.totalItems, hasMore: viewModel.hasMore, locale: locale
            ),
            items: viewModel.items,
            isEmpty: viewModel.items.isEmpty && !viewModel.isLoading && !viewModel.hasMore,
            emptySubtitle: AppLanguage.string(.collectionsEmptyItemsBody, locale: locale),
            shuffle: offersShuffle
                ? .init(isStarting: shuffleLauncher.isStarting) {
                    shuffleLauncher.start(ShuffleScopeRequest(kind: shuffleKind, id: collectionId), router: router)
                }
                : nil,
            offersPlacement: isPinnable,
            placement: CollectionPlacementModel(
                collectionId: collectionId, title: title, isUserCollection: !isPinnable, sourceLibraryId: libraryId
            )
        ) {
            TVCatalogGrid(
                items: viewModel.items,
                isLoading: viewModel.isLoading,
                hasMore: viewModel.hasMore,
                onItemTap: { item in
                    router.navigate(to: .itemDetail(browseItem: item))
                },
                onNearEnd: { _ in Task { await loadMoreIfNeeded() } },
                cardWidth: TVCollectionLayout.cardWidth
            )
        }
    }
    #else
    private var content: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: WeFlixTheme.padding) {
                HStack(spacing: 12) {
                    if offersShuffle {
                        ShuffleButton(isStarting: shuffleLauncher.isStarting) {
                            shuffleLauncher.start(ShuffleScopeRequest(kind: shuffleKind, id: collectionId), router: router)
                        }
                    }
                    if isPinnable {
                        CollectionPinActionBar(
                            collectionId: collectionId,
                            title: title,
                            isUserCollection: false,
                            sourceLibraryId: libraryId
                        )
                        .id("\(collectionId)-\(libraryId)")
                    }
                    Text(countLabel)
                        .font(.weFlixCaption)
                        .foregroundColor(.weFlixSecondaryText)
                }

                CatalogGrid(
                    items: viewModel.items,
                    isLoading: viewModel.isLoading,
                    hasMore: viewModel.hasMore,
                    forcesThreeColumnsOnPhone: true,
                    onItemTap: { item in
                        router.navigate(to: .itemDetail(browseItem: item))
                    },
                    onLoadMore: {
                        Task { await loadMoreIfNeeded() }
                    }
                )
            }
            .padding(.horizontal, WeFlixTheme.padding)
            .padding(.top, WeFlixTheme.smallPadding)
            .padding(.bottom, WeFlixTheme.largePadding)
        }
    }

    private var countLabel: LocalizedStringResource {
        if viewModel.hasMore {
            return .collectionsItemCountMore(count: viewModel.items.count, LocaleFormat.integer(viewModel.items.count))
        }
        let count = viewModel.totalItems ?? viewModel.items.count
        return .collectionsItemCount(count: count, LocaleFormat.integer(count))
    }
    #endif

    private func loadMoreIfNeeded() async {
        guard viewModel.hasMore, !viewModel.isLoading else { return }
        await loadItems(reset: false)
    }

    private func loadItems(reset: Bool, keepsLaterPages: Bool = false) async {
        await viewModel.load(libraryId: libraryId, collectionId: collectionId,
                             kind: kind ?? .regular, mediaScope: mediaScope, reset: reset,
                             keepsLaterPages: keepsLaterPages)
    }
}
