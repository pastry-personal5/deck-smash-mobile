import AVFAudio

/// Plays the clips from memory, one after another, like the architecture plans for cards.
@MainActor
final class ClipPlayer: NSObject, AVAudioPlayerDelegate {
    private var waiting = ["clip1", "clip2"]
    private var player: AVAudioPlayer?
    private var log: ProbeLog?

    func playAll(log: ProbeLog) {
        self.log = log
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback)
            try session.setActive(true)
            let outputs = session.currentRoute.outputs.map(\.portName)
            log.add("Audio session active, output: \(outputs), volume: \(session.outputVolume)")
            playNext()
        } catch {
            log.add("Audio session FAILED: \(error)")
        }
    }

    private func playNext() {
        guard !waiting.isEmpty else {
            log?.add("All clips finished")
            return
        }
        let name = waiting.removeFirst()
        do {
            guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else {
                throw CocoaError(.fileNoSuchFile)
            }
            let player = try AVAudioPlayer(data: Data(contentsOf: url))
            player.delegate = self
            self.player = player
            let started = player.play()
            log?.add("\(name) started: \(started)")
        } catch {
            log?.add("\(name) FAILED: \(error)")
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully: Bool) {
        Task { @MainActor in
            log?.add("Clip finished, successfully: \(successfully)")
            playNext()
        }
    }
}
