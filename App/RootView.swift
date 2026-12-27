import SwiftUI

struct RootView: View {
    let model: AppModel
    @AppStorage(Appearance.key) private var appearance = Appearance.auto

    var body: some View {
        content.preferredColorScheme(appearance.colorScheme)
    }

    @ViewBuilder private var content: some View {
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

/// The current screen, with the side menu over it. In a wide window, the list is beside the card.
struct MainView: View {
    @Bindable var model: AppModel
    @State private var isMenuOpen = false
    @State private var isSettingOpen = false
    @State private var isChoosingFolder = false
    @State private var isListHidden = false
    /// The last swipe, and whether the list was hidden when it began.
    @State private var swipe: (start: CGPoint, isListHidden: Bool)?
    /// Not known before the first layout.
    @State private var windowWidth = CGFloat.infinity
    /// The layout to keep in the background, where iOS can try other sizes.
    @State private var frozenIsWide: Bool?
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.scenePhase) private var scenePhase

    private static let listWidth: CGFloat = 375
    private static let leastCardWidth: CGFloat = 320

    private var isWide: Bool {
        frozenIsWide
            ?? (sizeClass == .regular && windowWidth >= Self.listWidth + Self.leastCardWidth)
    }
    private var isSplit: Bool { isWide && (model.screen == .home || model.screen == .study) }

    private var isReadyOpen: Binding<Bool> {
        Binding(get: { model.ready != nil }, set: { if !$0 { model.leaveReady() } })
    }

    private var columns: Binding<NavigationSplitViewVisibility> {
        Binding(
            get: { isListHidden ? .detailOnly : .all },
            // Only our own button hides it. iOS says so too while it builds or resizes this view.
            set: { if $0 != .detailOnly { isListHidden = false } })
    }

    private var hasGradeFailed: Binding<Bool> {
        Binding(
            get: { model.screen == .study && model.study?.hasGradeFailed == true },
            set: { model.study?.hasGradeFailed = $0 })
    }

    var body: some View {
        ZStack {
            Group {
                if isSplit { split } else { stack }
            }
            // The old layout must be gone at once, because it has the card's page.
            .transaction(value: isSplit) { $0.animation = nil }
            // Beside the scrolling of a list, and only from the left edge.
            .simultaneousGesture(
                DragGesture(minimumDistance: 20, coordinateSpace: .global)
                    .onChanged {
                        if swipe?.start != $0.startLocation {
                            swipe = ($0.startLocation, isListHidden)
                        }
                    }
                    .onEnded(endSwipe)
            )
            .accessibilityHidden(isMenuOpen)
            .blur(radius: isMenuOpen ? 3 : 0)

            if isMenuOpen {
                SideMenu(
                    screen: isSplit ? .home : model.screen,
                    hasOpenCard: model.hasOpenCard && !isWide,
                    hasProblems: model.hasProblems()
                ) { screen in
                    if let screen {
                        if screen == .home { model.goHome() } else { model.screen = screen }
                    }
                    isMenuOpen = false
                }
                .transition(.move(edge: .leading))
            }
        }
        .animation(.snappy, value: isMenuOpen)
        .onGeometryChange(for: CGFloat.self) {
            $0.size.width
        } action: {
            windowWidth = $0
        }
        .onChange(of: isWide, initial: true) { model.isWide = isWide }
        .onChange(of: scenePhase, initial: true) { _, phase in
            frozenIsWide = phase == .background ? isWide : nil
            if phase != .inactive { model.moved(toFront: phase == .active) }
        }
        .onChange(of: isMenuOpen) { model.study?.isMenuOpen = isMenuOpen }
        // Also after the done screen and an import, where the list can be hidden with nothing open.
        .onChange(
            of: [
                model.ready?.isDeckDeleted == false || model.hasOpenCard, model.openDeck != nil,
                model.imports.isOpen,
            ]
        ) {
            if !$1[0] { isListHidden = false }
        }
        // Here, so that both stay when the layout changes.
        .sheet(isPresented: $isChoosingFolder) {
            ChooseSyncFolder(choose: model.syncing.choose)
        }
        .alert("Your grade was not saved.", isPresented: hasGradeFailed) {
        } message: {
            Text(
                "Deck Smash could not save to \(Words.thisDevice). Free some space, then grade "
                    + "the card again.")
        }
        .modifier(ManageAlerts(model: model))
        .fullScreenCover(isPresented: .constant(model.imports.isOpen)) {
            ImportPreviewView(model: model.imports)
        }
    }

    private func endSwipe(_ value: DragGesture.Value) {
        let wasListHidden = swipe?.isListHidden ?? isListHidden
        swipe = nil
        // On Ready in a narrow window, on a screen of Settings and on Deck Details, this swipe goes
        // back. Beside Cancel, it does nothing.
        let isManaging = model.manage.openDeck != nil || model.manage.selection != nil
        let hasBack =
            isSettingOpen || isManaging || (!isWide && model.screen == .home && model.ready != nil)
        guard !hasBack, value.startLocation.x < 30, value.translation.width > 0, value.isSwipe
        else { return }
        // iOS may have shown the list during this swipe.
        if isSplit, wasListHidden {
            withAnimation { isListHidden = false }
        } else {
            isMenuOpen = true
        }
    }

    private var split: some View {
        NavigationSplitView(columnVisibility: columns) {
            home(openDeck: model.openDeck)
                // Solid colours as on the iPhone, instead of those for a column of glass.
                .environment(\.backgroundMaterial, nil)
                .toolbar { menuButton }
                .toolbar(removing: .sidebarToggle)
                // Both sides have the same colour.
                .overlay(alignment: .trailing) { HStack { Divider() }.ignoresSafeArea() }
                // Last, or iOS ignores it.
                .navigationSplitViewColumnWidth(Self.listWidth)
        } detail: {
            NavigationStack {
                beside
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        if isListHidden { menuButton }
                        listButton
                    }
            }
            // Without a minimum, iOS puts the list over the card in portrait.
            .navigationSplitViewColumnWidth(
                min: Self.leastCardWidth, ideal: Self.leastCardWidth)
        }
        .navigationSplitViewStyle(.balanced)
    }

