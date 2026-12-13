import Foundation

/// Anti-fatigue ritual verbosity mode.
enum RitualMode: String, CaseIterable, Identifiable {
    case full = "完整仪式"
    case quick = "轻度快捷"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .full:
            return "拆塑封 · 抽唱片 · 放盘 · 落针全链路"
        case .quick:
            return "跳过开封抽碟 · 0.3s 快速落针直达播放"
        }
    }
}

/// Complete state machine for the vinyl listening ritual.
enum RitualPhase: Equatable {
    case shelf
    case unwrapping(Album)
    case drawingDisc(Album)
    case placingOnPlatter(Album)
    case loweringNeedle(Album)
    case playing(Album)
    case trackScrubbing(Album)
    case flippingSide(Album, targetSide: VinylSide)
    case closingLid(Album)
    case lidClosed(Album)

    var activeAlbum: Album? {
        switch self {
        case .shelf:
            return nil
        case .unwrapping(let album),
             .drawingDisc(let album),
             .placingOnPlatter(let album),
             .loweringNeedle(let album),
             .playing(let album),
             .trackScrubbing(let album),
             .flippingSide(let album, _),
             .closingLid(let album),
             .lidClosed(let album):
            return album
        }
    }

    /// Cutscenes that can be interrupted immediately via double-tap anywhere.
    var isInterruptibleCutscene: Bool {
        switch self {
        case .unwrapping,
             .drawingDisc,
             .placingOnPlatter,
             .loweringNeedle,
             .flippingSide,
             .closingLid:
            return true
        case .shelf, .playing, .trackScrubbing, .lidClosed:
            return false
        }
    }

    /// True when the turntable deck itself is the active visual stage.
    var showsTurntableDeck: Bool {
        switch self {
        case .placingOnPlatter,
             .loweringNeedle,
             .playing,
             .trackScrubbing,
             .flippingSide,
             .closingLid,
             .lidClosed:
            return true
        case .shelf, .unwrapping, .drawingDisc:
            return false
        }
    }

    /// Human-readable status pill text shown on the deck.
    var statusLabel: String {
        switch self {
        case .shelf: return "唱片架"
        case .unwrapping: return "撕开塑封"
        case .drawingDisc: return "抽出唱片"
        case .placingOnPlatter: return "置于转盘"
        case .loweringNeedle: return "缓缓落针"
        case .playing: return "正在播放"
        case .trackScrubbing: return "移针选曲"
        case .flippingSide(_, let targetSide): return "翻至 \(targetSide.rawValue)"
        case .closingLid: return "合上防尘盖"
        case .lidClosed: return "已停播合盖"
        }
    }
}
