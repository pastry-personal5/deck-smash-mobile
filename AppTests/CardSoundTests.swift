import AVFAudio
import Application
import Domain
import Foundation
import Testing

@testable import DeckSmash

/// The audio session and its interruption notifications are shared by the whole app.
@MainActor @Suite(.serialized) struct CardSoundTests {
    private let sound = CardSound()
    private let media = PackageMedia { name -> Data? in
        switch name {
        case "a", "b": return tone
        case "slow":
            try? await Task.sleep(for: .seconds(0.2))
            return tone
        case "broken": return Data("not a clip".utf8)
        default: return nil
        }
    }

    /// Every clip that is heard until there is silence.
    private func heard() async throws -> [String] {
        var files: [String] = []
        for _ in 0..<500 {
            if let file = sound.file {
                if files.last != file { files.append(file) }
            } else if !files.isEmpty {
                // Between two clips, it is silent for a moment.
                try await Task.sleep(for: .milliseconds(100))
                if sound.file == nil { return files }
            }
            try await Task.sleep(for: .milliseconds(10))
        }
        return files
    }

    private func start(_ files: [String]) async throws {
        sound.play(files, from: media)
        for _ in 0..<500 where sound.file == nil { try await Task.sleep(for: .milliseconds(10)) }
        try #require(sound.file == files.first)
    }

    @Test func followsTheScreenAndTheBackground() async throws {
        let sample = try await SampleDeck()
        let model = AppModel(open: { sample.services }, startFresh: {})
        await model.start()
        model.moved(toFront: true)
        model.open(try #require(model.decks.last))
        model.studyNow()
        let study = try #require(model.study)
        #expect(study.isOnScreen)
        #expect(study.sound.choice == .lowerMusic)
        try await sample.services.changeSetting.change(.otherSound(.lower), at: .now)
        await model.sound.load()
        #expect(study.sound.choice == .lowerMusic)
        model.screen = .settings
        #expect(study.sound.choice == nil)
        #expect(!study.isOnScreen)
        model.screen = .study
        #expect(study.isOnScreen)
        #expect(study.sound.choice == .lower)
        model.moved(toFront: false)
        #expect(!study.isOnScreen)
        model.moved(toFront: true)
        #expect(study.isOnScreen)
        model.screen = .home
        #expect(!study.isOnScreen)
    }

    @Test func choices() async throws {
        let audio = AVAudioSession.sharedInstance()
        CardSound.mixWithOthers()
        let cases: [(OtherSound, AVAudioSession.CategoryOptions)] = [
            (.lowerMusic, [.duckOthers, .interruptSpokenAudioAndMixWithOthers]), (.pause, []),
            (.lower, [.duckOthers]), (.leaveAlone, [.mixWithOthers]),
        ]
        for (choice, options) in cases {
            sound.choice = choice
            await sound.waitForSession()
            #expect(audio.category == .playback)
            #expect(
                audio.categoryOptions.subtracting(.mixWithOthers)
                    == options.subtracting(.mixWithOthers))
            #expect(audio.categoryOptions.isSuperset(of: options))
            sound.choice = nil
            await sound.waitForSession()
        }
    }

    @Test func playsInOrderAndSkipsWhatItCannot() async throws {
        sound.choice = .lowerMusic
        defer { sound.choice = nil }
        sound.play(["a", "broken", "gone", "b"], from: media)
        #expect(try await heard() == ["a", "b"])
        #expect(CardSound.canPlay(tone) && !CardSound.canPlay(Data("not a clip".utf8)))
    }

    @Test func stops() async throws {
        sound.choice = .lowerMusic
        defer { sound.choice = nil }
        try await start(["a", "b"])
        sound.stop()
        #expect(sound.file == nil)
        // Another clip takes its place.
        try await start(["a", "a"])
        try await start(["b"])
        sound.choice = nil
        #expect(sound.file == nil)
        // Off, nothing plays.
        sound.play(["a"], from: media)
        try await Task.sleep(for: .milliseconds(300))
        #expect(sound.file == nil)
    }

