import SwiftUI

struct RootView: View {
    let model: AppModel

    var body: some View {
        switch model.state {
        case .starting:
            ProgressView()
                .task { await model.start() }
        case .ready:
            MainView(model: model)
        case .failed(let problem):
            StartupProblemView(
                problem: problem, tryAgain: { await model.start() },
                startFresh: { await model.startOver() })
        }
    }
}

/// The current screen, with the side menu over it.
struct MainView: View {
    let model: AppModel
    @State private var isMenuOpen = false
    @State private var isSettingOpen = false
    @Environment(\.scenePhase) private var scenePhase

    private var isReadyOpen: Binding<Bool> {
        Binding(get: { model.ready != nil }, set: { if !$0 { model.ready = nil } })
    }

    var body: some View {
        ZStack {
            NavigationStack {
                Group {
                    switch model.screen {
                    case .home:
                        HomeView(model: model)
                            // When Home appears, and when the app comes back to it.
                            .task(id: scenePhase) {
                                if scenePhase == .active { await model.loadDecks() }
                            }
                            .navigationDestination(isPresented: isReadyOpen) {
                                if let ready = model.ready {
                                    ReadyView(model: ready) { model.studyNow() }
                                }
                            }
                    case .importing:
                        ImportView { model.imports.open($0) }
                    case .problems:
                        ProblemsView(problems: model.problems) { await model.checkForProblems() }
                    case .settings:
                        SettingsView(syncing: model.syncing, isDetailOpen: $isSettingOpen)
                    case .study:
                        if let study = model.study {
                            StudyView(model: study) { model.screen = .home }
                        }
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            isMenuOpen = true
                        } label: {
                            Image(.menuButton)
                        }
                        .accessibilityLabel("Menu")
                    }
                }
            }
            // Beside the scrolling of a list, and only from the left edge.
            .simultaneousGesture(
                DragGesture(minimumDistance: 20, coordinateSpace: .global).onEnded {
                    // On Ready and on a screen of Settings, this swipe goes back.
                    let isFromLeft = $0.startLocation.x < 30 && $0.translation.width > 0
                    let hasBack = model.ready != nil || isSettingOpen
                    if !hasBack, isFromLeft, $0.isSwipe { isMenuOpen = true }
                }
            )
            .accessibilityHidden(isMenuOpen)
            .blur(radius: isMenuOpen ? 3 : 0)

            if isMenuOpen {
                SideMenu(screen: model.screen, hasOpenCard: model.hasOpenCard) { screen in
                    if let screen { model.screen = screen }
                    isMenuOpen = false
                }
                .transition(.move(edge: .leading))
            }
        }
        .animation(.snappy, value: isMenuOpen)
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase != .inactive { model.moved(toFront: phase == .active) }
        }
        .onChange(of: isMenuOpen) { model.study?.isMenuOpen = isMenuOpen }
        .fullScreenCover(isPresented: .constant(model.imports.isOpen)) {
            ImportPreviewView(model: model.imports)
        }
    }
}

extension DragGesture.Value {
    /// Long enough, and more sideways than up or down.
    var isSwipe: Bool {
        abs(translation.width) > 60 && abs(translation.width) > 2 * abs(translation.height)
    }
}

struct StartupProblemView: View {
    let problem: StartupProblem
    let tryAgain: () async -> Void
    let startFresh: () async -> Void

    var body: some View {
        ContentUnavailableView {
            Text(title)
        } description: {
            Text(description)
        } actions: {
            switch problem {
            case .damaged: button("Start Fresh", startFresh)
            case .full, .other: button("Try Again", tryAgain)
            case .madeByNewerApp: EmptyView()
            }
        }
    }

    private func button(
        _ title: LocalizedStringKey, _ action: @escaping () async -> Void
    ) -> some View {
        Button(title) { Task { await action() } }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
    }

    private var title: String {
        switch problem {
        case .damaged: "Deck Smash cannot read its data"
        case .madeByNewerApp: "Update Deck Smash on \(Words.thisDevice)"
        case .full, .other: "Deck Smash cannot open its data"
        }
    }

    private var description: String {
        switch problem {
        case .damaged:
            "You can start again with an empty app. The damaged data is kept on "
                + "\(Words.thisDevice)."
        case .madeByNewerApp: "Its data was saved by a newer version."
        case .full: "Free some space on \(Words.thisDevice), then try again."
        case .other: "Try again, or restart \(Words.thisDevice)."
        }
    }
}
