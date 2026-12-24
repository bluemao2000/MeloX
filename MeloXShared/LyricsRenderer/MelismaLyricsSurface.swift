import Combine
import SwiftUI

/// iOS 16 replacement for the MelismaKit-backed lyrics surface.
///
/// MelismaKit requires iOS 18+, so on iOS 16 this surface keeps the exact
/// initializer signature its callers already use and delegates rendering
/// to the built-in `AppleMusicLyricsView` (逐行滚动 + 当前行高亮 + 逐字
/// 变色 via the attributed-string renderer). Melisma-only presentation
/// details (its own blur/glow/emphasis model, tap/long-press callbacks)
/// are approximated by the Apple Music view's own behavior:
/// `foreground` / `allowsBlur` are accepted but not applied, and
/// `onShareLyric` is not invoked (the delegate presents its own share
/// sheet on long press).
struct MelismaLyricsSurface: View {
    let lines: [LyricLine]
    let player: PlayerStore
    let settings: AppSettings
    let active: Bool
    let foreground: Color
    var allowsBlur = true
    #if os(macOS)
    var viewportWidth: CGFloat
    var compact: Bool
    #endif
    var horizontalPadding: Double? = nil
    var isInterfaceHidden = false
    var onInterfaceVisibilityChange: ((Bool) -> Void)? = nil
    var onShareLyric: ((LyricLine) -> Void)? = nil

    @State private var highlightedLyricID: LyricLine.ID?

    #if os(iOS)
    init(
        lines: [LyricLine],
        player: PlayerStore,
        settings: AppSettings,
        active: Bool,
        foreground: Color,
        allowsBlur: Bool = true,
        horizontalPadding: Double? = nil,
        isInterfaceHidden: Bool = false,
        onInterfaceVisibilityChange: ((Bool) -> Void)? = nil,
        onShareLyric: ((LyricLine) -> Void)? = nil
    ) {
        self.lines = lines
        self.player = player
        self.settings = settings
        self.active = active
        self.foreground = foreground
        self.allowsBlur = allowsBlur
        self.horizontalPadding = horizontalPadding
        self.isInterfaceHidden = isInterfaceHidden
        self.onInterfaceVisibilityChange = onInterfaceVisibilityChange
        self.onShareLyric = onShareLyric
        _highlightedLyricID = State(
            initialValue: Self.highlightedLyricID(
                lines: lines,
                player: player,
                settings: settings
            )
        )
    }
    #else
    init(
        lines: [LyricLine],
        player: PlayerStore,
        settings: AppSettings,
        active: Bool,
        foreground: Color,
        allowsBlur: Bool = true,
        viewportWidth: CGFloat,
        compact: Bool,
        horizontalPadding: Double? = nil,
        isInterfaceHidden: Bool = false,
        onInterfaceVisibilityChange: ((Bool) -> Void)? = nil,
        onShareLyric: ((LyricLine) -> Void)? = nil
    ) {
        self.lines = lines
        self.player = player
        self.settings = settings
        self.active = active
        self.foreground = foreground
        self.allowsBlur = allowsBlur
        self.viewportWidth = viewportWidth
        self.compact = compact
        self.horizontalPadding = horizontalPadding
        self.isInterfaceHidden = isInterfaceHidden
        self.onInterfaceVisibilityChange = onInterfaceVisibilityChange
        self.onShareLyric = onShareLyric
        _highlightedLyricID = State(
            initialValue: Self.highlightedLyricID(
                lines: lines,
                player: player,
                settings: settings
            )
        )
    }
    #endif

    var body: some View {
        content
            .onReceive(
                player.$progress
                    .map { _ in
                        Self.highlightedLyricID(
                            lines: lines,
                            player: player,
                            settings: settings
                        )
                    }
                    .removeDuplicates()
            ) { lyricID in
                highlightedLyricID = lyricID
            }
            .onChange(of: lines) { newLines in
                highlightedLyricID = Self.highlightedLyricID(
                    lines: newLines,
                    player: player,
                    settings: settings
                )
            }
    }

    @ViewBuilder
    private var content: some View {
        #if os(iOS)
        AppleMusicLyricsView(
            lyrics: lines,
            errorMessage: nil,
            highlightedLyricID: highlightedLyricID,
            isActive: active,
            isInterfaceHidden: isInterfaceHidden,
            onInterfaceVisibilityChange: onInterfaceVisibilityChange
        )
        .environmentObject(player)
        .environmentObject(settings)
        // The Melisma host widened the surface by the horizontal padding
        // and let MelismaKit inset its text; restore that inset here so
        // the delegate's own layout lands where callers expect.
        .padding(.horizontal, CGFloat(horizontalPadding ?? 0))
        #else
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                ForEach(lines) { line in
                    Text(verbatim: line.text)
                        .foregroundStyle(
                            foreground.opacity(
                                line.id == highlightedLyricID ? 1 : 0.45
                            )
                        )
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                }
            }
            .padding(.horizontal, CGFloat(horizontalPadding ?? 20))
            .padding(.vertical, 24)
        }
        #endif
    }

    private static func highlightedLyricID(
        lines: [LyricLine],
        player: PlayerStore,
        settings: AppSettings
    ) -> LyricLine.ID? {
        let advance = settings.effectiveLyricsAdvanceTime(for: lines)
        return LyricPlaybackTimeline.position(
            at: max(0, player.estimatedProgress() + advance),
            in: lines
        ).highlightedLyricID
    }
}
