import Application
import Domain
import SwiftUI

/// What is left today in all decks together.
struct TodayView: View {
    let model: AppModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let numbers = model.today {
                    if model.decks.isEmpty {
                        NoDecks { model.screen = .importing }
                    } else {
                        Text(Words.leftToday(numbers)).font(.title2.bold())
                        if numbers.total > 0 { NumbersTable(numbers: numbers) }
                    }
                }
                Text(Words.syncLine(model.syncing.status, isWorking: model.syncing.isWorking))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .readableWidth()
        }
        .navigationTitle("Today")
        .navigationBarTitleDisplayMode(.inline)
        // The numbers change with the time too.
        .task(id: scenePhase) { if scenePhase == .active { await model.loadToday() } }
    }
}
