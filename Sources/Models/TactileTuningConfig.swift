import Combine
import Foundation

/// Live tactile, visual, and mixing parameters adjustable in real time via the hidden 3-finger tuning panel.
@MainActor
final class TactileTuningConfig: ObservableObject {
    /// CoreHaptics intensity when crossing a track groove boundary (spec baseline: 0.4).
    @Published var tickIntensity: Double = 0.40
    /// CoreHaptics sharpness when crossing a track groove boundary (spec baseline: 0.8).
    @Published var tickSharpness: Double = 0.80

    /// CoreHaptics intensity when lowering the stylus onto the vinyl.
    @Published var dropIntensity: Double = 0.75
    /// CoreHaptics sharpness when lowering the stylus onto the vinyl.
    @Published var dropSharpness: Double = 0.22

    /// Platter zoom scale factor during "Zoom + Needle Scrub" mode.
    @Published var zoomScale: Double = 1.58
    /// Spring damping fraction for turntable zoom & tonearm transitions.
    @Published var springDamping: Double = 0.78
    /// Spring response duration for turntable zoom & tonearm transitions.
    @Published var springResponse: Double = 0.44

    /// Independent audio mixer ratios.
    @Published var musicVolume: Double = 0.85
    @Published var foleyVolume: Double = 0.80
    @Published var crackleVolume: Double = 0.14

    /// Metal anisotropic sheen strength on the vinyl surface.
    @Published var sheenIntensity: Double = 1.00

    func resetDefaults() {
        tickIntensity = 0.40
        tickSharpness = 0.80
        dropIntensity = 0.75
        dropSharpness = 0.22
        zoomScale = 1.58
        springDamping = 0.78
        springResponse = 0.44
        musicVolume = 0.85
        foleyVolume = 0.80
        crackleVolume = 0.14
        sheenIntensity = 1.00
    }
}
