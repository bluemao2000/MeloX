import SwiftUI

/// Keeps runtime lyric runs in one attributed string. Repeated Text interpolation
/// nests localization work inside every character and stalls layout on long lines.
///
/// On iOS 16 there is no `TextRenderer` to consume the timing/placement
/// attributes, so they stay in the `AttributedString` as
/// `LyricTimingAttributeKey` / `LyricPlacementAttributeKey` values and the
/// renderers bake per-run foreground colors from them at display time
/// (`LyricGlowTextRenderer.styledText`, `LyricRomanizationTextRenderer`).
struct LyricAttributedText {
    private(set) var content: AttributedString

    init(verbatim source: String) {
        content = AttributedString(source)
    }

    init(content: AttributedString) {
        self.content = content
    }

    mutating func append(_ fragment: Self) {
        content.append(fragment.content)
    }

    func customAttribute(_ timing: LyricTimingTextAttribute) -> Self {
        var result = self
        result.content[LyricTimingAttributeKey.self] = timing
        return result
    }

    func customAttribute(_ placement: LyricRubyPlacementTextAttribute) -> Self {
        var result = self
        result.content[LyricPlacementAttributeKey.self] = placement
        return result
    }

    /// Plain text without timing colors, for layout-stable rendering.
    var text: Text {
        Text(content)
    }
}

extension View {
    /// Formerly registered the iOS 26 `AttributedTextFormattingDefinition`
    /// that let custom attributes reach `TextRenderer`. On iOS 16 the
    /// attributes are read directly from the `AttributedString`, so this
    /// is a no-op kept for source compatibility with existing call sites.
    func lyricTextAttributes() -> some View {
        self
    }
}
