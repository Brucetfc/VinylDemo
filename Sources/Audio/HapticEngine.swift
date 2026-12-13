import Combine
import CoreHaptics
import Foundation

/// Custom CoreHaptics engine delivering tactile resistance, groove boundary detents, and needle-drop thuds.
@MainActor
final class HapticEngine: ObservableObject {
    private var engine: CHHapticEngine?
    private let supportsHaptics: Bool

    init() {
        supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        setupEngine()
    }

    func prepare() {
        guard supportsHaptics else { return }
        if engine == nil {
            setupEngine()
        }
        do {
            try engine?.start()
        } catch {
            print("[HapticEngine] Could not start CHHapticEngine: \(error)")
        }
    }

    private func setupEngine() {
        guard supportsHaptics else { return }
        do {
            let hapticEngine = try CHHapticEngine()
            hapticEngine.playsHapticsOnly = true
            hapticEngine.stoppedHandler = { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.engine = nil
                }
            }
            hapticEngine.resetHandler = { [weak self] in
                Task { @MainActor [weak self] in
                    self?.prepare()
                }
            }
            try hapticEngine.start()
            engine = hapticEngine
        } catch {
            print("[HapticEngine] Initialization error: \(error)")
        }
    }

    /// High-sharpness radio-dial detent when crossing a vinyl track gap boundary.
    func playTrackBoundaryTick(intensity: Double, sharpness: Double) {
        playTransient(intensity: intensity, sharpness: sharpness)
    }

    /// Light crisp mechanical lift sensation when raising the tonearm cue lever.
    func playTonearmLift() {
        playTransient(intensity: 0.34, sharpness: 0.72)
    }

    /// Low-frequency damped stylus landing sensation when dropping the needle onto vinyl.
    func playNeedleDrop(intensity: Double, sharpness: Double) {
        guard supportsHaptics else { return }
        prepare()
        let clampedIntensity = Float(max(0.0, min(1.0, intensity)))
        let clampedSharpness = Float(max(0.0, min(1.0, sharpness)))

        let impact = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: clampedIntensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: clampedSharpness)
            ],
            relativeTime: 0
        )
        let settle = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: clampedIntensity * 0.45),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: max(0.08, clampedSharpness * 0.6))
            ],
            relativeTime: 0.02,
            duration: 0.14
        )
        playEvents([impact, settle])
    }

    /// Tactile shrink-wrap crinkle & resistance ticks during unwrapping drag.
    func playPlasticTearTick(progress: Double) {
        let strength = 0.28 + 0.38 * max(0.0, min(1.0, progress))
        playTransient(intensity: strength, sharpness: 0.88)
    }

    /// Subtle fibrous cardboard friction pulse while sliding the vinyl out of its sleeve.
    func playSleeveFriction(intensity: Double = 0.35) {
        guard supportsHaptics else { return }
        prepare()
        let clamped = Float(max(0.0, min(1.0, intensity)))
        let event = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: clamped),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.25)
            ],
            relativeTime: 0,
            duration: 0.08
        )
        playEvents([event])
    }

    /// Solid platter placement thud.
    func playPlatterPlace() {
        playNeedleDrop(intensity: 0.68, sharpness: 0.18)
    }

    /// Cushioned acrylic lid closure feedback.
    func playLidClose() {
        playNeedleDrop(intensity: 0.55, sharpness: 0.20)
    }

    /// Double-tap airiness for flipping Side A / Side B.
    func playFlipRecord() {
        guard supportsHaptics else { return }
        prepare()
        let first = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.38),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.50)
            ],
            relativeTime: 0
        )
        let second = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.56),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.30)
            ],
            relativeTime: 0.18
        )
        playEvents([first, second])
    }

    // MARK: - Helpers

    private func playTransient(intensity: Double, sharpness: Double) {
        guard supportsHaptics else { return }
        prepare()
        let event = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(max(0.0, min(1.0, intensity)))),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(max(0.0, min(1.0, sharpness))))
            ],
            relativeTime: 0
        )
        playEvents([event])
    }

    private func playEvents(_ events: [CHHapticEvent]) {
        guard let engine else { return }
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            print("[HapticEngine] Playback failed: \(error)")
        }
    }
}
