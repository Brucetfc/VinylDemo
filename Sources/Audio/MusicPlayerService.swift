import Combine
import Foundation

/// Unified playback abstraction decoupling all SwiftUI views and turntable state machines
/// from underlying audio backends (Demo `LocalAudioPlayerService` -> Phase 4 `AppleMusicPlayerService`).
@MainActor
protocol MusicPlayerService: AnyObject, ObservableObject {
    var tracks: [TrackItem] { get }
    var currentTrackIndex: Int { get }
    var isPlaying: Bool { get }
    var currentTime: TimeInterval { get }
    var currentTrackDuration: TimeInterval { get }
    var volume: Float { get set }
    var onTrackFinished: ((Int) -> Void)? { get set }

    func loadAlbum(_ tracks: [TrackItem])
    func updateNowPlayingMetadata(albumTitle: String, coverImageName: String)
    func play(trackAt index: Int)
    func play(trackAt index: Int, fadeInDuration: TimeInterval)
    func pause()
    func resume()
    func fadeOutAndPause(duration: TimeInterval)
    func stop()
    func seek(to time: TimeInterval)
}

extension MusicPlayerService {
    func play(trackAt index: Int) {
        play(trackAt: index, fadeInDuration: 0.12)
    }
}
