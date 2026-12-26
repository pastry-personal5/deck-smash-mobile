import Domain
import SwiftUI

/// What the decks hold that cannot be shown or played. Each reason is listed once.
struct ProblemsView: View {
    /// Nothing until the decks were checked for the first time.
    let problems: [Problem]?
    let check: () async -> Void

    var body: some View {
        List(problems ?? [], id: \.kind) { problem in
            ProblemRow(words: Words.problem(problem), problem: problem)
        }
        .overlay {
            if let problems {
                if problems.isEmpty {
                    ContentUnavailableView {
                        Text("No problems")
                    } description: {
                        Text("Everything in your decks can be shown and played.")
                    }
                }
            } else {
                ProgressView("Checking your decks…")
            }
        }
        .navigationTitle("Problems")
        .navigationBarTitleDisplayMode(.inline)
        .task { await check() }
    }
}

private struct ProblemRow: View {
    let words: Words.ProblemText
    let problem: Problem

    var body: some View {
        DisclosureGroup {
            if !problem.decks.isEmpty { names("In these decks", problem.decks) }
            if !problem.files.isEmpty { names("Files", problem.files) }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(words.title).font(.headline)
                Text(words.advice).font(.subheadline).foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
    }

    private func names(_ title: LocalizedStringKey, _ names: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).foregroundStyle(.secondary)
            ForEach(names, id: \.self) { Text($0) }
        }
        .font(.footnote)
    }
}
