import AVFoundation
import Foundation

/// Central audio session configurator.
/// Configures `.playback` with `.mixWithOthers` so Foley sound effects and surface crackle
/// never interrupt music playback.
@MainActor
final class AudioSessionManager {
    static let shared = AudioSessionManager()
    private var isConfigured = false

    private init() {}

    func configure() {
        guard !isConfigured else { return }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            isConfigured = true
        } catch {
            print("[AudioSessionManager] Failed to configure AVAudioSession: \(error)")
        }
    }

    func reactivateIfNeeded() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setActive(true)
        } catch {
            print("[AudioSessionManager] Failed to reactivate AVAudioSession: \(error)")
        }
    }

    /// Resolves a bundled resource URL regardless of whether XcodeGen flattened folders or preserved subdirectories.
    nonisolated static func resourceURL(
        named name: String,
        ext: String,
        subdirectory: String? = nil
    ) -> URL? {
        if let direct = Bundle.main.url(forResource: name, withExtension: ext) {
            return direct
        }
        if let subdirectory,
           let nested = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: subdirectory) {
            return nested
        }
        return nil
    }
}
