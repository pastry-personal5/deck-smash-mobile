import SwiftUI

struct ReminderView: View {
    let model: ReminderModel
    @Environment(\.openURL) private var openURL

    private var isOn: Binding<Bool> {
        Binding(get: { model.isOn }, set: { new in Task { await model.turn(on: new) } })
    }

    private var time: Binding<Date> {
        Binding(
            get: { ReminderModel.date(minutes: model.minutes) },
            set: {
                let seconds = $0.timeIntervalSince(ReminderModel.date(minutes: 0))
                // The picker can keep the day but change the date around midnight.
                model.choose(minutes: (Int(seconds / 60) % 1_440 + 1_440) % 1_440)
            })
    }

    var body: some View {
        List {
            Section {
                Toggle("Daily reminder", isOn: isOn)
                DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
                    .environment(\.timeZone, .gmt)
            } footer: {
                Text("Only on \(Words.thisDevice).")
            }
            if model.needsPermission {
                Section {
                    Text("Notifications are off for Deck Smash.")
                    Button("Open \(UIDevice.current.model) Settings") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                            openURL(url)
                        }
                    }
                }
            }
        }
        .navigationTitle("Reminder")
        .navigationBarTitleDisplayMode(.inline)
    }
}
