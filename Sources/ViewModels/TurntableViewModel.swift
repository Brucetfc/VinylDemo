import Combine
import Foundation
import SwiftUI

/// Drives smooth platter angular acceleration and physical inertia spin-down at ~33⅓ RPM.
@MainActor
final class PlatterPhysics: ObservableObject {
    @Published private(set) var angleDegrees: Double = 0
    @Published private(set) var isMoving: Bool = false

    private var angularVelocity: Double = 0 // degrees per second
    private var targetVelocity: Double = 0
    private var lastTick: TimeInterval = Date.timeIntervalSinceReferenceDate
    nonisolated(unsafe) private var timer: Timer?

    /// 33⅓ RPM = 200 degrees/second.
    static let standardRPMDegreesPerSec: Double = 200.0

    deinit {
        timer?.invalidate()
    }

    func setSpinning(_ spinning: Bool) {
        targetVelocity = spinning ? Self.standardRPMDegreesPerSec : 0
        if spinning || angularVelocity > 0.5 {
            ensureTimerRunning()
        }
    }

    func snapStop() {
        targetVelocity = 0
        angularVelocity = 0
        isMoving = false
        timer?.invalidate()
        timer = nil
    }

    private func ensureTimerRunning() {
        guard timer == nil else { return }
        lastTick = Date.timeIntervalSinceReferenceDate
        isMoving = true
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.step()
            }
        }
    }

    private func step() {
        let now = Date.timeIntervalSinceReferenceDate
        let dt = min(0.05, max(0.001, now - lastTick))
        lastTick = now

        let rate = targetVelocity > angularVelocity ? 5.2 : 3.2
        angularVelocity += (targetVelocity - angularVelocity) * min(1.0, dt * rate)

        if targetVelocity == 0 && angularVelocity < 0.8 {
            angularVelocity = 0
            isMoving = false
            timer?.invalidate()
            timer = nil
            return
        }

        angleDegrees = (angleDegrees + angularVelocity * dt).truncatingRemainder(dividingBy: 360.0)
        isMoving = true
    }
}

/// Central ViewModel orchestrating the vinyl listening ritual state machine,
/// decoupled `MusicPlayerService`, independent `FoleySoundEngine`, and `HapticEngine`.
@MainActor
final class TurntableViewModel<Player: MusicPlayerService>: ObservableObject {
    let player: Player
    let foley: FoleySoundEngine
    let haptics: HapticEngine
    let tuning: TactileTuningConfig
    let platterPhysics = PlatterPhysics()

    @Published var albums: [Album] = Album.builtInCatalog
    @Published var unsealedAlbumIDs: Set<String>
    @Published var phase: RitualPhase = .shelf
    @Published var ritualMode: RitualMode = .full
    @Published var currentSide: VinylSide = .sideA
    @Published var theme: TurntableTheme = .classicWalnut
    @Published var isTuningSheetPresented: Bool = false

    @Published var discPlacedOnPlatter: Bool = false
    @Published var flipRotationDegrees: Double = 0
    @Published var lidCloseProgress: Double = 0
    @Published var tonearmResting: Bool = true
    @Published var isNeedleLifted: Bool = false
    @Published var hoveredSideTrackIndex: Int? = nil
    @Published var sideEndPromptVisible: Bool = false

    private var ritualTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()
    private static var unsealedStorageKey: String { "vinyldemo.unsealedAlbumIDs.v1" }

    init(
        player: Player,
        foley: FoleySoundEngine? = nil,
        haptics: HapticEngine? = nil,
        tuning: TactileTuningConfig? = nil
    ) {
        self.player = player
        self.foley = foley ?? FoleySoundEngine()
        self.haptics = haptics ?? HapticEngine()
        self.tuning = tuning ?? TactileTuningConfig()

        if let saved = UserDefaults.standard.array(forKey: Self.unsealedStorageKey) as? [String] {
            self.unsealedAlbumIDs = Set(saved)
        } else {
            let defaults = Album.builtInCatalog.filter { $0.isDefaultUnsealed }.map { $0.id }
            self.unsealedAlbumIDs = Set(defaults)
        }

        setupBindings()
    }

    private func setupBindings() {
        player.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)

