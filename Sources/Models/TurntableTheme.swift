import SwiftUI

extension Color {
    /// Initializes a `Color` from a 24-bit RGB hex integer, e.g. `0xD4A853`.
    init(hex: UInt, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

/// Abstracted theme configuration for turntable plinth, tonearm, disc sheen, and surface crackle.
/// Phase 1–3 ships with `classicWalnut` unlocked; additional themes are pre-modeled for Phase 4 StoreKit 2 IAP.
struct TurntableTheme: Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let isPremium: Bool

    let roomTopHex: UInt
    let roomBottomHex: UInt
    let plinthPrimaryHex: UInt
    let plinthSecondaryHex: UInt
    let plinthBorderHex: UInt
    let platterRimHex: UInt
    let vinylBaseHex: UInt
    let grooveSheenHex: UInt
    let gapHighlightHex: UInt
    let tonearmLightHex: UInt
    let tonearmDarkHex: UInt
    let brassAccentHex: UInt
    let ledGlowHex: UInt
    let crackleGainMultiplier: Float
    let plinthTextureName: String
    let plinthTextureOpacity: Double

    var roomTopColor: Color { Color(hex: roomTopHex) }
    var roomBottomColor: Color { Color(hex: roomBottomHex) }
    var plinthPrimaryColor: Color { Color(hex: plinthPrimaryHex) }
    var plinthSecondaryColor: Color { Color(hex: plinthSecondaryHex) }
    var plinthBorderColor: Color { Color(hex: plinthBorderHex) }
    var platterRimColor: Color { Color(hex: platterRimHex) }
    var vinylBaseColor: Color { Color(hex: vinylBaseHex) }
    var grooveSheenColor: Color { Color(hex: grooveSheenHex) }
    var gapHighlightColor: Color { Color(hex: gapHighlightHex) }
    var tonearmLightColor: Color { Color(hex: tonearmLightHex) }
    var tonearmDarkColor: Color { Color(hex: tonearmDarkHex) }
    var brassAccentColor: Color { Color(hex: brassAccentHex) }
    var ledGlowColor: Color { Color(hex: ledGlowHex) }

    /// Free default theme: classic dark walnut studio plinth with brushed aluminum and champagne brass.
    static let classicWalnut = TurntableTheme(
        id: "classic_walnut",
        name: "经典黑胡桃木",
        subtitle: "默认免费典藏质感 · 温润黑胶底噪",
        isPremium: false,
        roomTopHex: 0x161210,
        roomBottomHex: 0x0B0908,
        plinthPrimaryHex: 0x3D281D,
        plinthSecondaryHex: 0x261811,
        plinthBorderHex: 0x5A3D2D,
        platterRimHex: 0x9C9488,
        vinylBaseHex: 0x101012,
        grooveSheenHex: 0x242327,
        gapHighlightHex: 0x625B52,
        tonearmLightHex: 0xDFDBD4,
        tonearmDarkHex: 0x6D6862,
        brassAccentHex: 0xD4A853,
        ledGlowHex: 0xF59E0B,
        crackleGainMultiplier: 1.0,
        plinthTextureName: "texture_walnut_plinth",
        plinthTextureOpacity: 0.65
    )

    /// Phase 4 preview theme: industrial anodized silver deck.
    static let industrialSilver = TurntableTheme(
        id: "industrial_silver",
        name: "银灰拉丝工业风",
        subtitle: "Pro 买断主题预览 · 阳极氧化铝底座",
        isPremium: true,
        roomTopHex: 0x14171C,
        roomBottomHex: 0x0A0C0F,
        plinthPrimaryHex: 0x343942,
        plinthSecondaryHex: 0x20242B,
        plinthBorderHex: 0x58606E,
        platterRimHex: 0xBCC3CE,
        vinylBaseHex: 0x111317,
        grooveSheenHex: 0x2A2F38,
        gapHighlightHex: 0x737D8D,
        tonearmLightHex: 0xE7ECF3,
        tonearmDarkHex: 0x78808D,
        brassAccentHex: 0x9BC4E2,
        ledGlowHex: 0x38BDF8,
        crackleGainMultiplier: 0.75,
        plinthTextureName: "texture_brushed_metal",
        plinthTextureOpacity: 0.60
    )

    /// Phase 4 preview theme: smoked amber translucent vinyl.
    static let smokedAmber = TurntableTheme(
        id: "smoked_amber",
        name: "琥珀透胶典藏版",
        subtitle: "Pro 买断主题预览 · 暖棕彩胶盘面",
        isPremium: true,
        roomTopHex: 0x1A130D,
        roomBottomHex: 0x0D0906,
        plinthPrimaryHex: 0x4A2E19,
        plinthSecondaryHex: 0x2D1A0D,
        plinthBorderHex: 0x744B2A,
        platterRimHex: 0xBFA482,
        vinylBaseHex: 0x24140A,
        grooveSheenHex: 0x4E2B12,
        gapHighlightHex: 0xA87643,
        tonearmLightHex: 0xE8D8BE,
        tonearmDarkHex: 0x8B7152,
        brassAccentHex: 0xF2B84B,
        ledGlowHex: 0xFB923C,
        crackleGainMultiplier: 1.2,
        plinthTextureName: "texture_walnut_plinth",
        plinthTextureOpacity: 0.52
    )

    static let catalog: [TurntableTheme] = [
        .classicWalnut,
        .industrialSilver,
        .smokedAmber
    ]
}
