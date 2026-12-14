import AVFoundation
import Combine
import Foundation
import MediaPlayer
import UIKit

/// Demo-stage local audio playback service reading real track durations from bundled audio assets
/// and syncing Lock Screen / Control Center metadata via `MPNowPlayingInfoCenter`.
@MainActor
final class LocalAudioPlayerService: NSObject, MusicPlayerService, AVAudioPlayerDelegate {
    @Published private(set) var tracks: [TrackItem] = []
    @Published private(set) var currentTrackIndex: Int = 0
    @Published private(set) var isPlaying: Bool = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var currentTrackDuration: TimeInterval = 0

    var volume: Float = 0.85 {
        didSet {
            let clamped = max(0, min(1, volume))
            if isPlaying {
                player?.setVolume(clamped, fadeDuration: 0.08)
            }
        }
    }

    var onTrackFinished: ((Int) -> Void)?
    var onRemoteCommandNext: (() -> Void)?
    var onRemoteCommandPrevious: (() -> Void)?
    var onRemoteCommandToggle: (() -> Void)?

    private var player: AVAudioPlayer?
    nonisolated(unsafe) private var progressTimer: Timer?
    private var fadePauseWorkItem: DispatchWorkItem?
    private var albumTitle: String = ""
    private var coverImageName: String = ""

    override init() {
        super.init()
        configureRemoteCommands()
    }

    deinit {
        progressTimer?.invalidate()
    }

    func loadAlbum(_ incomingTracks: [TrackItem]) {
        stop()
        // Measure true file durations using AVAudioFile so concentric vinyl rings match real audio lengths.
        let measured = incomingTracks.map { item -> TrackItem in
            guard let fileName = item.fileName,
                  let url = AudioSessionManager.resourceURL(
                    named: fileName,
                    ext: item.fileExtension,
                    subdirectory: "Audio"
                  ) else {
                return item
            }
            do {
                let audioFile = try AVAudioFile(forReading: url)
                let seconds = Double(audioFile.length) / audioFile.fileFormat.sampleRate
                return item.withDuration(seconds)
            } catch {
                return item
            }
        }
        tracks = measured
        currentTrackIndex = 0
        currentTime = 0
        currentTrackDuration = measured.first?.duration ?? 0
    }

    func updateNowPlayingMetadata(albumTitle: String, coverImageName: String) {
        self.albumTitle = albumTitle
        self.coverImageName = coverImageName
        publishNowPlayingInfo()
    }

    func play(trackAt index: Int, fadeInDuration: TimeInterval) {
        guard tracks.indices.contains(index) else { return }
        fadePauseWorkItem?.cancel()
        fadePauseWorkItem = nil

        AudioSessionManager.shared.configure()
        AudioSessionManager.shared.reactivateIfNeeded()

        let item = tracks[index]
        currentTrackIndex = index
        currentTime = 0
        currentTrackDuration = item.duration

        guard let fileName = item.fileName,
              let url = AudioSessionManager.resourceURL(
                named: fileName,
                ext: item.fileExtension,
                subdirectory: "Audio"
              ) else {
            isPlaying = false
            return
        }

        do {
            player?.stop()
            let newPlayer = try AVAudioPlayer(contentsOf: url)
            newPlayer.delegate = self
            newPlayer.prepareToPlay()
            currentTrackDuration = max(1.0, newPlayer.duration)

            if fadeInDuration > 0.02 {
                newPlayer.volume = 0.0
                newPlayer.play()
                newPlayer.setVolume(volume, fadeDuration: fadeInDuration)
            } else {
                newPlayer.volume = volume
                newPlayer.play()
            }

            player = newPlayer
            isPlaying = true
            startProgressTimer()
            publishNowPlayingInfo()
        } catch {
            print("[LocalAudioPlayerService] Failed to play \(fileName): \(error)")
            isPlaying = false
        }
    }

    func pause() {
        fadePauseWorkItem?.cancel()
        fadePauseWorkItem = nil
        player?.pause()
        isPlaying = false
        currentTime = player?.currentTime ?? currentTime
        stopProgressTimer()
        publishNowPlayingInfo()
    }

    func resume() {
        fadePauseWorkItem?.cancel()
        fadePauseWorkItem = nil
        guard let player else {
            play(trackAt: currentTrackIndex)
            return
        }
        AudioSessionManager.shared.reactivateIfNeeded()
        player.volume = volume
        player.play()
        isPlaying = true
        startProgressTimer()
        publishNowPlayingInfo()
    }

    func fadeOutAndPause(duration: TimeInterval) {
        fadePauseWorkItem?.cancel()
        guard let player, player.isPlaying else {
            pause()
            return
        }
        let fade = max(0.05, duration)
        player.setVolume(0.0, fadeDuration: fade)
        isPlaying = false
        stopProgressTimer()

        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.player?.pause()
            self.currentTime = self.player?.currentTime ?? self.currentTime
            self.publishNowPlayingInfo()
        }
        fadePauseWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + fade, execute: work)
    }

    func stop() {
        fadePauseWorkItem?.cancel()
        fadePauseWorkItem = nil
        player?.stop()
        player = nil
        isPlaying = false
        currentTime = 0
        stopProgressTimer()
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    func seek(to time: TimeInterval) {
        guard let player else { return }
        let clamped = max(0, min(player.duration, time))
        player.currentTime = clamped
        currentTime = clamped
        publishNowPlayingInfo()
    }

    // MARK: - AVAudioPlayerDelegate

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor [weak self] in
            guard let self, flag else { return }
            self.isPlaying = false
            self.stopProgressTimer()
            self.currentTime = self.currentTrackDuration
            self.publishNowPlayingInfo()
            self.onTrackFinished?(self.currentTrackIndex)
        }
    }

    // MARK: - Progress & Now Playing

    private func startProgressTimer() {
        stopProgressTimer()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, let player = self.player, self.isPlaying else { return }
                self.currentTime = player.currentTime
            }
        }
    }

    private func stopProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    private func publishNowPlayingInfo() {
        guard tracks.indices.contains(currentTrackIndex) else { return }
        let track = tracks[currentTrackIndex]
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: albumTitle,
            MPMediaItemPropertyPlaybackDuration: currentTrackDuration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]

        if !coverImageName.isEmpty,
           let url = AudioSessionManager.resourceURL(named: coverImageName, ext: "png", subdirectory: "Covers"),
           let image = UIImage(contentsOfFile: url.path) {
            let artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
            info[MPMediaItemPropertyArtwork] = artwork
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.isEnabled = true
        center.pauseCommand.isEnabled = true
        center.togglePlayPauseCommand.isEnabled = true
        center.nextTrackCommand.isEnabled = true
        center.previousTrackCommand.isEnabled = true

        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.resume()
            }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.pause()
            }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.onRemoteCommandToggle?()
            }
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.onRemoteCommandNext?()
            }
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.onRemoteCommandPrevious?()
            }
            return .success
        }
    }
}
