import SwiftUI

@main
struct VinylDemoApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var viewModel: TurntableViewModel<LocalAudioPlayerService>

    @MainActor
    init() {
        AudioSessionManager.shared.configure()
        let localPlayer = LocalAudioPlayerService()
        let vm = TurntableViewModel(player: localPlayer)

        localPlayer.onRemoteCommandNext = { [weak vm] in
            vm?.stepTrack(delta: 1)
        }
        localPlayer.onRemoteCommandPrevious = { [weak vm] in
            vm?.stepTrack(delta: -1)
        }
        localPlayer.onRemoteCommandToggle = { [weak vm] in
            vm?.togglePlayPause()
        }

        _viewModel = StateObject(wrappedValue: vm)
    }

    var body: some Scene {
        WindowGroup {
            MainStageView(viewModel: viewModel)
                .preferredColorScheme(.dark)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                AudioSessionManager.shared.reactivateIfNeeded()
                viewModel.haptics.prepare()
            }
        }
    }
}
