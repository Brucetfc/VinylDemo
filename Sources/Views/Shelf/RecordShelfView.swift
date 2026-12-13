import SwiftUI

/// Listening room record shelf displaying built-in CC0 vinyl albums, seal state, and ritual mode selector.
struct RecordShelfView: View {
    let albums: [Album]
    let unsealedAlbumIDs: Set<String>
    @Binding var ritualMode: RitualMode
    let theme: TurntableTheme
    let onSelectAlbum: (Album) -> Void
    let onOpenTuning: () -> Void

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                // Header
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("VINYL RITUAL")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .tracking(2.0)
                            .foregroundStyle(theme.brassAccentColor)
                        Text("黑胶唱片架")
                            .font(.system(size: 30, weight: .bold, design: .serif))
                            .foregroundStyle(Color.white)
                    }

                    Spacer()

                    Button(action: onOpenTuning) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(theme.brassAccentColor)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(Color.white.opacity(0.08)))
                    }
                    .accessibilityLabel("手感调参面板")
                }

                // Anti-fatigue ritual mode switcher (Full vs Quick)
                VStack(alignment: .leading, spacing: 8) {
                    Picker("仪式感模式", selection: $ritualMode) {
                        ForEach(RitualMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    Text(ritualMode.subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.white.opacity(0.58))
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                        )
                )

                // Album Cards
                VStack(spacing: 16) {
                    ForEach(albums) { album in
                        let isSealed = !unsealedAlbumIDs.contains(album.id)
                        Button {
                            onSelectAlbum(album)
                        } label: {
                            albumRowCard(album: album, isSealed: isSealed)
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Subtle gesture guide card
                HStack(spacing: 10) {
                    Image(systemName: "hand.tap.fill")
                        .foregroundStyle(theme.brassAccentColor)
                    Text("提示：三指轻点屏幕随时呼出实时手感调参面板；过场动画期间双击屏幕可直接跳过。")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.white.opacity(0.55))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
    }

    private func albumRowCard(album: Album, isSealed: Bool) -> some View {
        HStack(spacing: 16) {
            // Album Sleeve Thumbnail with peeking vinyl edge
            ZStack(alignment: .trailing) {
                Circle()
                    .fill(Color(hex: 0x111113))
                    .frame(width: 82, height: 82)
                    .overlay(
                        Circle()
                            .fill(Color(hex: album.labelPrimaryHex))
                            .frame(width: 26, height: 26)
                    )
                    .offset(x: isSealed ? 0 : 12)

                AlbumCoverArt(album: album)
                    .frame(width: 90, height: 90)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay {
                        if isSealed {
                            // Subtle cellophane sheen indicator
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.20), Color.clear, Color.white.opacity(0.14)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                                )
                        }
                    }
                    .shadow(color: Color.black.opacity(0.5), radius: 8, y: 4)
            }
            .frame(width: 104, alignment: .leading)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    if isSealed {
                        badge("未拆封", color: theme.brassAccentColor)
                    } else {
                        badge("已开封", color: Color.white.opacity(0.45))
                    }
                    if album.requiresTwoSides {
                        badge("Side A/B", color: Color(hex: 0x67B7C4))
                    }
                }

                Text(album.title)
                    .font(.system(size: 18, weight: .bold, design: .serif))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)

                Text("\(album.artist) · \(album.year)")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.white.opacity(0.66))
                    .lineLimit(1)

                Text("\(album.genre) · \(album.tracks.count) 首")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.46))
            }

            Spacer()

            Image(systemName: "play.circle.fill")
                .font(.system(size: 26))
                .foregroundStyle(theme.brassAccentColor.opacity(0.9))
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.08), Color.white.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
                )
        )
    }

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(Capsule().fill(color.opacity(0.16)))
    }
}
