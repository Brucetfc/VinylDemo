import SwiftUI
import UIKit

/// Renders the physical walnut veneer or brushed aluminum plinth surface texture
/// with studio edge vignette and fallback gradient.
struct PlinthTextureView: View {
    let theme: TurntableTheme
    let cornerRadius: CGFloat

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [theme.plinthPrimaryColor, theme.plinthSecondaryColor],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if let url = AudioSessionManager.resourceURL(
                named: theme.plinthTextureName,
                ext: "png",
                subdirectory: "Textures"
            ),
               let uiImage = UIImage(contentsOfFile: url.path) {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .opacity(theme.plinthTextureOpacity)
                    .blendMode(.softLight)
            }

            // Warm top-left studio light & subtle bottom-right shadow depth
            LinearGradient(
                colors: [
                    Color.white.opacity(0.08),
                    Color.clear,
                    Color.black.opacity(0.28)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.22),
                            theme.plinthBorderColor.opacity(0.60),
                            Color.black.opacity(0.55)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.6
                )
        )
    }
}
