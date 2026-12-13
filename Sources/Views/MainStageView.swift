import SwiftUI

/// Root interactive stage coordinating the record shelf, unwrapping, disc drawing,
/// 2.5D turntable deck, global double-tap cutscene interrupt, and 3-finger tuning sheet.
struct MainStageView<Player: MusicPlayerService>: View {
    @ObservedObject var viewModel: TurntableViewModel<Player>

    var body: some View {
        ZStack {
            // Listening room ambient backdrop
            LinearGradient(
                colors: [viewModel.theme.roomTopColor, viewModel.theme.roomBottomColor],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // Subtle warm studio lamp radial vignette
            RadialGradient(
                colors: [viewModel.theme.brassAccentColor.opacity(0.10), Color.clear],
                center: .top,
                startRadius: 20,
                endRadius: 460
            )
            .ignoresSafeArea()

            // Active state view
            stageContent
                .transition(.opacity.combined(with: .scale(scale: 0.98)))

            // Cutscene skip hint pill (only shown when double-tap interrupt is active)
            if viewModel.phase.isInterruptibleCutscene {
                VStack {
                    Spacer()
                    Text("双击屏幕跳过动画")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.68))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.black.opacity(0.55)))
                        .padding(.bottom, 12)
                }
                .allowsHitTesting(false)
                .transition(.opacity)
            }
        }
        .background(
            ThreeFingerTapInstaller {
                viewModel.isTuningSheetPresented = true
            }
        )
        // Double-tap anywhere during cutscenes skips directly to final playback/closed state.
        .simultaneousGesture(
            TapGesture(count: 2)
                .onEnded {
                    if viewModel.phase.isInterruptibleCutscene {
                        viewModel.skipCurrentCutscene()
                    }
                }
        )
        .sheet(isPresented: $viewModel.isTuningSheetPresented) {
            TactileTuningSheet(
                tuning: viewModel.tuning,
                selectedTheme: Binding(
                    get: { viewModel.theme },
                    set: {
                        viewModel.theme = $0
                        viewModel.syncTuningToEngines()
                    }
                ),
                haptics: viewModel.haptics,
                foley: viewModel.foley,
                onResetSeals: {
                    viewModel.resetAllSeals()
                }
            )
        }
    }

    @ViewBuilder
    private var stageContent: some View {
        switch viewModel.phase {
        case .shelf:
            RecordShelfView(
                albums: viewModel.albums,
                unsealedAlbumIDs: viewModel.unsealedAlbumIDs,
                ritualMode: $viewModel.ritualMode,
                theme: viewModel.theme,
                onSelectAlbum: { album in
                    viewModel.selectAlbum(album)
                },
                onOpenTuning: {
                    viewModel.isTuningSheetPresented = true
                }
            )

        case .unwrapping(let album):
            UnwrapSleeveView(
                album: album,
                theme: viewModel.theme,
                haptics: viewModel.haptics,
                foley: viewModel.foley,
                onComplete: {
                    viewModel.completeUnwrapping(for: album)
                },
                onBack: {
                    viewModel.returnToShelf()
                }
            )

        case .drawingDisc(let album):
            DrawDiscView(
                album: album,
                theme: viewModel.theme,
                haptics: viewModel.haptics,
                foley: viewModel.foley,
                onComplete: {
                    viewModel.completeDrawingDisc(for: album)
                },
                onBack: {
                    viewModel.returnToShelf()
                }
            )

        case .placingOnPlatter(let album),
             .loweringNeedle(let album),
             .playing(let album),
             .trackScrubbing(let album),
             .flippingSide(let album, _),
             .closingLid(let album),
             .lidClosed(let album):
            TurntableDeckView(
                album: album,
                side: viewModel.currentSide,
                phase: viewModel.phase,
                theme: viewModel.theme,
                tuning: viewModel.tuning,
                platterAngleDegrees: viewModel.platterPhysics.angleDegrees,
                discPlacedOnPlatter: viewModel.discPlacedOnPlatter,
                flipRotationDegrees: viewModel.flipRotationDegrees,
                lidCloseProgress: viewModel.lidCloseProgress,
                tonearmResting: viewModel.tonearmResting,
                isNeedleLifted: viewModel.isNeedleLifted,
                isPlaying: viewModel.player.isPlaying,
                currentTrack: viewModel.currentTrack,
                activeSideTrackIndex: viewModel.activeSideTrackIndex,
                hoveredSideTrackIndex: viewModel.hoveredSideTrackIndex,
                currentTime: viewModel.player.currentTime,
                currentDuration: viewModel.player.currentTrackDuration,
                sideEndPromptVisible: viewModel.sideEndPromptVisible,
                onTapZoomScrub: {
                    viewModel.enterScrubbingMode()
                },
                onExitScrub: {
                    viewModel.exitScrubbingWithoutChanging()
                },
                onBeginNeedleDrag: {
                    viewModel.beginNeedleDrag()
                },
                onUpdateNeedleDrag: { sideTrackIdx in
                    viewModel.updateNeedleDrag(sideTrackIndex: sideTrackIdx)
                },
                onEndNeedleDrop: { sideTrackIdx in
                    viewModel.endNeedleDrop(sideTrackIndex: sideTrackIdx)
                },
                onTogglePlayPause: {
                    viewModel.togglePlayPause()
                },
                onFlipSide: {
                    viewModel.flipSide()
                },
                onStopAndCloseLid: {
                    viewModel.stopAndCloseLid()
                },
                onReopenLid: {
                    viewModel.reopenLidAndPlay()
                },
                onReturnToShelf: {
                    viewModel.returnToShelf()
                },
                onOpenTuning: {
                    viewModel.isTuningSheetPresented = true
                },
                onUpdateMusicVolume: { newVolume in
                    viewModel.tuning.musicVolume = newVolume
                }
            )
        }
    }
}
