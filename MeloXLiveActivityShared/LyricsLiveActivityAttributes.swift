import Foundation

nonisolated enum LyricsLiveActivityCompactTextSize:
    String,
    Codable,
    Hashable,
    CaseIterable,
    Identifiable,
    Sendable {
    case small
    case standard
    case large

    var id: Self { self }

    var pointSize: Double {
        switch self {
        case .small: 10
        case .standard: 12
        case .large: 14
        }
    }
}

nonisolated struct LyricsLiveActivityPresentation: Codable, Hashable, Sendable {
    let showsArtwork: Bool
    let showsNextLyric: Bool
    let showsProgress: Bool
    let scrollsCompactText: Bool
    let compactTextSize: LyricsLiveActivityCompactTextSize
    let scrollSpeed: Double
    let scrollPause: TimeInterval
}

