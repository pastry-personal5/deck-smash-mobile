import Domain
import SwiftUI

/// What the chosen files hold, before anything is saved.
struct ImportPreviewView: View {
    @Bindable var model: ImportModel

    var body: some View {
        NavigationStack {
            Group {
                if let progress = model.progress {
                    ProgressView("Reading \(progress.file) of \(progress.total)")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let preview = model.preview {
                    PreviewList(
                        preview: preview, refusals: model.refusals, answer: model.answer)
                } else {
                    Color.clear
                }
            }
            .disabled(model.isSaving)
            .navigationTitle("Import")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { model.cancel() }.disabled(model.isSaving)
                }
                if model.progress == nil, model.preview?.hasChanges == true {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Import") { Task { await model.save() } }
                            .disabled(!model.canSave)
                    }
                }
            }
        }
        .alert("The decks were not imported.", isPresented: $model.didFail) {
            Button("OK") {}
        } message: {
            Text(
                "Deck Smash could not save to \(Words.thisDevice). Free some space, then try again."
            )
        }
    }
}

private struct PreviewList: View {
    let preview: ImportPreview
    let refusals: [ImportModel.Refusal]
    let answer: (ImportPreview.Question, ImportPreview.Answer) -> Void

    var body: some View {
        let questions = preview.questions
        let rows = preview.rows
        List {
            if preview.hasChanges {
                let totals = preview.totals
                Text("\(Words.count(totals.decks, "deck")), \(Words.count(totals.cards, "card"))")
                    .font(.headline)
            }
            if !questions.isEmpty {
                Section("Needs an answer") {
                    ForEach(questions, id: \.self) { question in
                        QuestionRow(
                            question: question, notes: preview.notes(of: question),
                            answer: preview.answers[question],
                            isReturning: preview.isReturning(question)
                        ) { answer(question, $0) }
                    }
                }
            }
            if !refusals.isEmpty {
                Section("Can't be imported") {
                    ForEach(refusals) { refusal in
                        PreviewRow(title: refusal.file, lines: [Words.reason(refusal.reason)])
                    }
                }
            }
            if !rows.isEmpty {
                Section("Decks") {
                    ForEach(rows, id: \.self) { row in
                        PreviewRow(title: row.deck, lines: Words.lines(for: row))
                    }
                }
            }
        }
    }
}

private struct PreviewRow: View {
    let title: String
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
            ForEach(lines, id: \.self) { line in
                Text(line).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}

private struct QuestionRow: View {
    let question: ImportPreview.Question
    let notes: (shared: Int, total: Int)
    let answer: ImportPreview.Answer?
    /// Whether the new deck was deleted earlier.
    let isReturning: Bool
    let choose: (ImportPreview.Answer) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PreviewRow(
                title: question.new,
                lines: [
                    "Shares \(notes.shared.formatted()) of \(Words.count(notes.total, "note")) "
                        + "with \(question.old). Is it the same deck, renamed?"
                ])
            ViewThatFits(in: .horizontal) {
                HStack { AnswerButtons(answer: answer, choose: choose) }
                VStack(alignment: .leading) { AnswerButtons(answer: answer, choose: choose) }
            }
            switch answer {
            case .sameDeck: AnswerEffect(text: "Progress moves to the new name.")
            case .differentDeck:
                AnswerEffect(
                    text: isReturning
                        ? "Your earlier progress comes back." : "All its cards start as new.")
            case nil: EmptyView()
            }
        }
    }
}

private struct AnswerEffect: View {
    let text: LocalizedStringKey

    var body: some View {
        Text(text).font(.subheadline).foregroundStyle(.secondary)
    }
}

private struct AnswerButtons: View {
    let answer: ImportPreview.Answer?
    let choose: (ImportPreview.Answer) -> Void

    var body: some View {
        AnswerButton(title: "Same Deck", isChosen: answer == .sameDeck) { choose(.sameDeck) }
        AnswerButton(title: "Different Deck", isChosen: answer == .differentDeck) {
            choose(.differentDeck)
        }
    }
}

private struct AnswerButton: View {
    let title: LocalizedStringKey
    let isChosen: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                if isChosen { Image(systemName: "checkmark") }
                Text(title)
            }
            .frame(minHeight: 30)
        }
        .buttonStyle(.bordered)
        .tint(isChosen ? Color.accentColor : .primary)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}
