import Domain
import SwiftUI

extension OtherSound {
    var title: String {
        switch self {
        case .pause: "Pause everything"
        case .lowerMusic: "Lower music, pause talk"
        case .lower: "Lower everything"
        case .leaveAlone: "Leave alone"
        }
    }
    var explanation: String {
        switch self {
        case .pause:
            "Music, podcasts and videos pause when you tap Study Now. "
                + "Most continue when you leave study."
        case .lowerMusic:
            "Music gets quieter. Podcasts and audiobooks pause. Both return when you leave study."
        case .lower: "Music and podcasts get quieter until you leave study."
        case .leaveAlone: "Other apps play on at their own volume."
        }
    }
}

struct SoundView: View {
    let model: SoundModel

    private let options: [OtherSound] = [.pause, .lowerMusic, .lower, .leaveAlone]

    var body: some View {
        List {
            Section {
                ForEach(options, id: \.self) { option in
                    ChoiceRow(title: option.title, isChosen: model.choice == option) {
                        Task { await model.choose(option) }
                    }
                    .disabled(model.isSaving)
                }
            } header: {
                Text("Other apps during study")
            } footer: {
                VStack(alignment: .leading, spacing: 12) {
                    Text(model.choice.explanation)
                    Text(
                        "Background Sounds have their own settings in iOS, under "
                            + "Accessibility, Audio & Visual."
                    )
                }
            }
        }
        .navigationTitle("Sound")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// One of several choices in a list, with a checkmark if it is the current one.
struct ChoiceRow: View {
    let title: String
    let isChosen: Bool
    let choose: () -> Void

    var body: some View {
        Button(action: choose) {
            HStack {
                Text(title).foregroundStyle(Color.primary)
                Spacer()
                if isChosen { Image(systemName: "checkmark").accessibilityHidden(true) }
            }
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}
