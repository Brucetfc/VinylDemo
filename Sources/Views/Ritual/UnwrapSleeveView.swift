import SwiftUI

/// Interactive shrink-wrap tearing ritual for sealed albums, powered by `plasticWrapCrinkle` Metal shader,
/// CoreHaptics resistance ticks, and independent cellophane Foley audio.
struct UnwrapSleeveView: View {
    let album: Album
    let theme: TurntableTheme
    let haptics: HapticEngine
    let foley: FoleySoundEngine
    let onComplete: () -> Void
    let onBack: () -> Void

    @State private var tearProgress: Double = 0
    @State private var crinklePhase: Double = 0
    @State private var lastTickStep: Int = -1
    @State private var isCompleted: Bool = false

    var body: some View {
        VStack(spacing: 22) {
            // Top bar
            HStack {
                Button(action: onBack) {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left")
                        Text("唱片架")
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.85))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
                }
                Spacer()
                Text("新唱片未开封")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.brassAccentColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(theme.brassAccentColor.opacity(0.14)))
            }
            .padding(.horizontal, 18)

            Spacer()

            // Album Sleeve + Interactive Shrink-Wrap Film
            GeometryReader { geo in
                let cardSize = min(geo.size.width - 36, 310.0)

                ZStack {
                    // Matte cardboard jacket underneath
                    AlbumCoverArt(album: album)
                        .frame(width: cardSize, height: cardSize)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                        )
                        .shadow(color: Color.black.opacity(0.62), radius: 22, y: 14)

                    // Cellophane shrink-wrap film layer with Metal crease shader
                    if !isCompleted {
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(0.16),
                                            Color.white.opacity(0.05),
                                            Color.white.opacity(0.14)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .colorEffect(
                                    ShaderLibrary.plasticWrapCrinkle(
                                        .float2(Float(cardSize), Float(cardSize)),
                                        .float(Float(tearProgress)),
                                        .float(Float(crinklePhase))
                                    )
                                )
                                .mask(
                                    HStack(spacing: 0) {
                                        Color.clear
                                            .frame(width: cardSize * CGFloat(min(1.0, tearProgress)))
                                        Color.black
                                    }
                                )

                            // Golden tear-strip tab sliding with progress
                            if tearProgress < 0.96 {
                                VStack(spacing: 0) {
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(theme.brassAccentColor)
                                        .frame(width: 14, height: 34)
                                        .overlay(
                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundStyle(Color.black)
                                        )
                                        .shadow(color: Color.black.opacity(0.45), radius: 4)
                                    Rectangle()
                                        .fill(theme.brassAccentColor.opacity(0.55))
                                        .frame(width: 2)
                                }
                                .offset(x: cardSize * CGFloat(tearProgress) - 7)
                            }
                        }
                        .frame(width: cardSize, height: cardSize)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .frame(width: cardSize, height: cardSize)
                .position(x: geo.size.width * 0.5, y: geo.size.height * 0.5)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 4)
                        .onChanged { value in
                            guard !isCompleted else { return }
                            let next = max(tearProgress, min(1.0, Double(value.translation.width / (cardSize * 0.78))))
                            if next > tearProgress {
                                tearProgress = next
                                crinklePhase = next * 4.5
                                let step = Int(next * 10.0)
                                if step > lastTickStep {
                                    lastTickStep = step
                                    haptics.playPlasticTearTick(progress: next)
                                    foley.play(.plasticCrinkle, gain: 0.72)
                                }
                                if next >= 0.72 {
                                    finishUnwrap()
                                }
                            }
                        }
                        .onEnded { _ in
                            guard !isCompleted else { return }
                            if tearProgress >= 0.65 {
                                finishUnwrap()
                            } else {
                                withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
                                    tearProgress = 0
                                    crinklePhase = 0
                                    lastTickStep = -1
                                }
                            }
                        }
                )
            }
            .frame(height: 330)

            // Title & Gesture Prompt
            VStack(spacing: 8) {
                Text(album.title)
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .foregroundStyle(Color.white)
                Text("\(album.artist) · \(album.year)")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.white.opacity(0.65))

                HStack(spacing: 8) {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(theme.brassAccentColor)
                    Text("向右滑动撕开唱片塑封")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.88))
                }
                .padding(.top, 10)

                // Quick fallback button for one-handed convenience
                Button(action: finishUnwrap) {
                    Text("轻点直接拆封")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.55))
                        .padding(.top, 4)
                }
            }

            Spacer()
        }
    }

    private func finishUnwrap() {
        guard !isCompleted else { return }
        isCompleted = true
        withAnimation(.spring(response: 0.40, dampingFraction: 0.80)) {
            tearProgress = 1.0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            onComplete()
        }
    }
}
