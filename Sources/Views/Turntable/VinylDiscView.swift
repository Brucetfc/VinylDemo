import SwiftUI

/// Renders the physical 180g vinyl record with duration-proportional concentric track bands,
/// luminous inter-track gaps, vintage Side A/B center paper label, and Metal anisotropic sheen.
struct VinylDiscView: View {
    let album: Album
    let side: VinylSide
    let geometry: TrackGrooveGeometry
    let theme: TurntableTheme
    let platterAngleDegrees: Double
    let sheenIntensity: Double
    let activeTrackIndex: Int?
    let hoveredTrackIndex: Int?
    let diameter: CGFloat

    private var angleRadians: Float {
        Float(platterAngleDegrees * .pi / 180.0)
    }

    var body: some View {
        ZStack {
            // Concentric vinyl grooves & proportional track bands
            Canvas { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let maxR = min(size.width, size.height) * 0.5

                // Outer 180g beveled vinyl body
                let discRect = CGRect(
                    x: center.x - maxR,
                    y: center.y - maxR,
                    width: maxR * 2,
                    height: maxR * 2
                )
                context.fill(Path(ellipseIn: discRect), with: .color(theme.vinylBaseColor))

                // Subtle outer lead-in bevel ring
                let rimPath = Path(
                    ellipseIn: discRect.insetBy(dx: maxR * 0.025, dy: maxR * 0.025)
                )
                context.stroke(
                    rimPath,
                    with: .color(Color.white.opacity(0.08)),
                    lineWidth: max(1, maxR * 0.014)
                )

                // Draw each song's grooved band + micro-grooves + luminous blank gap ring
                for seg in geometry.segments {
                    let outerR = seg.outerRadiusRatio * maxR
                    let innerR = seg.innerRadiusRatio * maxR
                    let gapInnerR = seg.gapInnerRatio * maxR

                    let isHovered = hoveredTrackIndex == seg.sideTrackIndex
                    let isActive = activeTrackIndex == seg.sideTrackIndex

                    // Highlight hovered/active band subtly for tactile feedback
                    if isHovered || isActive {
                        let midR = (outerR + innerR) * 0.5
                        let bandWidth = max(2, outerR - innerR)
                        let highlightRect = CGRect(
                            x: center.x - midR,
                            y: center.y - midR,
                            width: midR * 2,
                            height: midR * 2
                        )
                        let opacity = isHovered ? 0.24 : 0.08
                        context.stroke(
                            Path(ellipseIn: highlightRect),
                            with: .color(theme.brassAccentColor.opacity(opacity)),
                            lineWidth: bandWidth
                        )
                    }

                    // Fine concentric micro-grooves inside song band
                    let stepPx: CGFloat = 2.6
                    var r = innerR + 1.5
                    var toggle = false
                    while r < outerR - 1.0 {
                        let gRect = CGRect(
                            x: center.x - r,
                            y: center.y - r,
                            width: r * 2,
                            height: r * 2
                        )
                        let grooveColor = toggle
                            ? theme.grooveSheenColor.opacity(0.65)
                            : Color.black.opacity(0.50)
                        context.stroke(Path(ellipseIn: gRect), with: .color(grooveColor), lineWidth: 0.9)
                        toggle.toggle()
                        r += stepPx
                    }

                    // Luminous blank gap ring between tracks (per spec 2.2)
                    if seg.sideTrackIndex < geometry.segments.count - 1 {
                        let gapMidR = (innerR + gapInnerR) * 0.5
                        let gapStrokeW = max(1.8, innerR - gapInnerR)
                        let gapRect = CGRect(
                            x: center.x - gapMidR,
                            y: center.y - gapMidR,
                            width: gapMidR * 2,
                            height: gapMidR * 2
                        )
                        context.stroke(
                            Path(ellipseIn: gapRect),
                            with: .color(theme.gapHighlightColor.opacity(0.46)),
                            lineWidth: gapStrokeW
                        )
                        // Extra fine specular catch-light in center of gap
                        context.stroke(
                            Path(ellipseIn: gapRect),
                            with: .color(Color.white.opacity(0.14)),
                            lineWidth: 0.8
                        )
                    }
                }

                // Run-out deadwax zone around center label
                let deadwaxMid = maxR * 0.345
                let deadwaxRect = CGRect(
                    x: center.x - deadwaxMid,
                    y: center.y - deadwaxMid,
                    width: deadwaxMid * 2,
                    height: deadwaxMid * 2
                )
                context.stroke(
                    Path(ellipseIn: deadwaxRect),
                    with: .color(theme.gapHighlightColor.opacity(0.26)),
                    lineWidth: maxR * 0.045
                )
            }
            .frame(width: diameter, height: diameter)
            .clipShape(Circle())
            .colorEffect(
                ShaderLibrary.vinylAnisotropicSheen(
                    .float2(Float(diameter), Float(diameter)),
                    .float(angleRadians),
                    .float(Float(sheenIntensity)),
                    .float(0.35),
                    .float(0.95)
                )
            )

            // Center paper label (rotates physically with platter)
            centerLabelView
                .rotationEffect(.degrees(platterAngleDegrees))
        }
        .frame(width: diameter, height: diameter)
        .shadow(color: Color.black.opacity(0.55), radius: 14, x: 0, y: 8)
    }

    private var centerLabelView: some View {
        let labelSize = diameter * 0.325
        let primary = Color(hex: album.labelPrimaryHex)
        let secondary = Color(hex: album.labelSecondaryHex)

        return ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [secondary.opacity(0.92), primary],
                        center: .center,
                        startRadius: labelSize * 0.06,
                        endRadius: labelSize * 0.52
                    )
                )

            // Subtle archival label border ring
            Circle()
                .strokeBorder(Color.white.opacity(0.35), lineWidth: 1.2)
                .padding(labelSize * 0.07)

            VStack(spacing: 1.5) {
                Text(side.rawValue)
                    .font(.system(size: max(7, labelSize * 0.095), weight: .heavy, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(Color.black.opacity(0.75))

                Text(album.title.uppercased())
                    .font(.system(size: max(6.5, labelSize * 0.088), weight: .bold, design: .serif))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .foregroundStyle(Color.black.opacity(0.85))
                    .padding(.horizontal, labelSize * 0.14)

                Spacer()
                    .frame(height: labelSize * 0.24)

                Text("33⅓ RPM · STEREO")
                    .font(.system(size: max(5.5, labelSize * 0.068), weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.black.opacity(0.65))
            }
            .padding(.vertical, labelSize * 0.12)

            // Brushed brass center spindle hole collar
            Circle()
                .fill(theme.brassAccentColor.opacity(0.85))
                .frame(width: labelSize * 0.16, height: labelSize * 0.16)
            Circle()
                .fill(Color(hex: 0x1B1917))
                .frame(width: labelSize * 0.085, height: labelSize * 0.085)
        }
        .frame(width: labelSize, height: labelSize)
        .clipShape(Circle())
    }
}
