import AVFAudio
import Application
import Domain

/// Plays the clips of one card at a time, also when the iPhone is on silent.
@MainActor
final class CardSound: NSObject, AVAudioPlayerDelegate {
    /// On during study. Turning it off gives other apps their sound back.
    var choice: OtherSound? {
        didSet {
            guard choice != oldValue else { return }
            if choice == nil { stop() }
            changeSession()
        }
    }
    /// The clip that is heard now.
    private(set) var file: String?

    private var playing: Task<Void, Never>?
    private var player: AVAudioPlayer?
    private var ended: CheckedContinuation<Void, Never>?
    /// The last change of the audio session. Each waits for the one before.
    private var session: Task<Void, Never>?

    override init() {
        super.init()
        let center = NotificationCenter.default
        center.addObserver(
            self, selector: #selector(interrupted),
            name: AVAudioSession.didBecomeInactiveNotification,
            object: nil)
        center.addObserver(
            self, selector: #selector(routeChanged), name: AVAudioSession.routeChangeNotification,
            object: nil)
    }

    /// Plays these clips in order, in place of any other. Skips what cannot be played.
    func play(_ files: [String], from media: PackageMedia) {
        stop()
        guard choice != nil, !files.isEmpty else { return }
        // A phone call has turned the session off.
        changeSession()
        playing = Task { [session] in
            await session?.value
            for file in files {
                let data = await media.data(file)
                // Stopped while the clip was read.
                if Task.isCancelled { return }
                guard let data, let player = try? AVAudioPlayer(data: data) else { continue }
                await play(player, file: file)
                if Task.isCancelled { return }
            }
        }
    }

    func stop() {
        playing?.cancel()
        playing = nil
        player?.stop()
        end()
    }

    /// Before `canPlay`, which turns the audio session on. By default, that would pause other apps'
    /// sound. The next study sets its own category again.
    static func mixWithOthers() { try? AVAudioSession.sharedInstance().setCategory(.ambient) }

    nonisolated static func canPlay(_ data: Data) -> Bool {
        (try? AVAudioPlayer(data: data))?.prepareToPlay() ?? false
    }

    /// Returns when the clip has ended or was stopped.
    private func play(_ player: AVAudioPlayer, file: String) async {
        player.delegate = self
        guard player.play() else { return }
        self.player = player
        self.file = file
        await withCheckedContinuation { ended = $0 }
    }

    private func end() {
        player = nil
        file = nil
        ended?.resume()
        ended = nil
    }

    private func end(_ id: ObjectIdentifier) {
        // Not for a clip that was replaced in the meantime.
        if let player, ObjectIdentifier(player) == id { end() }
    }

    func waitForSession() async { await session?.value }

    private func changeSession() {
        session = Task { [choice, session] in
            await session?.value
            let audio = AVAudioSession.sharedInstance()
            // If this fails, for example during a call, the card is silent.
            if let choice {
                let options: AVAudioSession.CategoryOptions =
                    switch choice {
                    case .pause: []
                    case .lowerMusic: [.duckOthers, .interruptSpokenAudioAndMixWithOthers]
                    case .lower: [.duckOthers]
                    case .leaveAlone: [.mixWithOthers]
                    }
                try? audio.setCategory(
                    .playback, options: options)
                _ = try? await audio.activate()
            } else {
                _ = try? await audio.deactivate(options: .notifyOthersOnDeactivation)
            }
        }
    }

    // MARK: From iOS, on any thread

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully: Bool) {
        let id = ObjectIdentifier(player)
        Task { @MainActor in end(id) }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: (any Error)?) {
        let id = ObjectIdentifier(player)
        Task { @MainActor in end(id) }
    }

    /// Such as a phone call.
    @objc private nonisolated func interrupted(_ notification: Notification) {
        let context =
            notification.userInfo?[AVAudioSession.deactivationContextKey]
            as? AVAudioSession.DeactivationContext
        // The app's own changes stop the sound themselves.
        guard context?.source != .app else { return }
        Task { @MainActor in stop() }
    }

    /// Without headphones, the speaker must not go on by itself.
    @objc private nonisolated func routeChanged(_ notification: Notification) {
        let reason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
        guard reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue else {
            return
        }
        Task { @MainActor in stop() }
    }
}
