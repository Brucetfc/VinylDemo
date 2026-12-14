import SwiftUI

/// Interactive physical ritual for sliding the 180g vinyl record out of its matte cardboard jacket.
struct DrawDiscView: View {
    let album: Album
    let theme: TurntableTheme
    let haptics: HapticEngine
    let foley: FoleySoundEngine
    let onComplete: () -> Void
    let onBack: () -> Void

    @State private var pullProgress: Double = 0.14
    @State private var lastFrictionStep: Int = 0
    @State private var isCompleted: Bool = false

    var body: some View {
        VStack(spacing: 22) {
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
                Text("抽出黑胶唱片")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.brassAccentColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(theme.brassAccentColor.opacity(0.14)))
            }
            .padding(.horizontal, 18)

            Spacer()

            GeometryReader { geo in
                let sleeveSize = min(geo.size.width * 0.56, 236.0)
                let discDiameter = sleeveSize * 0.94
                let baseLeftX = (geo.size.width - sleeveSize) * 0.34
                let discOffsetX = sleeveSize * CGFloat(0.10 + pullProgress * 0.82)

                ZStack(alignment: .leading) {
                    // Sliding black vinyl disc with Side A center label peeking out right side
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color(hex: 0x202024), theme.vinylBaseColor],
                                    center: .center,
                                    startRadius: discDiameter * 0.16,
                                    endRadius: discDiameter * 0.5
                                )
                            )
                            .overlay(
                                Circle()
                                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 1.2)
                            )

                        // Concentric sheen rings hint
                        ForEach([CGFloat(0.42), 0.58, 0.74, 0.88], id: \.self) { ratio in
                            Circle()
                                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
                                .frame(width: discDiameter * ratio, height: discDiameter * ratio)
                        }

                        // Center label
                        Circle()
                            .fill(Color(hex: album.labelPrimaryHex))
                            .frame(width: discDiameter * 0.33, height: discDiameter * 0.33)
                            .overlay(
                                Circle()
                                    .fill(Color(hex: 0x151412))
                                    .frame(width: discDiameter * 0.05, height: discDiameter * 0.05)
                            )
                    }
                    .frame(width: discDiameter, height: discDiameter)
                    .shadow(color: Color.black.opacity(0.55), radius: 14, x: 4, y: 10)
                    .offset(x: baseLeftX + discOffsetX, y: 0)

                    // Matte Cardboard Sleeve on top
                    AlbumCoverArt(album: album)
                        .frame(width: sleeveSize, height: sleeveSize)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                        )
                        .shadow(color: Color.black.opacity(0.65), radius: 18, x: 6, y: 10)
                        .offset(x: baseLeftX, y: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 4)
                        .onChanged { value in
                            guard !isCompleted else { return }
                            let delta = Double(value.translation.width / (sleeveSize * 0.82))
                            let next = max(0.14, min(1.0, 0.14 + delta))
                            pullProgress = next
                            let step = Int(next * 8.0)
                            if step > lastFrictionStep {
                                lastFrictionStep = step
                                haptics.playSleeveFriction(intensity: 0.28)
                                if step == 2 {
                                    foley.play(.sleeveSlide, gain: 0.72)
                                }
                            }
                            if next >= 0.78 {
                                finishDraw()
                            }
                        }
                        .onEnded { _ in
                            guard !isCompleted else { return }
                            if pullProgress >= 0.65 {
                                finishDraw()
                            } else {
                                withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                                    pullProgress = 0.14
                                    lastFrictionStep = 0
                                }
                            }
                        }
                )
            }
            .frame(height: 290)

            VStack(spacing: 8) {
                Text(album.title)
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .foregroundStyle(Color.white)
                Text("共 \(album.tracks.count) 首曲目\(album.requiresTwoSides ? " · Side A / B 双面唱片" : "")")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.white.opacity(0.65))

                HStack(spacing: 8) {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(theme.brassAccentColor)
                    Text("向右抽出黑胶放到唱盘上")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.88))
                }
                .padding(.top, 10)

                Button(action: finishDraw) {
                    Text("轻点直接放盘")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.55))
                        .padding(.top, 4)
                }
            }

            Spacer()
        }
    }

    private func finishDraw() {
        guard !isCompleted else { return }
        isCompleted = true
        withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
            pullProgress = 1.0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            onComplete()
        }
    }
}
