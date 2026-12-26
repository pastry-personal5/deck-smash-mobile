import Domain
import SwiftUI

/// What is known already: whether the app stops opening soon, and what the last check found in the
/// decks. Each reason is listed once.
struct ProblemsView: View {
    let expiry: Date?
    /// Nothing until the decks were checked for the first time.
    let problems: [Problem]?
    let lastCheck: Date?
    let check: () async -> Void
    @State private var isChecking = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        List {
            if let expiry { ProblemLabel(words: Words.expiry(expiry)) }
            Section {
                ForEach(problems ?? [], id: \.kind) { problem in
                    ProblemRow(words: Words.problem(problem), problem: problem)
                }
                if expiry == nil, problems?.isEmpty == true {
                    ProblemLabel(words: Words.noProblems)
                }
            } header: {
                Group {
                    if let lastCheck {
                        Text("Last checked \(Words.timeOrDate(lastCheck))")
                    } else {
                        Text("Your decks have not been checked yet.")
                    }
                }
                .textCase(nil)
            }
        }
        // Always in reach, however long the list is.
        .safeAreaInset(edge: .bottom) {
            StudyButton(title: isChecking ? "Checking your decks…" : "Check Decks") {
                isChecking = true
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
            .readableWidth()
            .disabled(isChecking)
        }
        .navigationTitle("Problems")
        .navigationBarTitleDisplayMode(.inline)
        // Unlike a task of the button, this one stops when the user leaves, before Study needs the
        // audio session. In the background, where iOS can refuse to play fine clips, it waits.
        .task(id: [isChecking, scenePhase == .background]) {
            guard isChecking, scenePhase != .background else { return }
            await check()
            if !Task.isCancelled { isChecking = false }
        }
    }
}

private struct ProblemLabel: View {
    let words: Words.ProblemText

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(words.title).font(.headline)
            Text(words.advice).font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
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
            ProblemLabel(words: words)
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
