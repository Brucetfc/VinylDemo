import Foundation

/// Represents either side of a vinyl LP.
enum VinylSide: String, CaseIterable, Equatable, Hashable {
    case sideA = "SIDE A"
    case sideB = "SIDE B"

    var opposite: VinylSide {
        self == .sideA ? .sideB : .sideA
    }

    var shortLabel: String {
        self == .sideA ? "A 面" : "B 面"
    }
}

/// An album stored on the user's record shelf, supporting single-sided and automatic Side A/B splitting.
struct Album: Identifiable, Equatable, Hashable {
    let id: String
    let title: String
    let artist: String
    let year: String
    let genre: String
    let coverImageName: String
    let labelPrimaryHex: UInt
    let labelSecondaryHex: UInt
    let isDefaultUnsealed: Bool
    var tracks: [TrackItem]

    var totalDuration: TimeInterval {
        tracks.reduce(0) { $0 + $1.duration }
    }

    /// Automatic Side A / Side B anti-crowding rule:
    /// When track count > 8 or total runtime > 25 minutes, split across two vinyl sides.
    var requiresTwoSides: Bool {
        tracks.count > 8 || totalDuration > 25.0 * 60.0
    }

    /// Index into `tracks` where Side B begins (balanced by total duration).
    private var sideBSplitIndex: Int {
        guard requiresTwoSides, tracks.count >= 2 else {
            return tracks.count
        }
        var bestIndex = tracks.count / 2
        var bestDiff = Double.greatestFiniteMagnitude
        let total = totalDuration
        var running = 0.0
        for idx in 1..<tracks.count {
            running += tracks[idx - 1].duration
            let sideB = total - running
            let diff = abs(running - sideB)
            if diff < bestDiff {
                bestDiff = diff
                bestIndex = idx
            }
        }
        return bestIndex
    }

    /// Returns the ordered tracks belonging to the given vinyl side.
    func tracks(for side: VinylSide) -> [TrackItem] {
        guard requiresTwoSides else {
            return side == .sideA ? tracks : []
        }
        let split = sideBSplitIndex
        switch side {
        case .sideA:
            return Array(tracks[..<split])
        case .sideB:
            return Array(tracks[split...])
        }
    }

    /// Converts a side-local track index into the album-wide track index.
    func globalIndex(forSide side: VinylSide, localIndex: Int) -> Int {
        let sideTracks = tracks(for: side)
        guard !sideTracks.isEmpty else { return 0 }
        let clampedLocal = max(0, min(sideTracks.count - 1, localIndex))
        switch side {
        case .sideA:
            return clampedLocal
        case .sideB:
            return sideBSplitIndex + clampedLocal
        }
    }

    /// Converts an album-wide track index into `(VinylSide, localIndex)`.
    func sideAndLocalIndex(forGlobalIndex index: Int) -> (VinylSide, Int) {
        guard requiresTwoSides else {
            return (.sideA, max(0, min(tracks.count - 1, index)))
        }
        let split = sideBSplitIndex
        if index < split {
            return (.sideA, max(0, index))
        } else {
            return (.sideB, max(0, min(tracks.count - split - 1, index - split)))
        }
    }

    /// Returns a copy with updated track durations measured from bundled audio assets.
    func withUpdatedTracks(_ updatedTracks: [TrackItem]) -> Album {
        var copy = self
        copy.tracks = updatedTracks
        return copy
    }
}

