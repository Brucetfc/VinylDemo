import SwiftUI
import UIKit

/// Interactive 2.5D turntable deck supporting zoom-to-scrub needle switching,
/// Side A/B 3D record flip, acrylic dust cover closure, and hi-fi transport controls.
struct TurntableDeckView: View {
    let album: Album
    let side: VinylSide
    let phase: RitualPhase
    let theme: TurntableTheme
    let tuning: TactileTuningConfig
    let platterAngleDegrees: Double
    let discPlacedOnPlatter: Bool
    let flipRotationDegrees: Double
    let lidCloseProgress: Double
    let tonearmResting: Bool
    let isNeedleLifted: Bool
    let isPlaying: Bool
    let currentTrack: TrackItem?
    let activeSideTrackIndex: Int
    let hoveredSideTrackIndex: Int?
    let currentTime: TimeInterval
    let currentDuration: TimeInterval
    let sideEndPromptVisible: Bool

    let onTapZoomScrub: () -> Void
    let onExitScrub: () -> Void
    let onBeginNeedleDrag: () -> Void
    let onUpdateNeedleDrag: (Int) -> Void
    let onEndNeedleDrop: (Int) -> Void
    let onTogglePlayPause: () -> Void
    let onFlipSide: () -> Void
    let onStopAndCloseLid: () -> Void
    let onReopenLid: () -> Void
    let onReturnToShelf: () -> Void
    let onOpenTuning: () -> Void
    let onUpdateMusicVolume: (Double) -> Void

    @State private var dragStartRadiusRatio: CGFloat? = nil

    private var isScrubbing: Bool {
        if case .trackScrubbing = phase { return true }
        return false
    }

    private var isLidClosed: Bool {
        if case .lidClosed = phase { return true }
        return false
    }

    private var sideTracks: [TrackItem] {
        album.tracks(for: side)
    }

    private var grooveGeometry: TrackGrooveGeometry {
        TrackGrooveGeometry(tracks: sideTracks)
    }

    private var trackProgress: Double {
        guard currentDuration > 0.01 else { return 0 }
        return max(0, min(1, currentTime / currentDuration))
    }

    private func targetRadiusRatio(forPlatterRadius platterRadius: CGFloat) -> CGFloat {
        if let hovered = hoveredSideTrackIndex, grooveGeometry.segments.indices.contains(hovered) {
            return grooveGeometry.segments[hovered].midRadiusRatio
        }
        return grooveGeometry.radiusRatio(forTrackIndex: activeSideTrackIndex, progress: trackProgress)
    }

