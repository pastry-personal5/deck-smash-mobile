import SwiftUI

/// Throwaway app for P1-M5. See docs/phase-1/milestone-05-iphone-tests-overview.md.
@main
struct ProbeApp: App {
    @State private var log = ProbeLog()
    @State private var clips = ClipPlayer()

    var body: some Scene {
        WindowGroup {
            ProbeView(log: log)
                .task {
                    clips.playAll(log: log)
                    await testSavedFolder(log: log)
                }
        }
    }
}

struct ProbeView: View {
    let log: ProbeLog
    @State private var isPicking = false
    @State private var card = 1
    @State private var showsAnswer = false

    private var side: String { showsAnswer ? "answer" : "question" }

    var body: some View {
        List {
            Section("Card") {
                Text("Card \(card), \(side)").font(.title2)
                Button("Turn over") { showsAnswer.toggle() }
                Button("Next card") {
                    card += 1
                    showsAnswer = false
                }
            }
            Section("AI links") {
                Button("Open ChatGPT") { open("https://chatgpt.com/?q=") }
                Button("Open Claude") { open("https://claude.ai/new?q=") }
            }
            Section("Folder") {
                Button("Pick folder") { isPicking = true }
                Button("Test saved folder again") { Task { await testSavedFolder(log: log) } }
            }
            Section("Results, newest first") {
                ForEach(log.lines.reversed()) { Text($0.text).font(.footnote.monospaced()) }
            }
        }
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.folder]) { result in
            do {
                try saveBookmark(of: result.get())
                log.add("Folder picked, bookmark saved")
                Task { await testSavedFolder(log: log) }
            } catch {
                log.add("Pick FAILED: \(error)")
            }
        }
    }

    private func open(_ base: String) {
        let prompt = """
            Explain "사과 & 배" in simple English.
            한국어 뜻도 써 주세요: 'apple' + "pear" = 100%?
            Last line.
            """
        guard let query = prompt.addingPercentEncoding(withAllowedCharacters: .alphanumerics),
            let url = URL(string: base + query)
        else { return log.add("Link FAILED: not a URL") }
        Task {
            log.add("Opening \(base) from card \(card), \(side)")
            if await UIApplication.shared.open(url, options: [.universalLinksOnly: true]) {
                log.add("Opened in an app")
            } else {
                let opened = await UIApplication.shared.open(url)
                log.add("No app took the link. Browser opened: \(opened)")
            }
        }
    }
}
