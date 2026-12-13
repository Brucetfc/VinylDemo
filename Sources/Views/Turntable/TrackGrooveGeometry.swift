import CoreGraphics
import Foundation

/// A single concentric track band on one side of a vinyl record.
struct TrackRingSegment: Identifiable, Equatable {
    let sideTrackIndex: Int
    let track: TrackItem
    /// Outer edge of this song's grooved region (normalized disc radius 0...1).
    let outerRadiusRatio: CGFloat
    /// Inner edge of this song's grooved region (just before the track gap).
    let innerRadiusRatio: CGFloat
    /// Inner edge of the luminous blank inter-track gap following this song.
    let gapInnerRatio: CGFloat

    var id: String { "\(sideTrackIndex)-\(track.id)" }

    var midRadiusRatio: CGFloat {
        (outerRadiusRatio + innerRadiusRatio) * 0.5
    }

    var bandWidthRatio: CGFloat {
        max(0.01, outerRadiusRatio - innerRadiusRatio)
    }
}

/// Computes proportional concentric vinyl groove rings from actual track durations
/// and provides exact law-of-cosines tonearm geometry mapping so the stylus tip lands
/// pixel-accurately inside each track's groove ring.
struct TrackGrooveGeometry {
    static let outerPlayableRatio: CGFloat = 0.925
    static let innerPlayableRatio: CGFloat = 0.375
    static let defaultGapWidthRatio: CGFloat = 0.011

    let segments: [TrackRingSegment]

    init(tracks: [TrackItem]) {
        guard !tracks.isEmpty else {
            self.segments = []
            return
        }

        let totalPlayableSpan = Self.outerPlayableRatio - Self.innerPlayableRatio
        let gapCount = max(0, tracks.count - 1)
        // Adapt gap width gracefully if a side ever has many short tracks.
        let gapWidth = min(
            Self.defaultGapWidthRatio,
            gapCount > 0 ? (totalPlayableSpan * 0.22) / CGFloat(gapCount) : 0
        )
        let grooveSpan = max(0.10, totalPlayableSpan - gapWidth * CGFloat(gapCount))
        let totalDuration = max(1.0, tracks.reduce(0.0) { $0 + max(1.0, $1.duration) })

        var built: [TrackRingSegment] = []
        var cursorOuter = Self.outerPlayableRatio

        for (index, track) in tracks.enumerated() {
            let weight = CGFloat(max(1.0, track.duration) / totalDuration)
            let songSpan = grooveSpan * weight
            let songInner = max(Self.innerPlayableRatio, cursorOuter - songSpan)
            let isLast = index == tracks.count - 1
            let nextOuter = isLast ? songInner : max(Self.innerPlayableRatio, songInner - gapWidth)

            built.append(
                TrackRingSegment(
                    sideTrackIndex: index,
                    track: track,
                    outerRadiusRatio: cursorOuter,
                    innerRadiusRatio: songInner,
                    gapInnerRatio: nextOuter
                )
            )
            cursorOuter = nextOuter
        }
        self.segments = built
    }

    /// Maps a radial ratio on the vinyl disc (`0.375...0.925`) to the nearest side-local track index.
    func trackIndex(forRadiusRatio ratio: CGFloat) -> Int {
        guard !segments.isEmpty else { return 0 }
        let clamped = max(Self.innerPlayableRatio, min(Self.outerPlayableRatio, ratio))
        for seg in segments {
            if clamped <= seg.outerRadiusRatio && clamped >= seg.gapInnerRatio {
                return seg.sideTrackIndex
            }
        }
        if clamped > segments[0].outerRadiusRatio {
            return 0
        }
        return segments.count - 1
    }

    /// Computes the exact radial ratio for a playing track at normalized progress `0...1`.
    func radiusRatio(forTrackIndex index: Int, progress: Double) -> CGFloat {
        guard segments.indices.contains(index) else { return Self.outerPlayableRatio - 0.03 }
        let seg = segments[index]
        let t = CGFloat(max(0.0, min(1.0, progress)))
        // Start slightly inside outer groove boundary and travel smoothly toward inner boundary.
        let start = seg.outerRadiusRatio - seg.bandWidthRatio * 0.08
        let end = seg.innerRadiusRatio + seg.bandWidthRatio * 0.08
        return start + (end - start) * t
    }

    /// Computes the physical tonearm rotation angle (degrees clockwise from straight down)
    /// so the stylus at distance `armLength` from `pivot` intersects circle `(platterCenter, r)`.
    static func tonearmRotationDegrees(
        radiusRatio: CGFloat,
        platterCenter: CGPoint,
        platterRadius: CGFloat,
        pivot: CGPoint,
        armLength: CGFloat
    ) -> Double {
        let clampedRatio = max(0.35, min(0.95, radiusRatio))
        let r = clampedRatio * platterRadius
        let dx = platterCenter.x - pivot.x
        let dy = platterCenter.y - pivot.y
        let d = hypot(dx, dy)
        guard d > 1, armLength > 1 else { return 24.0 }

        // Angle of vector pivot -> platterCenter relative to straight down (+Y axis, clockwise positive).
        let centerClockwiseFromDown = atan2(-dx, dy)
        // Law of cosines for triangle (pivot, platterCenter, stylus).
        let cosAlpha = max(-0.999, min(0.999, (d * d + armLength * armLength - r * r) / (2.0 * d * armLength)))
        let alpha = acos(cosAlpha)

        // Subtract alpha so the stylus lands on the right-side playable grooves.
        let armClockwiseFromDown = centerClockwiseFromDown - alpha
        return Double(armClockwiseFromDown * 180.0 / .pi)
    }

    /// Computes the exact stylus tip position on screen for a given tonearm rotation angle.
    static func stylusPosition(
        pivot: CGPoint,
        armLength: CGFloat,
        rotationClockwiseFromDownDegrees: Double
    ) -> CGPoint {
        let rad = CGFloat(rotationClockwiseFromDownDegrees * .pi / 180.0)
        return CGPoint(
            x: pivot.x - armLength * sin(rad),
            y: pivot.y + armLength * cos(rad)
        )
    }
}
