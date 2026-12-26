import SwiftUI

/// Lies over the whole screen. Calls `close` with the chosen screen, or with nothing.
struct SideMenu: View {
    let screen: AppModel.Screen
    let hasOpenCard: Bool
    let hasProblems: Bool
    let close: (AppModel.Screen?) -> Void
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                Text("Deck Smash").font(.headline)
                HStack {
                    Button {
                        close(nil)
                    } label: {
                        Image(systemName: "xmark").frame(width: 32, height: 32)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .accessibilityLabel("Close")
                    Spacer()
                }
            }
            .padding(.horizontal)
            // Beside the buttons that iOS puts in the corner of an iPad's window.
            .containerCornerOffset(.leading, sizeToFit: true)
            // Like the bar of the screen behind, which does not grow further.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)

            ScrollView {
                VStack(spacing: 4) {
                    SideMenuItem(title: "Home", isCurrent: screen == .home) { close(.home) }
                    SideMenuItem(title: "Today", isCurrent: screen == .today) { close(.today) }
                    SideMenuItem(title: "Manage Decks", isCurrent: screen == .manage) {
                        close(.manage)
                    }
                    SideMenuItem(title: "Import", isCurrent: screen == .importing) {
                        close(.importing)
                    }
                    // Last, so that the others never move.
                    if hasOpenCard {
                        SideMenuItem(title: "Study", isCurrent: screen == .study) { close(.study) }
                    }
                }
                .padding()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottomTrailing) {
            HStack(spacing: 12) {
                CornerButton(
                    title: "Problems", image: "exclamationmark.triangle", isMarked: hasProblems
                ) { close(.problems) }
                .accessibilityValue(hasProblems ? "Has problems" : "")
                CornerButton(title: "Settings", image: "gearshape") { close(.settings) }
            }
            .padding()
        }
        // Not a material, because its strong blur hides the screen behind.
        .background(Color(.systemBackground).opacity(reduceTransparency ? 1 : 0.7))
        .contentShape(.rect)
        .simultaneousGesture(
            DragGesture(minimumDistance: 20).onEnded {
                if $0.isSwipe, $0.translation.width < 0 { close(nil) }
            })
    }
}

private struct CornerButton: View {
    let title: LocalizedStringKey
    let image: String
    var isMarked = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: image).font(.title2)
                .overlay(alignment: .topTrailing) {
                    if isMarked {
                        Circle().fill(.red).frame(width: 10, height: 10).offset(x: 3, y: -3)
                    }
                }
                .frame(width: 40, height: 40)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel(title)
    }
}

private struct SideMenuItem: View {
    let title: LocalizedStringKey
    var isCurrent = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.title2)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .padding(.horizontal)
                .background(
                    isCurrent ? AnyShapeStyle(.fill.tertiary) : AnyShapeStyle(.clear),
                    in: .rect(cornerRadius: 12)
                )
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}
