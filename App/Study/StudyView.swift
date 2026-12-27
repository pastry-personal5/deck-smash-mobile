import Domain
import SwiftUI
import UIKit
import WebKit

/// One card after another: the question, then its answer. The done screen follows the last one.
struct StudyView: View {
    let model: StudyModel
    let syncing: SyncModel
    let chooseFolder: () -> Void
    /// Nothing beside the list.
    let goHome: (() -> Void)?
    @State private var id = UUID()
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    /// 1 at the normal iOS text size.
    @ScaledMetric(relativeTo: .body) private var textScale = 1.0

    @AppStorage(AnswerSize.key) private var answerSize = AnswerSize.initial

    private var look: CardLook {
        CardLook(isDark: colorScheme == .dark, textScale: textScale, answerSize: answerSize)
    }

    var body: some View {
        Group {
            if model.isDone {
                EndView(
                    title: "This deck is done for today",
                    text: model.done.map { Words.doneLines(for: $0).joined(separator: "\n") },
                    goHome: goHome,
                    syncPanel: StudySyncPanel(syncing: syncing, chooseFolder: chooseFolder))
            } else if model.isDeckDeleted {
                DeletedView(goHome: goHome)
            } else {
                card
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if model.askWord != nil, !TemplateFiles.bundled.isEmpty {
                ToolbarItem(placement: .topBarTrailing) { askAI }
            }
        }
        // In the background, iOS tries light and dark mode for its pictures of the app. Following
        // it would load the card again, which scrolls it back and closes its hints.
        .onChange(of: scenePhase == .background ? nil : look, initial: true) { _, look in
            if let look { model.look = look }
        }
        .task {
            model.openLink = { openURL($0) }
            await model.start()
        }
        // When the width of the window changes, two of these views exist for a moment.
        .onChange(of: model.pageHolder, initial: true) { model.takePage(id) }
        .onDisappear { model.leavePage(id) }
    }

    private var askAI: some View {
        Menu("Ask AI") {
            ForEach(TemplateFiles.bundled) { template in
                Button(template.name) {
                    Task {
                        await model.ask(template, copy: { UIPasteboard.general.string = $0 })
                    }
                }
            }
        }
    }

    private var card: some View {
        VStack(spacing: 0) {
            if model.didCopyPrompt {
                CardWarning(warning: .init(lines: [Words.promptCopied], names: []))
                    .accessibilityAddTraits(.updatesFrequently)
            }
            if let warning = Words.warning(for: model.side, missing: model.missing) {
                CardWarning(warning: warning)
            }
            let isDark = model.side?.isDark ?? look.isDark
            Group {
                if model.pageHolder == id, let page = model.page?.page {
                    CardView(page: page, isDark: isDark).readableWidth()
                } else {
                    Color.clear
                }
            }
            // The page's own colour, so that nothing flashes between two cards.
            .background(isDark ? .black : .white)
            // Below the card, not over it, so that a long card never scrolls behind them.
            VStack(spacing: 8) {
                StudySyncPanel(syncing: syncing, chooseFolder: chooseFolder, compact: true)
                if model.kind == .question, let numbers = model.card?.numbers {
                    NumbersSum(numbers: numbers)
                }
                if model.kind == .question {
                    StudyButton(title: "Show Answer") { model.showAnswer() }
                } else {
                    GradeButtons { grade in Task { await model.grade(grade) } }
                }
            }
            .disabled(model.side == nil)
            .padding(.horizontal)
            .padding(.vertical, 8)
            .readableWidth()
        }
    }
}

/// Instead of a card or Ready, after another device deleted the deck.
struct DeletedView: View {
    let goHome: (() -> Void)?

    var body: some View {
        EndView(
            title: "This deck was deleted",
            text: "It was deleted on another device. Your progress is kept, and importing the deck "
                + "again brings it back.", goHome: goHome)
    }
}

/// The done screen and the deleted screen.
private struct EndView: View {
    let title: LocalizedStringKey
    let text: String?
    /// Nothing beside the list.
    let goHome: (() -> Void)?
    var syncPanel: StudySyncPanel?
    @State private var isReady = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 16) {
                    Text(title).font(.title2.bold())
                    if let syncPanel { syncPanel }
                    if let text { Text(text).foregroundStyle(.secondary) }
                }
                .multilineTextAlignment(.center)
                .padding()
                .readableWidth()
            }
            // Center short content while keeping long content readable from the top.
            .defaultScrollAnchor(.center, for: .alignment)
            .defaultScrollAnchor(.top, for: .sizeChanges)
            if let goHome {
                StudyButton(title: "Go Back Home") { if isReady { goHome() } }
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 8)
            }
        }
        .task {
            // It sits where the grades were, so a double tap would skip this screen.
            try? await Task.sleep(for: .seconds(0.3))
            isReady = true
        }
    }
}

private struct CardView: View {
    let page: WebPage
    let isDark: Bool

    var body: some View {
        WebView(page)
            .webViewTextSelection(.enabled)
            .webViewMagnificationGestures(.disabled)
            .webViewLinkPreviews(.disabled)
            .webViewBackForwardNavigationGestures(.disabled)
            .webViewElementFullscreenBehavior(.disabled)
            .webViewContentBackground(.hidden)
            .environment(\.colorScheme, isDark ? .dark : .light)
    }
}

/// In two rows at the accessibility sizes, where four names do not fit beside each other.
private struct GradeButtons: View {
    let grade: (Grade) -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let columns = Array(
            repeating: GridItem(spacing: 8), count: textSize.isAccessibilitySize ? 2 : 4)
        LazyVGrid(columns: columns, spacing: 8) {
            StudyButton(title: "Again", isProminent: false) { grade(.again) }
            StudyButton(title: "Hard", isProminent: false) { grade(.hard) }
            StudyButton(title: "Good", isProminent: false) { grade(.good) }
            StudyButton(title: "Easy", isProminent: false) { grade(.easy) }
        }
    }
}

/// A large button at the bottom of the screen.
struct StudyButton: View {
    let title: String
    /// Blue. The grades are not, because none of them is the suggested choice.
    var isProminent = true
    let action: () -> Void

    var body: some View {
        let button = Button(action: action) {
            Text(title)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        if isProminent {
            button.buttonStyle(.glassProminent)
        } else {
            button.buttonStyle(.glass)
        }
    }
}

/// One line that says what is missing. Tapping it shows the names.
private struct CardWarning: View {
    let warning: Words.Warning
    @State private var isOpen = false

    var body: some View {
        Group {
            // Not a disabled button, which would be dimmed and hard to read.
            if warning.names.isEmpty {
                text
            } else {
                Button {
                    isOpen.toggle()
                } label: {
                    text.contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .background(.fill.quaternary)
        // Closed again for the next card.
        .id(warning)
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(warning.lines, id: \.self) { Text($0) }
            if isOpen {
                ForEach(warning.names, id: \.self) { Text($0).foregroundStyle(.secondary) }
            }
        }
        .font(.footnote)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .padding(.horizontal)
    }
}