    var body: some View {
        GeometryReader { geo in
            let deckWidth = min(geo.size.width - 24, 376)
            let deckHeight = deckWidth * 0.90
            let platterDiameter = deckWidth * 0.77
            let platterRadius = platterDiameter * 0.5
            let platterCenter = CGPoint(x: deckWidth * 0.43, y: deckHeight * 0.52)
            let pivot = CGPoint(x: deckWidth * 0.875, y: deckHeight * 0.22)
            let armLength = deckWidth * 0.395

            let activeRatio = targetRadiusRatio(forPlatterRadius: platterRadius)
            let armRotation: Double = tonearmResting
                ? -6.0
                : TrackGrooveGeometry.tonearmRotationDegrees(
                    radiusRatio: activeRatio,
                    platterCenter: platterCenter,
                    platterRadius: platterRadius,
                    pivot: pivot,
                    armLength: armLength
                )
            let stylusPoint = TrackGrooveGeometry.stylusPosition(
                pivot: pivot,
                armLength: armLength,
                rotationClockwiseFromDownDegrees: armRotation
            )

            VStack(spacing: 12) {
                // Top compact status bar
                headerBar
                    .opacity(isScrubbing ? 0.18 : 1.0)

                Spacer(minLength: 4)

                // Zoomable 2.5D Turntable Plinth Stage
                ZStack {
                    turntableChassis(
                        deckWidth: deckWidth,
                        deckHeight: deckHeight,
                        platterDiameter: platterDiameter,
                        platterCenter: platterCenter,
                        pivot: pivot,
                        armLength: armLength,
                        armRotation: armRotation,
                        stylusPoint: stylusPoint
                    )
                    .scaleEffect(
                        isScrubbing ? CGFloat(tuning.zoomScale) : 1.0,
                        anchor: UnitPoint(x: 0.74, y: 0.55)
                    )
                    .animation(
                        .spring(response: tuning.springResponse, dampingFraction: tuning.springDamping),
                        value: isScrubbing
                    )
                }
                .frame(width: deckWidth, height: deckHeight)
                .overlay(alignment: .top) {
                    if isScrubbing {
                        scrubBanner
                            .padding(.top, 8)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .overlay(alignment: .bottom) {
                    if sideEndPromptVisible && album.requiresTwoSides && !isScrubbing {
                        sideEndBanner
                            .padding(.bottom, 10)
                            .transition(.scale(scale: 0.92).combined(with: .opacity))
                    }
                }

                Spacer(minLength: 4)

                // Bottom hi-fi controls
                if isScrubbing {
                    scrubbingFooter
                        .transition(.opacity)
                } else if isLidClosed {
                    lidClosedFooter
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                } else {
                    playingControlsFooter
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
    }

    // MARK: - Turntable Plinth + Platter + Tonearm + Scrub Overlay

    private func turntableChassis(
        deckWidth: CGFloat,
        deckHeight: CGFloat,
        platterDiameter: CGFloat,
        platterCenter: CGPoint,
        pivot: CGPoint,
        armLength: CGFloat,
        armRotation: Double,
        stylusPoint: CGPoint
    ) -> some View {
        ZStack {
            // Plinth cabinet with physical wood/metal veneer & beveled edge chamfer
            PlinthTextureView(theme: theme, cornerRadius: 20)
                .frame(width: deckWidth, height: deckHeight)
                .shadow(color: Color.black.opacity(0.68), radius: 24, x: 0, y: 16)

            // Recessed platter well with felt slip-mat & rotating stroboscopic rim dots
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0x1A1816), Color(hex: 0x11100F)],
                            center: .center,
                            startRadius: platterDiameter * 0.08,
                            endRadius: platterDiameter * 0.52
                        )
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(theme.platterRimColor.opacity(0.75), lineWidth: 5.5)
                    )

                // Iconic rotating stroboscopic rim dots
                Canvas { context, size in
                    let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                    let ringRadius = min(size.width, size.height) * 0.5 - 2.8
                    let dotCount = 72
                    for i in 0..<dotCount {
                        let angle = Double(i) * (2.0 * .pi / Double(dotCount))
                        let x = center.x + CGFloat(cos(angle)) * ringRadius
                        let y = center.y + CGFloat(sin(angle)) * ringRadius
                        let dotSize: CGFloat = (i % 6 == 0) ? 2.1 : 1.3
                        let dotRect = CGRect(
                            x: x - dotSize * 0.5,
                            y: y - dotSize * 0.5,
                            width: dotSize,
                            height: dotSize
                        )
                        context.fill(
                            Path(ellipseIn: dotRect),
                            with: .color(theme.brassAccentColor.opacity(i % 6 == 0 ? 0.72 : 0.36))
                        )
                    }
                }
                .rotationEffect(.degrees(platterAngleDegrees))
            }
            .frame(width: platterDiameter + 14, height: platterDiameter + 14)
            .position(platterCenter)

            // Vinyl disc (animates dropping onto platter & 3D flipping between Side A / B)
            VinylDiscView(
                album: album,
                side: side,
                geometry: grooveGeometry,
                theme: theme,
                platterAngleDegrees: platterAngleDegrees,
                sheenIntensity: tuning.sheenIntensity,
                activeTrackIndex: activeSideTrackIndex,
                hoveredTrackIndex: hoveredSideTrackIndex,
                diameter: platterDiameter
            )
            .position(platterCenter)
            .scaleEffect(discPlacedOnPlatter ? 1.0 : 1.12)
            .offset(y: discPlacedOnPlatter ? 0 : -46)
            .opacity(discPlacedOnPlatter ? 1.0 : 0.0)
            .rotation3DEffect(
                .degrees(flipRotationDegrees),
                axis: (x: 0, y: 1, z: 0),
                perspective: 0.45
            )
            .contentShape(Circle())
            .onTapGesture {
                if case .playing = phase {
                    onTapZoomScrub()
                }
            }

            // Tonearm rest cradle on lower-right plinth
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(hex: 0x2C2A28))
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .strokeBorder(theme.brassAccentColor.opacity(0.5), lineWidth: 1)
                )
                .frame(width: 14, height: 10)
                .position(x: pivot.x + 12, y: pivot.y + armLength * 0.80)