    @Test func aClipThatIsStillReadDoesNotStart() async throws {
        sound.choice = .lowerMusic
        defer { sound.choice = nil }
        sound.play(["slow"], from: media)
        try await Task.sleep(for: .milliseconds(50))
        sound.stop()
        for _ in 0..<50 {
            #expect(sound.file == nil)
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    @Test func stopsForCallsAndUnpluggedHeadphones() async throws {
        sound.choice = .lowerMusic
        defer { sound.choice = nil }
        let unplugged = AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue
        for (name, info) in [
            (AVAudioSession.didBecomeInactiveNotification, [:]),
            (
                AVAudioSession.routeChangeNotification,
                [AVAudioSessionRouteChangeReasonKey: unplugged]
            ),
        ] {
            try await start(["a", "b"])
            NotificationCenter.default.post(name: name, object: nil, userInfo: info)
            try await Task.sleep(for: .milliseconds(20))
            #expect(sound.file == nil)
            // Not even the next clip.
            try await Task.sleep(for: .milliseconds(300))
            #expect(sound.file == nil)
        }
    }

    private func firstAudibleCard(
        _ sample: SampleDeck, menuOpen: Bool = false
    ) async throws -> StudyModel {
        let model = StudyModel(
            session: sample.services.study("Card features::1 Supported"), pause: .zero,
            onFailure: { Issue.record($0) })
        model.isOnScreen = true
        model.isMenuOpen = menuOpen
        await model.start()
        await model.finishRendering()
        for _ in 0..<31 {
            if model.side?.sounds.isEmpty == false { return model }
            if model.done != nil { break }
            model.showAnswer()
            await model.finishRendering()
            await model.grade(.easy)
            await model.finishRendering()
        }
        model.isOnScreen = false
        throw CocoaError(.fileReadCorruptFile)
    }

    /// Waits for a clip, or for the time in which it would have started.
    private func heard(_ model: StudyModel) async throws -> String? {
        for _ in 0..<50 where model.sound.file == nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        return model.sound.file
    }

    @Test func soundOfACard() async throws {
        let sample = try await SampleDeck()
        let model = try await firstAudibleCard(sample)
        defer { model.isOnScreen = false }
        let clip = try #require(model.side?.sounds.first?.file)
        #expect(try await heard(model) == clip)

        // A new look makes the page again, but no sound.
        model.sound.stop()
        model.look = CardLook(isDark: true)
        await model.finishRendering()
        #expect(try await heard(model) == nil)

        // The answer plays only its own clips.
        model.showAnswer()
        #expect(model.sound.file == nil)
        await model.finishRendering()
        #expect(try await heard(model) == model.side?.sounds.first { !$0.isRepeated }?.file)

        // Leaving stops the sound, and coming back does not start it.
        let card = model.card?.id
        model.isOnScreen = false
        #expect(model.sound.file == nil)
        model.isOnScreen = true
        #expect(try await heard(model) == nil)
        #expect(model.card?.id == card && model.kind == .answer)
    }

    @Test func aDeckWithAutoplayOffStaysSilent() async throws {
        let sample = try await SampleDeck(named: "card-features-silent")
        let model = try await firstAudibleCard(sample)
        defer { model.isOnScreen = false }
        #expect(model.card?.autoplay == false)
        let clip = try #require(model.side?.sounds.first?.file)
        let media = try #require(model.card?.media)
        let data = try #require(await media.data(clip))
        #expect(CardSound.canPlay(data))
        #expect(try await heard(model) == nil)
        model.showAnswer()
        await model.finishRendering()
        #expect(model.kind == .answer)
        #expect(try await heard(model) == nil)
    }

    @Test func menuKeepsTheNextCardSilent() async throws {
        let sample = try await SampleDeck()
        let model = try await firstAudibleCard(sample, menuOpen: true)
        defer { model.isOnScreen = false }
        try #require(model.side?.sounds.isEmpty == false)
        #expect(try await heard(model) == nil)
    }

    @Test func checksForProblems() async throws {
        let sample = try await SampleDeck()
        let model = AppModel(open: { sample.services }, startFresh: {})
        await model.start()
        #expect(model.problems == nil)
        model.screen = .problems
        #expect(model.problems == nil && model.lastCheck == nil && !model.hasProblems())
        await model.checkForProblems()
        let problems = try #require(model.problems)
        let time = try #require(model.lastCheck)
        #expect(!problems.isEmpty && model.hasProblems())
        // The user leaves during the next check.
        let next = Task { await model.checkForProblems() }
        next.cancel()
        await next.value
        #expect(model.problems == problems && model.lastCheck == time)
    }
}

/// Half a second of silence, as a WAV file.
private let tone: Data = {
    let samples = 4_000
    var data = Data("RIFF".utf8)
    func add(_ value: UInt32) {
        withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
    }
    add(UInt32(36 + samples))
    data.append(Data("WAVEfmt ".utf8))
    add(16)
    // One channel of plain samples.
    add(1 | 1 << 16)
    add(8_000)
    add(8_000)
    // One byte for each sample.
    add(1 | 8 << 16)
    data.append(Data("data".utf8))
    add(UInt32(samples))
    data.append(Data(repeating: 128, count: samples))
    return data
}()
