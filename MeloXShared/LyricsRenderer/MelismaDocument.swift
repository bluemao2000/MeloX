import Foundation

/// iOS 16 replacement for the MelismaKit document model.
///
/// MelismaKit requires iOS 18+, so it is removed from the iOS 16 build and
/// `MelismaLyricsSurface` now renders through the built-in Apple Music
/// lyrics view instead. This type keeps the former
/// `LyricsDocument(lines:)` initializer signature so any remaining call
/// sites keep compiling; it simply carries the source lines.
struct LyricsDocument {
    let lines: [LyricLine]

    @MainActor init(lines: [LyricLine]) {
        self.lines = lines
    }
}
