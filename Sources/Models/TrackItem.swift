import Foundation

/// A single playable track on a vinyl record.
/// Uses local bundled audio files in Demo mode and maps directly to MusicKit `Song.ID` in Phase 4.
struct TrackItem: Identifiable, Equatable, Hashable {
    let id: String
    let title: String
    let artist: String
    let duration: TimeInterval
    let fileName: String?
    let fileExtension: String
    let trackNumber: Int

    init(
        id: String,
        title: String,
        artist: String,
        duration: TimeInterval,
        fileName: String? = nil,
        fileExtension: String = "wav",
        trackNumber: Int
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.duration = duration
        self.fileName = fileName
        self.fileExtension = fileExtension
        self.trackNumber = trackNumber
    }

    /// Formats duration as `m:ss`, e.g. `3:24`.
    var formattedDuration: String {
        let totalSeconds = max(0, Int(duration.rounded()))
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    /// Returns a copy with an updated measured duration read from the audio asset.
    func withDuration(_ measuredDuration: TimeInterval) -> TrackItem {
        TrackItem(
            id: id,
            title: title,
            artist: artist,
            duration: max(1.0, measuredDuration),
            fileName: fileName,
            fileExtension: fileExtension,
            trackNumber: trackNumber
        )
    }
}