            // Recessed brushed-metal tonearm mounting plate with 4 hex screws
            let mountSize = armLength * 0.42
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0x2B2927), Color(hex: 0x181716)],
                            center: .center,
                            startRadius: 2,
                            endRadius: mountSize * 0.52
                        )
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(theme.tonearmLightColor.opacity(0.28), lineWidth: 1.1)
                    )

                ForEach([45.0, 135.0, 225.0, 315.0], id: \.self) { deg in
                    let rad = deg * .pi / 180.0
                    let r = mountSize * 0.37
                    Circle()
                        .fill(theme.tonearmLightColor.opacity(0.55))
                        .frame(width: 3.4, height: 3.4)
                        .offset(x: CGFloat(cos(rad)) * r, y: CGFloat(sin(rad)) * r)
                }
            }
            .frame(width: mountSize, height: mountSize)
            .position(pivot)

            // S-curve Tonearm positioned around gimbal pivot
            let counterweightBack = armLength * 0.23
            let totalH = counterweightBack + armLength + 24
            let pivotYRatio = (counterweightBack + 12) / totalH
            let centerOffsetY = (0.5 - pivotYRatio) * totalH

            TonearmView(
                theme: theme,
                armLength: armLength,
                rotationDegrees: armRotation,
                isLifted: isNeedleLifted
            )
            .position(x: pivot.x, y: pivot.y + centerOffsetY)

            // Power LED & Strobe Start/Stop badge at lower-left plinth
            HStack(spacing: 8) {
                Circle()
                    .fill(isLidClosed ? Color.gray.opacity(0.35) : theme.ledGlowColor)
                    .frame(width: 7, height: 7)
                    .shadow(color: isLidClosed ? .clear : theme.ledGlowColor.opacity(0.85), radius: 5)
                Text(side.rawValue)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.65))
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Capsule().fill(Color.black.opacity(0.45)))
            .position(x: 54, y: deckHeight - 24)
            .onLongPressGesture(minimumDuration: 1.0) {
                onOpenTuning()
            }

            // Floating translucent track badge beside stylus during Zoom + Needle Scrub
            if isScrubbing {
                let displayIndex = hoveredSideTrackIndex ?? activeSideTrackIndex
                if sideTracks.indices.contains(displayIndex) {
                    let hoveredTrack = sideTracks[displayIndex]
                    floatingTrackBadge(index: displayIndex, track: hoveredTrack)
                        .position(
                            x: max(92, stylusPoint.x - 76),
                            y: max(46, stylusPoint.y - 26)
                        )
                        .transition(.opacity.combined(with: .scale(scale: 0.9)))
                }

                // High-precision horizontal drag overlay spanning the zoomed platter/arm zone
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                if dragStartRadiusRatio == nil {
                                    dragStartRadiusRatio = targetRadiusRatio(forPlatterRadius: platterDiameter * 0.5)
                                    onBeginNeedleDrag()
                                }
                                let startRatio = dragStartRadiusRatio ?? TrackGrooveGeometry.outerPlayableRatio
                                // Dragging right moves outward toward Track 1; dragging left moves inward toward inner tracks.
                                let sensitivity: CGFloat = 1.0 / (deckWidth * 0.52)
                                let nextRatio = max(
                                    TrackGrooveGeometry.innerPlayableRatio,
                                    min(TrackGrooveGeometry.outerPlayableRatio, startRatio + value.translation.width * sensitivity)
                                )
                                let nextTrackIdx = grooveGeometry.trackIndex(forRadiusRatio: nextRatio)
                                onUpdateNeedleDrag(nextTrackIdx)
                            }
                            .onEnded { _ in
                                let finalIdx = hoveredSideTrackIndex ?? activeSideTrackIndex
                                dragStartRadiusRatio = nil
                                onEndNeedleDrop(finalIdx)
                            }
                    )
            }

            // Smoked Acrylic Dust Cover overlay
            AcrylicDustCoverView(
                width: deckWidth - 10,
                height: deckHeight - 10,
                closeProgress: lidCloseProgress
            )
            .onTapGesture {
                if isLidClosed {
                    onReopenLid()
                }
            }
        }
        .frame(width: deckWidth, height: deckHeight)
    }

    private func floatingTrackBadge(index: Int, track: TrackItem) -> some View {
        HStack(spacing: 6) {
            Text(String(format: "%02d", index + 1))
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(theme.brassAccentColor)
            Text("·")
                .foregroundStyle(Color.white.opacity(0.45))
            Text(track.title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.white)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.76))
                .overlay(Capsule().strokeBorder(theme.brassAccentColor.opacity(0.65), lineWidth: 1))
        )
        .shadow(color: Color.black.opacity(0.5), radius: 8, y: 3)
        // Counter-scale slightly so text stays razor sharp inside the zoomed deck
        .scaleEffect(CGFloat(1.0 / max(1.1, tuning.zoomScale * 0.85)))
    }

    // MARK: - Header & Banners

    private var headerBar: some View {
        HStack {
            Button(action: onReturnToShelf) {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .semibold))
                    Text("唱片架")
                        .font(.system(size: 14, weight: .medium))
                }
                .foregroundStyle(Color.white.opacity(0.86))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(Color.white.opacity(0.08)))
            }

            Spacer()

            HStack(spacing: 6) {
                Circle()
                    .fill(theme.ledGlowColor)
                    .frame(width: 6, height: 6)
                Text(phase.statusLabel)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.85))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.white.opacity(0.07)))

            Spacer()

            AirPlayRouteButton(tintColor: UIColor(theme.brassAccentColor))
                .frame(width: 34, height: 34)
                .background(Circle().fill(Color.white.opacity(0.08)))
        }
    }

    private var scrubBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "hand.draw.fill")
                .foregroundStyle(theme.brassAccentColor)
            Text("按住并左右拖动唱针跨越音轨 · 松手落针")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.75))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
        )
    }

    private var sideEndBanner: some View {
        Button(action: onFlipSide) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 13, weight: .semibold))
                Text("\(side.shortLabel) 已播完 · 轻点翻至 \(side.opposite.shortLabel)")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(Color.black)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(Capsule().fill(theme.brassAccentColor))
            .shadow(color: Color.black.opacity(0.45), radius: 10, y: 4)
        }
    }

    // MARK: - Footers

    private var scrubbingFooter: some View {
        Button(action: onExitScrub) {
            Text("取消移针并返回全景")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.78))
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(Capsule().fill(Color.white.opacity(0.10)))
        }
        .padding(.bottom, 10)
    }

    private var lidClosedFooter: some View {
        VStack(spacing: 12) {
            Text("\(album.title) · 防尘盖已合上")
                .font(.system(size: 15, weight: .semibold, design: .serif))
                .foregroundStyle(Color.white.opacity(0.9))

            HStack(spacing: 14) {
                Button(action: onReopenLid) {
                    Label("掀盖继续播放", systemImage: "play.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.black)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 11)
                        .background(Capsule().fill(theme.brassAccentColor))
                }

                Button(action: onReturnToShelf) {
                    Text("收起回架")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.85))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 11)
                        .background(Capsule().fill(Color.white.opacity(0.10)))
                }
            }
        }
        .padding(.bottom, 12)
    }

    private var playingControlsFooter: some View {
        VStack(spacing: 14) {
            // Track metadata + groove progress
            VStack(spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(currentTrack?.title ?? album.title)
                        .font(.system(size: 19, weight: .bold, design: .serif))
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                    Spacer()
                    Text("\(formatTime(currentTime)) / \(formatTime(currentDuration))")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.60))
                }

                HStack {
                    Text("\(album.artist) · \(album.title)")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.white.opacity(0.62))
                        .lineLimit(1)
                    Spacer()
                    Text("曲目 \(activeSideTrackIndex + 1)/\(max(1, sideTracks.count))")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(theme.brassAccentColor)
                }

                // Smooth progress bar
                GeometryReader { barGeo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.12))
                        Capsule()
                            .fill(theme.brassAccentColor)
                            .frame(width: max(4, barGeo.size.width * CGFloat(trackProgress)))
                    }
                }
                .frame(height: 3.5)
                .padding(.top, 2)
            }

            // Primary tactile action row
            HStack(spacing: 12) {
                Button(action: onTapZoomScrub) {
                    VStack(spacing: 4) {
                        Image(systemName: "scope")
                            .font(.system(size: 16, weight: .semibold))
                        Text("移针切歌")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(Color.white)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.09)))
                }
                .disabled(!isPlaying && phase != .playing(album))

                Button(action: onTogglePlayPause) {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Color.black)
                        .frame(width: 58, height: 50)
                        .background(RoundedRectangle(cornerRadius: 14).fill(theme.brassAccentColor))
                }

                if album.requiresTwoSides {
                    Button(action: onFlipSide) {
                        VStack(spacing: 4) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 16, weight: .semibold))
                            Text("翻至\(side.opposite.shortLabel)")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .foregroundStyle(Color.white)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.09)))
                    }
                }

                Button(action: onStopAndCloseLid) {
                    VStack(spacing: 4) {
                        Image(systemName: "square.fill")
                            .font(.system(size: 14, weight: .semibold))
                        Text("停播合盖")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(Color.white)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.09)))
                }
            }

            // Compact inline music volume slider (App Store 4.2 compliance)
            HStack(spacing: 10) {
                Image(systemName: "speaker.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.5))
                Slider(
                    value: Binding(
                        get: { tuning.musicVolume },
                        set: { onUpdateMusicVolume($0) }
                    ),
                    in: 0...1
                )
                .tint(theme.brassAccentColor)
                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.5))
            }
            .padding(.horizontal, 4)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.09), lineWidth: 1)
                )
        )
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
