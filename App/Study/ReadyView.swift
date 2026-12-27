import Application
import Domain
import Observation
import SwiftUI

/// The deck that was tapped on Home, before its study starts.
@MainActor @Observable
final class ReadyModel {
    let deck: String
    /// From Home, until the summary is read.
    private let first: StudyNumbers
    private(set) var summary: DeckSummary?
    /// Another device deleted the deck.
    var isDeckDeleted = false
    let session: StudySession
    private let onFailure: (any Error) -> Void

    init(
        _ entry: BrowseLibrary.Entry, session: StudySession,
        onFailure: @escaping (any Error) -> Void
    ) {
        deck = entry.deck.name
        first = entry.numbers
        self.session = session
        self.onFailure = onFailure
    }

    var numbers: StudyNumbers { summary?.numbers ?? first }
    var isDone: Bool { numbers == StudyNumbers(new: 0, learning: 0, due: 0) }

    /// The numbers change with the time too.
    func load() async {
        do { summary = try await session.summary(at: .now) } catch { onFailure(error) }
    }
}

struct ReadyView: View {
    let model: ReadyModel
    let syncing: SyncModel
    let chooseFolder: () -> Void
    /// Nothing beside the list.
    let goHome: (() -> Void)?
    let study: () -> Void
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if model.isDeckDeleted { DeletedView(goHome: goHome) } else { ready }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task(id: scenePhase) { if scenePhase == .active { await model.load() } }
    }

    private var ready: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(model.deck).font(.largeTitle.bold())
                NumbersTable(numbers: model.numbers)
                // Not beside the button, where large text would cover the numbers.
                if model.isDone, let summary = model.summary {
                    Text(Words.readyLines(for: summary).joined(separator: "\n"))
                        .foregroundStyle(.secondary)
                }
                StudySyncPanel(syncing: syncing, chooseFolder: chooseFolder)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .readableWidth()
        }
        .safeAreaInset(edge: .bottom) {
            StudyButton(title: "Study Now", action: study)
                .padding(.horizontal)
                .padding(.bottom, 8)
                .readableWidth()
                .disabled(model.isDone)
        }
    }
}
