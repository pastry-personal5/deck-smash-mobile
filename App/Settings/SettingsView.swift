import Application
import SwiftUI

struct SettingsView: View {
    let newCards: NewCardsModel
    let askAI: AskAIModel
    let sound: SoundModel
    let syncing: SyncModel
    let reminder: ReminderModel
    let expiry: Date?
    /// Whether one of its screens is open.
    @Binding var isDetailOpen: Bool

    @AppStorage(Appearance.key) private var appearance = Appearance.auto

    var body: some View {
        List {
            row("New Cards", value: newCards.limit.formatted()) { NewCardsView(model: newCards) }
            row("Appearance", value: appearance.name) { AppearanceView() }
            row("Sound", value: sound.choice.title) { SoundView(model: sound) }
            row("Ask AI") { AskAIView(model: askAI) }
            row("Reminder", value: Words.reminder(reminder)) { ReminderView(model: reminder) }
            row("Sync", value: Words.syncValue(syncing.status)) { SyncView(model: syncing) }
            row("About", value: AboutView.version) { AboutView(expiry: expiry) }
        }
        .task { await newCards.load() }
        .task { await reminder.loadPermission() }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(
        _ title: LocalizedStringKey, value: String? = nil, @ViewBuilder screen: () -> some View
    ) -> some View {
        NavigationLink {
            screen()
                .onAppear { isDetailOpen = true }
                .onDisappear { isDetailOpen = false }
        } label: {
            if let value {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        Text(title).fixedSize()
                        Spacer()
                        Text(value).foregroundStyle(.secondary).fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                        Text(value).foregroundStyle(.secondary).fixedSize(
                            horizontal: false, vertical: true)
                    }
                }
            } else {
                Text(title)
            }
        }
    }
}

struct AboutView: View {
    static let version =
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    /// Nothing if the signing profile cannot be read.
    let expiry: Date?

    var body: some View {
        List {
            LabeledContent("Version", value: Self.version)
            if let expiry { LabeledContent("Works until", value: Words.dayAndTime(expiry)) }
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SyncView: View {
    let model: SyncModel
    @State private var isChoosing = false

    var body: some View {
        List {
            if model.status.access == .notSetUp {
                Section {
                    Button("Choose Sync Folder") { isChoosing = true }
                } footer: {
                    if model.status.didFail { Text(Words.syncFailed) }
                }
            } else {
                Section {
                    LabeledContent("Sync folder", value: model.status.folderName ?? "")
                    LabeledContent("Last sync", value: Words.lastSync(model.status))
                }
                Section {
                    Button("Sync Now") { model.request() }.disabled(model.isWorking)
                    Button("Change Sync Folder") { isChoosing = true }
                } footer: {
                    VStack(alignment: .leading, spacing: 8) {
                        let lines = Words.syncLines(model.status, isWorking: model.isWorking)
                        ForEach(lines, id: \.self) { Text($0) }
                    }
                }
            }
        }
        .navigationTitle("Sync")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isChoosing) { ChooseSyncFolder(choose: model.choose) }
    }
}

/// Explains what to pick, then opens the folder picker.
struct ChooseSyncFolder: View {
    let choose: (URL) -> Void
    @State private var isPicking = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Choose a folder in iCloud Drive").font(.title2.bold())
                Text(
                    "Create one, such as \"Deck Smash\", or pick the one you already use. Choose "
                        + "the same folder on every device.")
                VStack(spacing: 8) {
                    Button {
                        isPicking = true
                    } label: {
                        Text("Choose Sync Folder").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    Button {
                        dismiss()
                    } label: {
                        Text("Cancel").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .controlSize(.extraLarge)
                .padding(.top)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .padding(.top)
        }
        .presentationDetents(textSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.folder]) { result in
            guard case .success(let folder) = result else { return }
            choose(folder)
            dismiss()
        }
    }
}
