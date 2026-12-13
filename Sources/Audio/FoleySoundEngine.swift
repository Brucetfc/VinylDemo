import AVFoundation
import Combine
import Foundation

/// Physical sound effects produced by the vinyl ritual independent of music playback.
enum FoleyEffect: String, CaseIterable {
    case plasticTear = "foley_plastic_tear"
    case plasticCrinkle = "foley_plastic_crinkle"
    case sleeveSlide = "foley_sleeve_slide"
    case platterThud = "foley_platter_thud"
    case tonearmLift = "foley_tonearm_lift"
    case trackTick = "foley_track_tick"
    case needleDrop = "foley_needle_drop"
    case lidClose = "foley_lid_close"
    case recordFlip = "foley_record_flip"

    var poolSize: Int {
        switch self {
        case .trackTick, .plasticCrinkle:
            return 3
        default:
            return 1
        }
    }
}

/// Independent Foley sound pool + seamless vinyl surface crackle loop.
/// Uses `AVAudioSession` with `.mixWithOthers` so ritual acoustics layer organically over music.
@MainActor
final class FoleySoundEngine: ObservableObject {
    var masterVolume: Float = 0.80
    var crackleVolume: Float = 0.14 {
        didSet {
            if isCrackleActive {
                cracklePlayer?.setVolume(max(0, min(1, crackleVolume * themeCrackleMultiplier)), fadeDuration: 0.1)
            }
        }
    }
    var themeCrackleMultiplier: Float = 1.0

    private var voicePools: [FoleyEffect: [AVAudioPlayer]] = [:]
    private var poolCursors: [FoleyEffect: Int] = [:]
    private var cracklePlayer: AVAudioPlayer?
    private var isCrackleActive: Bool = false

    init() {
        AudioSessionManager.shared.configure()
        preloadAllEffects()
    }

    private func preloadAllEffects() {
        for effect in FoleyEffect.allCases {
            guard let url = AudioSessionManager.resourceURL(
                named: effect.rawValue,
                ext: "wav",
                subdirectory: "Foley"
            ) else { continue }

            var players: [AVAudioPlayer] = []
            for _ in 0..<effect.poolSize {
                if let p = try? AVAudioPlayer(contentsOf: url) {
                    p.prepareToPlay()
                    players.append(p)
                }
            }
            voicePools[effect] = players
            poolCursors[effect] = 0
        }

        if let crackleURL = AudioSessionManager.resourceURL(
            named: "foley_vinyl_crackle",
            ext: "wav",
            subdirectory: "Foley"
        ),
           let loopPlayer = try? AVAudioPlayer(contentsOf: crackleURL) {
            loopPlayer.numberOfLoops = -1
            loopPlayer.volume = 0
            loopPlayer.prepareToPlay()
            cracklePlayer = loopPlayer
        }
    }

    func play(_ effect: FoleyEffect, gain: Float = 1.0) {
        guard let pool = voicePools[effect], !pool.isEmpty else { return }
        let idx = poolCursors[effect, default: 0] % pool.count
        poolCursors[effect] = (idx + 1) % pool.count

        let player = pool[idx]
        player.currentTime = 0
        player.volume = max(0, min(1, masterVolume * gain))
        player.play()
    }

    func setCrackleActive(_ active: Bool, fadeDuration: TimeInterval = 0.35) {
        isCrackleActive = active
        guard let cracklePlayer else { return }
        if active {
            if !cracklePlayer.isPlaying {
                cracklePlayer.volume = 0
                cracklePlayer.play()
            }
            let target = max(0, min(1, crackleVolume * themeCrackleMultiplier))
            cracklePlayer.setVolume(target, fadeDuration: fadeDuration)
        } else {
            cracklePlayer.setVolume(0, fadeDuration: fadeDuration)
        }
    }
}
