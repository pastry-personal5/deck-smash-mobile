import Application
import Foundation
import Infrastructure  // Only startup code may import this layer.
import SwiftUI

@main
struct DeckSmashApp: App {
    @State private var model = AppModel(
        open: { try await Services.open(in: folder) },
        startFresh: { try DataFolder(folder).startFresh() })

    private nonisolated static let folder = URL.applicationSupportDirectory.appending(path: "Data")

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
                .onOpenURL { model.imports.open([$0]) }
        }
    }
}

extension Services {
    @concurrent
    static func open(in url: URL) async throws -> Services {
        let folder = try DataFolder(url)
        let store = try DatabaseStore(folder.database)
        let library = try PackageFolder(folder.packages)
        let journal = try await Journal.open(
            store: store, library: library, scheduler: FSRSScheduler())
        return Services(
            browse: BrowseLibrary(store: store),
            importDeck: ImportDeck(store: store, library: library, journal: journal),
            problems: FindProblems(store: store, library: library),
            study: {
                StudySession(deck: $0, store: store, library: library, journal: journal)
            })
    }
}
