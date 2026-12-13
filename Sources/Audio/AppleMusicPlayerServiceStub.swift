import Combine
import Foundation

/// Phase 4 placeholder conforming to `MusicPlayerService` for seamless transition to
/// Apple Music (`MusicKit.ApplicationMusicPlayer`) once MusicKit entitlement & $99 Developer Account are enabled.
/// Intentionally avoids importing `MusicKit` during the unsigned Sideloadly demo phase.
@MainActor
final class AppleMusicPlayerServiceStub: ObservableObject, MusicPlayerService {
    @Published private(set) var tracks: [TrackItem] = []
    @Published private(set) var currentTrackIndex: Int = 0
    @Published private(set) var isPlaying: Bool = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var currentTrackDuration: TimeInterval = 0

    var volume: Float = 0.85
    var onTrackFinished: ((Int) -> Void)?

    func loadAlbum(_ tracks: [TrackItem]) {
        self.tracks = tracks
        self.currentTrackIndex = 0
        self.currentTime = 0
        self.currentTrackDuration = tracks.first?.duration ?? 0
    }

    func updateNowPlayingMetadata(albumTitle: String, coverImageName: String) {
        // MusicKit manages Now Playing metadata automatically via ApplicationMusicPlayer.
    }

    func play(trackAt index: Int, fadeInDuration: TimeInterval) {
        guard tracks.indices.contains(index) else { return }
        currentTrackIndex = index
        currentTrackDuration = tracks[index].duration
        isPlaying = true
        // Phase 4: Replace with `ApplicationMusicPlayer.shared.queue = ...` + `try await play()`.
    }

    func pause() {
        isPlaying = false
    }

    func resume() {
        isPlaying = true
    }

    func fadeOutAndPause(duration: TimeInterval) {
        isPlaying = false
    }

    func stop() {
        isPlaying = false
        currentTime = 0
    }

    func seek(to time: TimeInterval) {
        currentTime = max(0, min(currentTrackDuration, time))
    }
}
