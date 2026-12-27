import SwiftUI

struct StudySyncPanel: View {
    let syncing: SyncModel
    let chooseFolder: () -> Void
    var compact = false

    var body: some View {
        if let status = syncing.studyStatus {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    if status == .syncing {
                        ProgressView().controlSize(.small).accessibilityHidden(true)
                    }
                    Text(status.title).fontWeight(.semibold)
                }
                if !compact {
                    if let detail = status.detail {
                        Text(detail).foregroundStyle(.secondary)
                    }
                    switch status {
                    case .retry:
                        action("Retry") { syncing.request() }
                    case .chooseFolder:
                        action("Choose Sync Folder", chooseFolder)
                    default: EmptyView()
                    }
                }
            }
            .font(compact ? .caption : .subheadline)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(compact ? 6 : 12)
            .background(.fill.tertiary, in: .rect(cornerRadius: 12))
            .accessibilityElement(children: .contain)
        }
    }

    private func action(_ title: LocalizedStringKey, _ perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Text(title).fontWeight(.semibold).frame(minHeight: 44)
        }
        .buttonStyle(.borderless)
    }
}
