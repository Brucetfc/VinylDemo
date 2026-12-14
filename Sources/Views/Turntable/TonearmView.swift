import SwiftUI

/// Sculpted S-curve brushed-aluminum tonearm with dynamic 2.5D lifted shadow.
struct TonearmView: View {
    let theme: TurntableTheme
    let armLength: CGFloat
    let rotationDegrees: Double
    let isLifted: Bool

    var body: some View {
        let baseSize = armLength * 0.34
        let counterweightBack = armLength * 0.23
        let totalHeight = counterweightBack + armLength + 24
        let totalWidth = baseSize * 1.6

        let pivotYRatio = (counterweightBack + 12) / totalHeight
        let pivotAnchor = UnitPoint(x: 0.5, y: pivotYRatio)

        ZStack {
            // Gimbal pivot base + counterweight + S-arm + headshell
            Canvas { context, size in
                let pivot = CGPoint(x: size.width * 0.5, y: size.height * pivotYRatio)
                let tip = CGPoint(x: pivot.x, y: pivot.y + armLength)

                // Counterweight cylinder behind pivot
                let cwRect = CGRect(
                    x: pivot.x - baseSize * 0.24,
                    y: pivot.y - counterweightBack * 0.85,
                    width: baseSize * 0.48,
                    height: counterweightBack * 0.52
                )
                let cwPath = Path(roundedRect: cwRect, cornerRadius: 4)
                context.fill(
                    cwPath,
                    with: .linearGradient(
                        Gradient(colors: [theme.tonearmDarkColor, theme.brassAccentColor, theme.tonearmDarkColor]),
                        startPoint: CGPoint(x: cwRect.minX, y: cwRect.midY),
                        endPoint: CGPoint(x: cwRect.maxX, y: cwRect.midY)
                    )
                )
                // Knurled counterweight calibration ring
                let cwBand = CGRect(
                    x: cwRect.minX + 1,
                    y: cwRect.maxY - 4.5,
                    width: cwRect.width - 2,
                    height: 2.5
                )
                context.fill(Path(cwBand), with: .color(Color.black.opacity(0.45)))

                // Rear stub shaft
                var stub = Path()
                stub.move(to: CGPoint(x: pivot.x, y: pivot.y - counterweightBack * 0.88))
                stub.addLine(to: pivot)
                context.stroke(stub, with: .color(theme.tonearmLightColor), lineWidth: 5.2)

                // S-curve brushed aluminum arm wand from pivot to headshell collar
                let neck = CGPoint(x: tip.x + 2, y: tip.y - 24)
                var wand = Path()
                wand.move(to: pivot)
                wand.addCurve(
                    to: neck,
                    control1: CGPoint(x: pivot.x + baseSize * 0.32, y: pivot.y + armLength * 0.35),
                    control2: CGPoint(x: pivot.x - baseSize * 0.24, y: pivot.y + armLength * 0.68)
                )
                context.stroke(
                    wand,
                    with: .linearGradient(
                        Gradient(colors: [theme.tonearmDarkColor, theme.tonearmLightColor, theme.tonearmDarkColor]),
                        startPoint: CGPoint(x: pivot.x - 10, y: pivot.y),
                        endPoint: CGPoint(x: pivot.x + 12, y: neck.y)
                    ),
                    style: StrokeStyle(lineWidth: 5.5, lineCap: .round)
                )
                // Specular hairline highlight along top of S-curve tube
                context.stroke(
                    wand,
                    with: .color(Color.white.opacity(0.38)),
                    style: StrokeStyle(lineWidth: 1.4, lineCap: .round)
                )

                // Matte black headshell + finger lift + twin mounting screws + brass cartridge
                let shellRect = CGRect(x: tip.x - 7, y: tip.y - 26, width: 14, height: 24)
                let shellPath = Path(roundedRect: shellRect, cornerRadius: 3)
                context.fill(shellPath, with: .color(Color(hex: 0x22201E)))
                context.stroke(shellPath, with: .color(theme.tonearmLightColor.opacity(0.45)), lineWidth: 0.9)

                // Twin cartridge mounting screws
                for sx in [tip.x - 3.0, tip.x + 3.0] {
                    let screw = CGRect(x: sx - 1.1, y: tip.y - 16, width: 2.2, height: 2.2)
                    context.fill(Path(ellipseIn: screw), with: .color(theme.tonearmLightColor.opacity(0.85)))
                }

                // Finger lift lever on right side of headshell
                var lift = Path()
                lift.move(to: CGPoint(x: shellRect.maxX - 1, y: shellRect.midY))
                lift.addQuadCurve(
                    to: CGPoint(x: shellRect.maxX + 10, y: shellRect.midY - 5),
                    control: CGPoint(x: shellRect.maxX + 7, y: shellRect.midY + 2)
                )
                context.stroke(lift, with: .color(theme.brassAccentColor), lineWidth: 2.2)

                // Diamond stylus point
                let stylusRect = CGRect(x: tip.x - 2.2, y: tip.y - 2.5, width: 4.4, height: 5)
                context.fill(Path(ellipseIn: stylusRect), with: .color(theme.brassAccentColor))

                // Gimbal bearing housing ring over pivot
                let gimbalOuter = CGRect(
                    x: pivot.x - baseSize * 0.34,
                    y: pivot.y - baseSize * 0.34,
                    width: baseSize * 0.68,
                    height: baseSize * 0.68
                )
                context.fill(Path(ellipseIn: gimbalOuter), with: .color(Color(hex: 0x242220)))
                context.stroke(Path(ellipseIn: gimbalOuter), with: .color(theme.tonearmLightColor.opacity(0.5)), lineWidth: 1.5)

                // Anti-skate calibration tick marks around gimbal housing
                for tickIdx in 0..<8 {
                    let ang = -2.2 + Double(tickIdx) * 0.35
                    let rIn = baseSize * 0.26
                    let rOut = baseSize * 0.32
                    var tick = Path()
                    tick.move(to: CGPoint(x: pivot.x + CGFloat(cos(ang)) * rIn, y: pivot.y + CGFloat(sin(ang)) * rIn))
                    tick.addLine(to: CGPoint(x: pivot.x + CGFloat(cos(ang)) * rOut, y: pivot.y + CGFloat(sin(ang)) * rOut))
                    context.stroke(tick, with: .color(theme.brassAccentColor.opacity(0.65)), lineWidth: 1.0)
                }

                let gimbalInner = gimbalOuter.insetBy(dx: baseSize * 0.14, dy: baseSize * 0.14)
                context.fill(
                    Path(ellipseIn: gimbalInner),
                    with: .radialGradient(
                        Gradient(colors: [theme.tonearmLightColor, theme.tonearmDarkColor]),
                        center: pivot,
                        startRadius: 1,
                        endRadius: baseSize * 0.25
                    )
                )
            }
            .frame(width: totalWidth, height: totalHeight)
            .scaleEffect(isLifted ? 1.045 : 1.0, anchor: pivotAnchor)
            .shadow(
                color: Color.black.opacity(isLifted ? 0.62 : 0.45),
                radius: isLifted ? 14 : 4,
                x: isLifted ? 9 : 2,
                y: isLifted ? 18 : 4
            )
            .rotationEffect(.degrees(rotationDegrees), anchor: pivotAnchor)
        }
        .frame(width: totalWidth, height: totalHeight)
        .allowsHitTesting(false)
    }
}
