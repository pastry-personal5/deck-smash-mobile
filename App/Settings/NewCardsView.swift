import Domain
import SwiftUI

extension NewCardsLimit {
    var title: String {
        switch self {
        case .perDeck: "Per deck"
        case .allDecks: "All decks together"
        }
    }
}

struct NewCardsView: View {
    let model: NewCardsModel
    /// A copy, because a field does not show a value that its own binding has shortened.
    @State private var text = ""
    @State private var selection: TextSelection?
    @FocusState private var isFocused: Bool

    var body: some View {
        List {
            Section {
                LabeledContent("New cards a day") {
                    TextField(
                        "New cards a day", text: $text, selection: $selection,
                        prompt: Text(model.limit, format: .number)
                    )
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    // Or it takes half the row, and large text cuts the label off.
                    .fixedSize()
                    .focused($isFocused)
                }
                .contentShape(.rect)
                .onTapGesture { isFocused = true }
            }
            Section {
                ForEach(NewCardsLimit.allCases, id: \.self) { option in
                    ChoiceRow(title: option.title, isChosen: model.counting == option) {
                        Task { await model.choose(option) }
                    }
                    .disabled(model.isChoosing)
                }
            } header: {
                Text("Daily limit")
            } footer: {
                Text(Words.dailyLimit(model.limit, model.counting))
            }
        }
        .navigationTitle("New Cards")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // The number pad has no Return key.
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isFocused = false }
            }
        }
        .onChange(of: model.text, initial: true) { text = model.text }
        .onChange(of: text) {
            model.type(text)
            if text != model.text { text = model.text }
        }
        .onChange(of: isFocused) {
            if isFocused {
                // A tap beside the number would put the cursor before it. Now typing replaces it.
                selection = TextSelection(range: text.startIndex..<text.endIndex)
            } else {
                Task { await model.save() }
            }
        }
        .onDisappear { Task { await model.save() } }
    }
}
