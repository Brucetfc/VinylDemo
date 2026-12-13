import SwiftUI
import UIKit

/// Loads a bundled album cover PNG cleanly with a warm fallback gradient if an asset is missing.
struct AlbumCoverArt: View {
    let album: Album

    var body: some View {
        if let url = AudioSessionManager.resourceURL(
            named: album.coverImageName,
            ext: "png",
            subdirectory: "Covers"
        ),
           let uiImage = UIImage(contentsOfFile: url.path) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            LinearGradient(
                colors: [Color(hex: album.labelPrimaryHex), Color(hex: album.labelSecondaryHex)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay {
                VStack(spacing: 6) {
                    Text(album.title)
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .foregroundStyle(Color.white)
                    Text(album.artist)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.white.opacity(0.8))
                }
                .padding()
            }
        }
    }
}
