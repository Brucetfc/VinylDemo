import SwiftUI

/// Semi-transparent smoked acrylic dust cover with rear metal hinges and Metal optical reflections.
struct AcrylicDustCoverView: View {
    let width: CGFloat
    let height: CGFloat
    let closeProgress: Double

    var body: some View {
        let tiltDegrees = -68.0 * (1.0 - closeProgress)
        let opacity = 0.08 + 0.92 * closeProgress

        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.16),
                            Color(hex: 0x94A3B8).opacity(0.08),
                            Color.white.opacity(0.12)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.45), Color.white.opacity(0.14)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.4
                        )
                )
                .colorEffect(
                    ShaderLibrary.acrylicCoverReflection(
                        .float2(Float(width), Float(height)),
                        .float(Float(closeProgress)),
                        .float(0.88)
                    )
                )

            // Rear brushed chrome hinge brackets
            HStack {
                hingeBracket
                Spacer()
                hingeBracket
            }
            .padding(.horizontal, width * 0.14)
            .offset(y: -3)
        }
        .frame(width: width, height: height)
        .opacity(opacity)
        .rotation3DEffect(
            .degrees(tiltDegrees),
            axis: (x: 1, y: 0, z: 0),
            anchor: .top,
            perspective: 0.45
        )
        .allowsHitTesting(closeProgress > 0.85)
    }

    private var hingeBracket: some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(
                LinearGradient(
                    colors: [Color(hex: 0xD4D4D8), Color(hex: 0x52525B)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: 28, height: 8)
    }
}
