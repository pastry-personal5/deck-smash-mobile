import Domain
import SwiftUI
import WebKit

/// One card after another: the question, then its answer. The done screen follows the last one.
struct StudyView: View {
    let model: StudyModel
    let goHome: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    /// 1 at the normal iOS text size.
    @ScaledMetric(relativeTo: .body) private var textScale = 1.0

    private var look: CardLook {
        CardLook(isDark: colorScheme == .dark, textScale: textScale)
    }

    var body: some View {
        Group {
            if model.isDone {
                DoneView(cards: model.cardsShown, goHome: goHome)
            } else {
                card
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        // In the background, iOS tries light and dark mode for its pictures of the app. Following
        // it would load the card again, which scrolls it back and closes its hints.
        .onChange(of: scenePhase == .background ? nil : look, initial: true) { _, look in
            if let look { model.look = look }
        }
        .task {
            model.openLink = { openURL($0) }
            await model.start()
        }
    }

    private var card: some View {
        VStack(spacing: 0) {
            if let warning = Words.warning(for: model.side, missing: model.missing) {
                CardWarning(warning: warning)
            }
            if let page = model.page?.page {
                CardView(page: page, isDark: model.side?.isDark ?? look.isDark)
            } else {
                Color.clear
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                if model.kind == .question, let numbers = model.card?.numbers {
                    NumbersSum(numbers: numbers)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        // A long card scrolls behind them.
                        .background(.background, in: .capsule)
                }
                StudyButton(title: model.kind == .question ? "Show Answer" : "Next Card") {
                    if model.kind == .question {
                        model.showAnswer()
                    } else {
                        Task { await model.next() }
                    }
                }
                .disabled(model.side == nil)
            }
        }
    }
}

private struct DoneView: View {
    let cards: Int
    let goHome: () -> Void
    @State private var isReady = false

    var body: some View {
        ContentUnavailableView {
            Text("This deck is done")
        } description: {
            Text("\(Words.count(cards, "card")) shown")
        }
        .safeAreaInset(edge: .bottom) {
            StudyButton(title: "Go Back Home") { if isReady { goHome() } }
        }
        .task {
            // It sits where Next Card was, so a double tap would skip this screen.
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
            // The page's own colour, so that nothing flashes between two cards.
            .background(isDark ? .black : .white)
            .environment(\.colorScheme, isDark ? .dark : .light)
    }
}

private struct StudyButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.glassProminent)
        .padding(.horizontal)
        .padding(.bottom, 8)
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