    /// The right side.
    @ViewBuilder private var beside: some View {
        if model.screen == .study, let study = model.study {
            studyView(study, goHome: nil)
        } else if let ready = model.ready {
            readyView(ready, goHome: nil)
        } else {
            // Empty while the first decks are still coming.
            Text(
                Words.besideTheList(
                    hasDecks: !model.decks.isEmpty, waiting: model.syncing.status.waiting) ?? ""
            )
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding()
        }
    }

    private var stack: some View {
        NavigationStack {
            Group {
                switch model.screen {
                case .home:
                    home(openDeck: nil)
                        .navigationDestination(isPresented: isReadyOpen) {
                            if let ready = model.ready {
                                readyView(ready, goHome: model.leaveReady)
                            }
                        }
                case .today: TodayView(model: model)
                case .manage:
                    ManageDecksView(
                        model: model.manage, status: model.syncing.status,
                        importDecks: { model.screen = .importing },
                        importFiles: { model.imports.open($0) })
                case .importing:
                    ImportView { model.imports.open($0) }
                case .problems:
                    ProblemsView(
                        expiry: model.expiring(), problems: model.problems,
                        lastCheck: model.lastCheck
                    ) { await model.checkForProblems() }
                case .settings:
                    SettingsView(
                        newCards: model.newCards, askAI: model.askAI, sound: model.sound,
                        syncing: model.syncing, reminder: model.reminder, expiry: model.expiry,
                        isDetailOpen: $isSettingOpen)
                case .study:
                    if let study = model.study {
                        studyView(study, goHome: model.goHome)
                    }
                }
            }
            .toolbar {
                if model.manage.selection != nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { model.manage.cancelSelecting() }
                    }
                } else {
                    menuButton
                }
            }
        }
    }

    private func home(openDeck: String?) -> some View {
        HomeView(model: model, openDeck: openDeck) { isChoosingFolder = true }
            // When Home appears, and when the app comes back to it.
            .task(id: scenePhase) {
                if scenePhase == .active { await model.loadDecks() }
            }
    }

    private func readyView(_ ready: ReadyModel, goHome: (() -> Void)?) -> some View {
        ReadyView(
            model: ready, syncing: model.syncing, chooseFolder: chooseFolder, goHome: goHome,
            study: model.studyNow
        )
        // Another deck beside the list is a new screen, which loads its numbers.
        .id(ObjectIdentifier(ready))
    }

    private func studyView(_ study: StudyModel, goHome: (() -> Void)?) -> some View {
        StudyView(model: study, syncing: model.syncing, chooseFolder: chooseFolder, goHome: goHome)
    }

    private func chooseFolder() { isChoosingFolder = true }

    private var menuButton: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                isMenuOpen = true
            } label: {
                Image(.menuButton)
            }
            .accessibilityLabel("Menu")
        }
    }

    private var listButton: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                withAnimation { isListHidden.toggle() }
            } label: {
                Image(systemName: "sidebar.leading")
            }
            .accessibilityLabel(isListHidden ? "Show List" : "Hide List")
        }
    }
}

/// The question before deleting, and what could not be saved. Over every screen, because the one
/// that asked can be closed by then.
private struct ManageAlerts: ViewModifier {
    @Bindable var model: AppModel

    func body(content: Content) -> some View {
        let words = model.manage.question.map {
            Words.deleteQuestion($0, hasSyncFolder: model.syncing.status.access != .notSetUp)
        }
        content
            .alert(
                words?.title ?? "",
                isPresented: Binding(
                    get: { model.manage.question != nil },
                    set: { if !$0 { model.manage.question = nil } }),
                presenting: model.manage.question
            ) { question in
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    Task { await model.manage.delete(question) }
                }
            } message: { _ in
                Text(words?.text ?? "")
            }
            .alert(
                model.unsaved == .deletion
                    ? "Nothing was deleted." : "The setting was not changed.",
                isPresented: Binding(
                    get: { model.unsaved != nil }, set: { if !$0 { model.unsaved = nil } })
            ) {
                Button("OK") {}
            } message: {
                Text(
                    "Deck Smash could not save to \(Words.thisDevice). Free some space, then try "
                        + "again.")
            }
    }
}

extension View {
    /// Lines that are easy to read, in the middle of a wide window.
    func readableWidth() -> some View {
        frame(maxWidth: 700).frame(maxWidth: .infinity)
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