extension Album {
    /// Built-in CC0 / copyright-free demo catalog required for immediate playback & App Store review.
    static let builtInCatalog: [Album] = [
        Album(
            id: "album_midnight_kyoto",
            title: "Midnight in Kyoto",
            artist: "Kaito Hasegawa Trio",
            year: "1979",
            genre: "Lo-Fi Jazz / Ambient",
            coverImageName: "cover_midnight_kyoto",
            labelPrimaryHex: 0xC64B38,
            labelSecondaryHex: 0xE6C27A,
            isDefaultUnsealed: false,
            tracks: [
                TrackItem(id: "kyoto_01", title: "Rain on Shijo", artist: "Kaito Hasegawa Trio", duration: 16, fileName: "kyoto_01", trackNumber: 1),
                TrackItem(id: "kyoto_02", title: "Lantern Alley", artist: "Kaito Hasegawa Trio", duration: 22, fileName: "kyoto_02", trackNumber: 2),
                TrackItem(id: "kyoto_03", title: "Last Train 00:42", artist: "Kaito Hasegawa Trio", duration: 13, fileName: "kyoto_03", trackNumber: 3),
                TrackItem(id: "kyoto_04", title: "Cedar & Tea", artist: "Kaito Hasegawa Trio", duration: 25, fileName: "kyoto_04", trackNumber: 4),
                TrackItem(id: "kyoto_05", title: "Morning Mist", artist: "Kaito Hasegawa Trio", duration: 18, fileName: "kyoto_05", trackNumber: 5)
            ]
        ),
        Album(
            id: "album_analog_horizon",
            title: "Analog Horizon",
            artist: "Studio Nord Ensemble",
            year: "1974",
            genre: "Warm Rhodes / Synth LP",
            coverImageName: "cover_analog_horizon",
            labelPrimaryHex: 0x2F6B72,
            labelSecondaryHex: 0xE8D4B2,
            isDefaultUnsealed: true,
            tracks: [
                TrackItem(id: "horizon_01", title: "Sunlit Plinth", artist: "Studio Nord Ensemble", duration: 12, fileName: "horizon_01", trackNumber: 1),
                TrackItem(id: "horizon_02", title: "Brass & Tape", artist: "Studio Nord Ensemble", duration: 16, fileName: "horizon_02", trackNumber: 2),
                TrackItem(id: "horizon_03", title: "Bauhaus Dusk", artist: "Studio Nord Ensemble", duration: 10, fileName: "horizon_03", trackNumber: 3),
                TrackItem(id: "horizon_04", title: "Coastal Highway", artist: "Studio Nord Ensemble", duration: 14, fileName: "horizon_04", trackNumber: 4),
                TrackItem(id: "horizon_05", title: "Velvet Oscillations", artist: "Studio Nord Ensemble", duration: 13, fileName: "horizon_05", trackNumber: 5),
                TrackItem(id: "horizon_06", title: "Side B Overcast", artist: "Studio Nord Ensemble", duration: 14, fileName: "horizon_06", trackNumber: 6),
                TrackItem(id: "horizon_07", title: "Magnetic Drift", artist: "Studio Nord Ensemble", duration: 11, fileName: "horizon_07", trackNumber: 7),
                TrackItem(id: "horizon_08", title: "Fender Reflections", artist: "Studio Nord Ensemble", duration: 17, fileName: "horizon_08", trackNumber: 8),
                TrackItem(id: "horizon_09", title: "Glass Turntable", artist: "Studio Nord Ensemble", duration: 12, fileName: "horizon_09", trackNumber: 9),
                TrackItem(id: "horizon_10", title: "Late Night Runout", artist: "Studio Nord Ensemble", duration: 15, fileName: "horizon_10", trackNumber: 10)
            ]
        ),
        Album(
            id: "album_amber_room",
            title: "Amber Room Sessions",
            artist: "Clara & The Quartet",
            year: "1982",
            genre: "Acoustic / Neo-Soul",
            coverImageName: "cover_amber_room",
            labelPrimaryHex: 0xB8732A,
            labelSecondaryHex: 0xF3D79A,
            isDefaultUnsealed: false,
            tracks: [
                TrackItem(id: "amber_01", title: "Bourbon Glow", artist: "Clara & The Quartet", duration: 14, fileName: "amber_01", trackNumber: 1),
                TrackItem(id: "amber_02", title: "Mahogany Strings", artist: "Clara & The Quartet", duration: 19, fileName: "amber_02", trackNumber: 2),
                TrackItem(id: "amber_03", title: "Velvet Cushion", artist: "Clara & The Quartet", duration: 12, fileName: "amber_03", trackNumber: 3),
                TrackItem(id: "amber_04", title: "Encore in D", artist: "Clara & The Quartet", duration: 17, fileName: "amber_04", trackNumber: 4)
            ]
        )
    ]
}