        tuning.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.syncTuningToEngines()
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)

        platterPhysics.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)

        player.onTrackFinished = { [weak self] finishedGlobalIndex in
            self?.handleTrackFinished(finishedGlobalIndex)
        }

        syncTuningToEngines()
    }

    func syncTuningToEngines() {
        player.volume = Float(tuning.musicVolume)
        foley.masterVolume = Float(tuning.foleyVolume)
        foley.crackleVolume = Float(tuning.crackleVolume)
        foley.themeCrackleMultiplier = theme.crackleGainMultiplier
    }

    // MARK: - Album & Seal State

    func isSealed(_ album: Album) -> Bool {
        !unsealedAlbumIDs.contains(album.id)
    }

    func markUnsealed(_ album: Album) {
        unsealedAlbumIDs.insert(album.id)
        persistUnsealedIDs()
    }

    func resetAllSeals() {
        let defaults = Album.builtInCatalog.filter { $0.isDefaultUnsealed }.map { $0.id }
        unsealedAlbumIDs = Set(defaults)
        persistUnsealedIDs()
    }

    private func persistUnsealedIDs() {
        UserDefaults.standard.set(Array(unsealedAlbumIDs), forKey: Self.unsealedStorageKey)
    }

    // MARK: - Active Side & Track Helpers

    var activeAlbum: Album? {
        phase.activeAlbum
    }

    var currentSideTracks: [TrackItem] {
        guard let album = activeAlbum else { return [] }
        return album.tracks(for: currentSide)
    }

    var activeSideTrackIndex: Int {
        guard let album = activeAlbum else { return 0 }
        let (side, local) = album.sideAndLocalIndex(forGlobalIndex: player.currentTrackIndex)
        return side == currentSide ? local : 0
    }

    var currentTrack: TrackItem? {
        let tracks = player.tracks
        guard tracks.indices.contains(player.currentTrackIndex) else { return nil }
        return tracks[player.currentTrackIndex]
    }

    var currentTrackProgress: Double {
        guard player.currentTrackDuration > 0.01 else { return 0 }
        return max(0, min(1, player.currentTime / player.currentTrackDuration))
    }

    // MARK: - Ritual Transitions

    func selectAlbum(_ rawAlbum: Album) {
        cancelRitualTask()
        haptics.prepare()
        sideEndPromptVisible = false

        // Measure real audio file durations and keep catalog synced.
        player.loadAlbum(rawAlbum.tracks)
        let syncedAlbum = rawAlbum.withUpdatedTracks(player.tracks)
        if let idx = albums.firstIndex(where: { $0.id == syncedAlbum.id }) {
            albums[idx] = syncedAlbum
        }
        player.updateNowPlayingMetadata(albumTitle: syncedAlbum.title, coverImageName: syncedAlbum.coverImageName)

        currentSide = .sideA
        flipRotationDegrees = 0
        lidCloseProgress = 0
        hoveredSideTrackIndex = nil

        switch ritualMode {
        case .quick:
            // Light/Quick mode: skip unwrap & draw sleeve, 0.3s quick needle drop.
            discPlacedOnPlatter = true
            tonearmResting = false
            isNeedleLifted = true
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                phase = .loweringNeedle(syncedAlbum)
            }
            runQuickNeedleDrop(for: syncedAlbum)

        case .full:
            discPlacedOnPlatter = false
            tonearmResting = true
            isNeedleLifted = false
            if isSealed(syncedAlbum) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                    phase = .unwrapping(syncedAlbum)
                }
            } else {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                    phase = .drawingDisc(syncedAlbum)
                }
            }
        }
    }

    func completeUnwrapping(for album: Album) {
        markUnsealed(album)
        foley.play(.plasticTear, gain: 0.95)
        haptics.playPlasticTearTick(progress: 1.0)
        withAnimation(.spring(response: 0.48, dampingFraction: 0.84)) {
            phase = .drawingDisc(album)
        }
    }

    func completeDrawingDisc(for album: Album) {
        foley.play(.sleeveSlide, gain: 0.85)
        haptics.playSleeveFriction(intensity: 0.45)

        discPlacedOnPlatter = false
        tonearmResting = true
        isNeedleLifted = false
        lidCloseProgress = 0

        withAnimation(.spring(response: 0.48, dampingFraction: 0.82)) {
            phase = .placingOnPlatter(album)
        }

        ritualTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 220_000_000)
            guard !Task.isCancelled else { return }

            withAnimation(.spring(response: 0.46, dampingFraction: 0.78)) {
                self.discPlacedOnPlatter = true
            }
            try? await Task.sleep(nanoseconds: 260_000_000)
            guard !Task.isCancelled else { return }

            self.foley.play(.platterThud, gain: 0.9)
            self.haptics.playPlatterPlace()

            try? await Task.sleep(nanoseconds: 340_000_000)
            guard !Task.isCancelled else { return }

            self.beginNeedleDropSequence(for: album, trackGlobalIndex: 0)
        }
    }

    private func beginNeedleDropSequence(for album: Album, trackGlobalIndex: Int) {
        withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
            phase = .loweringNeedle(album)
            tonearmResting = false
            isNeedleLifted = true
        }
        platterPhysics.setSpinning(true)

        ritualTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 360_000_000)
            guard !Task.isCancelled else { return }

            withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                self.isNeedleLifted = false
            }
            // Play needle drop sound + haptic 0.16s before music fade-in to hide buffer/startup latency.
            self.foley.play(.needleDrop, gain: 0.95)
            self.haptics.playNeedleDrop(intensity: self.tuning.dropIntensity, sharpness: self.tuning.dropSharpness)
            self.foley.setCrackleActive(true, fadeDuration: 0.30)

            try? await Task.sleep(nanoseconds: 160_000_000)
            guard !Task.isCancelled else { return }

            self.player.play(trackAt: trackGlobalIndex, fadeInDuration: 0.24)
            withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) {
                self.phase = .playing(album)
            }
        }
    }

    private func runQuickNeedleDrop(for album: Album) {
        platterPhysics.setSpinning(true)
        ritualTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 140_000_000)
            guard !Task.isCancelled else { return }

            withAnimation(.spring(response: 0.22, dampingFraction: 0.74)) {
                self.isNeedleLifted = false
            }
            self.foley.play(.needleDrop, gain: 0.85)
            self.haptics.playNeedleDrop(intensity: self.tuning.dropIntensity, sharpness: self.tuning.dropSharpness)
            self.foley.setCrackleActive(true, fadeDuration: 0.25)

            try? await Task.sleep(nanoseconds: 150_000_000)
            guard !Task.isCancelled else { return }

            self.player.play(trackAt: 0, fadeInDuration: 0.16)
            withAnimation(.spring(response: 0.30, dampingFraction: 0.85)) {
                self.phase = .playing(album)
            }
        }
    }

    /// Global anti-fatigue double-tap interrupt during any ritual cutscene.
    func skipCurrentCutscene() {
        guard phase.isInterruptibleCutscene, let album = activeAlbum else { return }
        cancelRitualTask()

        switch phase {
        case .unwrapping, .drawingDisc, .placingOnPlatter, .loweringNeedle:
            markUnsealed(album)
            discPlacedOnPlatter = true
            lidCloseProgress = 0
            tonearmResting = false
            isNeedleLifted = false
            platterPhysics.setSpinning(true)
            foley.play(.needleDrop, gain: 0.70)
            haptics.playNeedleDrop(intensity: tuning.dropIntensity * 0.75, sharpness: tuning.dropSharpness)
            foley.setCrackleActive(true, fadeDuration: 0.20)
            let targetIndex = album.globalIndex(forSide: currentSide, localIndex: 0)
            player.play(trackAt: targetIndex, fadeInDuration: 0.14)
            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                phase = .playing(album)
            }

        case .flippingSide(_, let targetSide):
            currentSide = targetSide
            flipRotationDegrees = targetSide == .sideB ? 180 : 0
            discPlacedOnPlatter = true
            tonearmResting = false
            isNeedleLifted = false
            platterPhysics.setSpinning(true)
            foley.play(.needleDrop, gain: 0.75)
            foley.setCrackleActive(true, fadeDuration: 0.20)
            let targetIndex = album.globalIndex(forSide: targetSide, localIndex: 0)
            player.play(trackAt: targetIndex, fadeInDuration: 0.14)
            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                phase = .playing(album)
            }

        case .closingLid:
            player.stop()
            foley.setCrackleActive(false, fadeDuration: 0.15)
            platterPhysics.snapStop()
            tonearmResting = true
            isNeedleLifted = false
            lidCloseProgress = 1.0
            withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
                phase = .lidClosed(album)
            }

        case .shelf, .playing, .trackScrubbing, .lidClosed:
            break
        }
    }

    // MARK: - Playback & Zoom-Scrubbing Interactions

    func togglePlayPause() {
        guard let album = activeAlbum else { return }
        if case .lidClosed = phase {
            reopenLidAndPlay()
            return
        }
        sideEndPromptVisible = false
        if player.isPlaying {
            foley.play(.tonearmLift, gain: 0.85)
            haptics.playTonearmLift()
            player.pause()
            foley.setCrackleActive(false, fadeDuration: 0.25)
            platterPhysics.setSpinning(false)
            withAnimation(.spring(response: 0.28, dampingFraction: 0.80)) {
                isNeedleLifted = true
            }
        } else {
            platterPhysics.setSpinning(true)
            tonearmResting = false
            withAnimation(.spring(response: 0.26, dampingFraction: 0.75)) {
                isNeedleLifted = false
            }
            foley.play(.needleDrop, gain: 0.72)
            haptics.playNeedleDrop(intensity: tuning.dropIntensity * 0.8, sharpness: tuning.dropSharpness)
            foley.setCrackleActive(true, fadeDuration: 0.25)
            if player.currentTime >= max(0.5, player.currentTrackDuration - 0.3) {
                player.play(trackAt: player.currentTrackIndex, fadeInDuration: 0.16)
            } else {
                player.resume()
            }
            if case .playing = phase { } else {
                phase = .playing(album)
            }
        }
    }

    func enterScrubbingMode() {
        guard let album = activeAlbum else { return }
        guard case .playing = phase else { return }
        sideEndPromptVisible = false
        hoveredSideTrackIndex = activeSideTrackIndex
        withAnimation(.spring(response: tuning.springResponse, dampingFraction: tuning.springDamping)) {
            phase = .trackScrubbing(album)
        }
    }

    func exitScrubbingWithoutChanging() {
        guard let album = activeAlbum else { return }
        guard case .trackScrubbing = phase else { return }
        hoveredSideTrackIndex = nil
        withAnimation(.spring(response: tuning.springResponse, dampingFraction: tuning.springDamping)) {
            isNeedleLifted = !player.isPlaying
            phase = .playing(album)
        }
    }

    func beginNeedleDrag() {
        guard !isNeedleLifted || player.isPlaying else { return }
        foley.play(.tonearmLift, gain: 0.90)
        haptics.playTonearmLift()
        player.fadeOutAndPause(duration: 0.18)
        foley.setCrackleActive(false, fadeDuration: 0.18)
        withAnimation(.spring(response: 0.24, dampingFraction: 0.76)) {
            isNeedleLifted = true
        }
        if hoveredSideTrackIndex == nil {
            hoveredSideTrackIndex = activeSideTrackIndex
        }
    }

    func updateNeedleDrag(sideTrackIndex: Int) {
        let sideTracks = currentSideTracks
        guard sideTracks.indices.contains(sideTrackIndex) else { return }
        if hoveredSideTrackIndex != sideTrackIndex {
            hoveredSideTrackIndex = sideTrackIndex
            haptics.playTrackBoundaryTick(intensity: tuning.tickIntensity, sharpness: tuning.tickSharpness)
            foley.play(.trackTick, gain: 0.95)
        }
    }

    func endNeedleDrop(sideTrackIndex: Int) {
        guard let album = activeAlbum else { return }
        let sideTracks = currentSideTracks
        guard !sideTracks.isEmpty else { return }
        let clampedLocal = max(0, min(sideTracks.count - 1, sideTrackIndex))
        let globalIndex = album.globalIndex(forSide: currentSide, localIndex: clampedLocal)

        hoveredSideTrackIndex = nil
        sideEndPromptVisible = false
        platterPhysics.setSpinning(true)

        withAnimation(.spring(response: 0.26, dampingFraction: 0.72)) {
            isNeedleLifted = false
            tonearmResting = false
        }

        foley.play(.needleDrop, gain: 1.0)
        haptics.playNeedleDrop(intensity: tuning.dropIntensity, sharpness: tuning.dropSharpness)
        foley.setCrackleActive(true, fadeDuration: 0.25)

        ritualTask?.cancel()
        ritualTask = Task { [weak self] in
            guard let self else { return }
            // Overlap needle drop + micro crackle with async track start
            try? await Task.sleep(nanoseconds: 170_000_000)
            guard !Task.isCancelled else { return }
            self.player.play(trackAt: globalIndex, fadeInDuration: 0.18)
            withAnimation(.spring(response: self.tuning.springResponse, dampingFraction: self.tuning.springDamping)) {
                self.phase = .playing(album)
            }
        }
    }

    // MARK: - Side A / Side B Flip

    func flipSide() {
        guard let album = activeAlbum, album.requiresTwoSides else { return }
        cancelRitualTask()
        sideEndPromptVisible = false

        let targetSide = currentSide.opposite
        player.fadeOutAndPause(duration: 0.22)
        foley.setCrackleActive(false, fadeDuration: 0.20)
        foley.play(.tonearmLift, gain: 0.85)
        haptics.playTonearmLift()
        platterPhysics.setSpinning(false)

        withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
            isNeedleLifted = true
            tonearmResting = true
            phase = .flippingSide(album, targetSide: targetSide)
        }

        ritualTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 280_000_000)
            guard !Task.isCancelled else { return }

            self.foley.play(.recordFlip, gain: 0.90)
            self.haptics.playFlipRecord()
            withAnimation(.spring(response: 0.68, dampingFraction: 0.78)) {
                self.flipRotationDegrees = targetSide == .sideB ? 180 : 0
            }

            try? await Task.sleep(nanoseconds: 420_000_000)
            guard !Task.isCancelled else { return }

            self.currentSide = targetSide
            let firstOnTargetSide = album.globalIndex(forSide: targetSide, localIndex: 0)

            try? await Task.sleep(nanoseconds: 220_000_000)
            guard !Task.isCancelled else { return }

            self.beginNeedleDropSequence(for: album, trackGlobalIndex: firstOnTargetSide)
        }
    }

    // MARK: - Stop & Close Acrylic Lid

    func stopAndCloseLid() {
        guard let album = activeAlbum else { return }
        cancelRitualTask()
        sideEndPromptVisible = false

        player.fadeOutAndPause(duration: 0.30)
        foley.setCrackleActive(false, fadeDuration: 0.28)
        foley.play(.tonearmLift, gain: 0.80)
        haptics.playTonearmLift()
        platterPhysics.setSpinning(false)

        withAnimation(.spring(response: 0.48, dampingFraction: 0.84)) {
            isNeedleLifted = true
            tonearmResting = true
            phase = .closingLid(album)
        }

        ritualTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 340_000_000)
            guard !Task.isCancelled else { return }

            withAnimation(.spring(response: 0.56, dampingFraction: 0.86)) {
                self.lidCloseProgress = 1.0
            }

            try? await Task.sleep(nanoseconds: 420_000_000)
            guard !Task.isCancelled else { return }

            self.foley.play(.lidClose, gain: 0.95)
            self.haptics.playLidClose()
            self.player.stop()

            withAnimation(.spring(response: 0.34, dampingFraction: 0.85)) {
                self.phase = .lidClosed(album)
            }
        }
    }

    func reopenLidAndPlay() {
        guard let album = activeAlbum else { return }
        cancelRitualTask()
        foley.play(.tonearmLift, gain: 0.65)
        haptics.playTonearmLift()

        withAnimation(.spring(response: 0.52, dampingFraction: 0.82)) {
            lidCloseProgress = 0.0
        }

        let startIndex = album.globalIndex(forSide: currentSide, localIndex: 0)
        ritualTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 280_000_000)
            guard !Task.isCancelled else { return }
            self.beginNeedleDropSequence(for: album, trackGlobalIndex: startIndex)
        }
    }

    func returnToShelf() {
        cancelRitualTask()
        sideEndPromptVisible = false
        player.stop()
        foley.setCrackleActive(false, fadeDuration: 0.20)
        platterPhysics.snapStop()
        discPlacedOnPlatter = false
        tonearmResting = true
        isNeedleLifted = false
        lidCloseProgress = 0
        hoveredSideTrackIndex = nil
        withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
            phase = .shelf
        }
    }

    // MARK: - Track Progression & Remote Commands

    private func handleTrackFinished(_ finishedGlobalIndex: Int) {
        guard let album = activeAlbum else { return }
        let sideTracks = album.tracks(for: currentSide)
        let (_, localIdx) = album.sideAndLocalIndex(forGlobalIndex: finishedGlobalIndex)

        if localIdx + 1 < sideTracks.count {
            let nextGlobal = album.globalIndex(forSide: currentSide, localIndex: localIdx + 1)
            player.play(trackAt: nextGlobal, fadeInDuration: 0.12)
        } else {
            // Reached the end of the current vinyl side
            platterPhysics.setSpinning(false)
            foley.setCrackleActive(false, fadeDuration: 0.35)
            foley.play(.tonearmLift, gain: 0.75)
            haptics.playTonearmLift()
            withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
                isNeedleLifted = true
                if album.requiresTwoSides && currentSide == .sideA {
                    sideEndPromptVisible = true
                }
            }
        }
    }

    func stepTrack(delta: Int) {
        guard let album = activeAlbum else { return }
        let sideTracks = currentSideTracks
        guard !sideTracks.isEmpty else { return }
        let nextLocal = max(0, min(sideTracks.count - 1, activeSideTrackIndex + delta))
        let globalIndex = album.globalIndex(forSide: currentSide, localIndex: nextLocal)
        foley.play(.trackTick, gain: 0.85)
        haptics.playTrackBoundaryTick(intensity: tuning.tickIntensity, sharpness: tuning.tickSharpness)
        platterPhysics.setSpinning(true)
        tonearmResting = false
        isNeedleLifted = false
        foley.setCrackleActive(true, fadeDuration: 0.20)
        player.play(trackAt: globalIndex, fadeInDuration: 0.15)
    }

    private func cancelRitualTask() {
        ritualTask?.cancel()
        ritualTask = nil
    }
}
