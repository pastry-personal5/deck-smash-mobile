import SwiftUI

/// Light or dark mode. Each device keeps its own.
enum Appearance: String, CaseIterable {
    case auto, dark, light

    static let key = "appearance"

    var name: String { rawValue.capitalized }

    /// Nothing follows iOS.
    var colorScheme: ColorScheme? {
        switch self {
        case .auto: nil
        case .dark: .dark
        case .light: .light
        }
    }
}

/// The text size of answers, in whole percent of the deck's own. Each device keeps its own.
enum AnswerSize {
    static let key = "answerTextSize"
    static let initial = 85
    static let range = 70...100
    static let step = 5
}

struct AppearanceView: View {
    @AppStorage(Appearance.key) private var appearance = Appearance.auto
    @AppStorage(AnswerSize.key) private var answerSize = AnswerSize.initial

    var body: some View {
        List {
            Section("Light or dark mode") {
                Picker("Light or dark mode", selection: $appearance) {
                    ForEach(Appearance.allCases, id: \.self) { Text($0.name) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
            Section {
                Stepper(value: $answerSize, in: AnswerSize.range, step: AnswerSize.step) {
                    LabeledContent("Text size", value: "\(answerSize)%")
                }
            } header: {
                Text("Answers")
            } footer: {
                Text("Appearance is only for \(Words.thisDevice).")
            }
        }
        .navigationTitle("Appearance")
        .navigationBarTitleDisplayMode(.inline)
    }
}
