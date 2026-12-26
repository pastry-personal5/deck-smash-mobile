import Application
import SwiftUI

struct AskAIView: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let model: AskAIModel

    var body: some View {
        List {
            if model.types.isEmpty {
                Text("No decks yet").foregroundStyle(.secondary)
            } else {
                Section {
                    let byName = Dictionary(grouping: model.types, by: \.name)
                    ForEach(model.types) { type in
                        row(type, showDeck: (byName[type.name]?.count ?? 0) > 1)
                    }
                } header: {
                    Text("Word")
                } footer: {
                    Text("The field that holds the word, for each kind of note.")
                }
                .disabled(model.isSaving)
            }
        }
        .navigationTitle("Ask AI")
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.load() }
    }

    private func row(_ type: BrowseLibrary.WordFields, showDeck: Bool) -> some View {
        let layout =
            textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        return layout {
            VStack(alignment: .leading) {
                Text(type.name)
                if showDeck { Text(type.deck).font(.caption).foregroundStyle(.secondary) }
            }
            if !textSize.isAccessibilitySize { Spacer() }
            if let chosen = model.field(for: type) {
                Menu {
                    ForEach(type.fields, id: \.self) { field in
                        Button {
                            Task { await model.choose(field, for: type) }
                        } label: {
                            if field == chosen {
                                Label(field, systemImage: "checkmark")
                            } else {
                                Text(field)
                            }
                        }
                    }
                } label: {
                    Label(chosen, systemImage: "chevron.up.chevron.down")
                }
                .accessibilityLabel(showDeck ? "\(type.name), \(type.deck)" : type.name)
                .accessibilityValue(chosen)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
