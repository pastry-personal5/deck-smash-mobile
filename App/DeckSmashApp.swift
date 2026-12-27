import Application
import Foundation
import Infrastructure  // Only startup code may import this layer.
import SwiftUI
import UserNotifications

@main
struct DeckSmashApp: App {
    @State private var model = AppModel(
        open: {
            try await Services.open(
                in: folder, device: await UIDevice.current.identifierForVendor)
        },
        startFresh: { try DataFolder(folder).startFresh() },
        expiry: AppExpiry.date, reminder: ReminderModel(centre: .iOS))

    private nonisolated static let folder = URL.applicationSupportDirectory.appending(path: "Data")

    /// iOS does not keep it.
    private static let silence = SilenceWhileOpen()

    init() { UNUserNotificationCenter.current().delegate = Self.silence }

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
                .onOpenURL { model.imports.open([$0]) }
        }
    }
}

extension Services {
    @concurrent
    static func open(
        in url: URL, device: UUID? = nil,
        openSyncFolder: @escaping @Sendable (Data) throws -> any SyncFolder = {
            try PickedFolder(bookmark: $0)
        }
    ) async throws -> Services {
        let folder = try DataFolder(url)
        let store = try DatabaseStore(folder.database)
        let library = try PackageFolder(folder.packages)
        let journal = try await Journal.open(
            store: store, library: library, scheduler: FSRSScheduler())
        let sync = SyncWithFolder(
            store: store, library: library, journal: journal,
            bookmark: PickedFolder.bookmark, open: openSyncFolder)
        try sync.prepare(device: device)
        return Services(
            browse: BrowseLibrary(store: store),
            importDeck: ImportDeck(store: store, library: library, journal: journal),
            problems: FindProblems(store: store, library: library),
            removeDeck: RemoveDeck(journal: journal),
            changeSetting: ChangeSetting(store: store, journal: journal),
            sync: sync,
            study: {
                StudySession(deck: $0, store: store, library: library, journal: journal)
            })
    }
}
