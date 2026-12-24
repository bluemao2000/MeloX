import Foundation

// iOS 16 port: Live Activity / widget extension is cut from the first
// build (unsigned IPA via TrollStore), so the controller is a no-op stub
// keeping PlayerStore's call sites unchanged.

struct LyricsLiveActivitySnapshot: Equatable {
    let songID: Int
    let title: String
    let subtitle: String
    let compactText: String
    let compactScrollDistance: Double
    let nextLyric: String?
    let artworkURL: URL?
    let presentation: LyricsLiveActivityPresentation
    let isPlaying: Bool
    let playbackPosition: TimeInterval
    let duration: TimeInterval
    let staleDate: Date?
}

@MainActor
final class LyricsLiveActivityController {
    func synchronize(with snapshot: LyricsLiveActivitySnapshot?) {
        // No-op in the iOS 16 build.
    }
}
