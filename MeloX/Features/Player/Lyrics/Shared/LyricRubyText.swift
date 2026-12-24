import SwiftUI

/// Renders the supplemental transliteration stream only. The primary lyric is
/// owned by `SynchronizedLyricText`, keeping its wrapping and animation tree
/// stable when pronunciation is shown or hidden.
struct LyricRubyText: View {
    let rows: [LyricRubyRow]
    let romanizationFontSize: CGFloat
    let fontWeight: LyricsFontWeight
    let primaryColor: Color
    let romanizationOpacity: Double
    let staticRomanizationOpacity: Double
    let alignment: SynchronizedLyricTextAlignment
    /// Extra height Apple reserves after each Core Text visual line. The
    /// parent owns the separate primary-to-transliteration spacing.
    let lineHeightAdjustment: CGFloat
    let playbackTime: TimeInterval
    let rendererStyle: LyricGlowTextRenderer.Style
    let appliesTimingEffects: Bool
    let timingEffectsStrength: Double

    var body: some View {
        VStack(
            alignment: alignment.horizontalAlignment,
            spacing: max(lineHeightAdjustment, 0)
        ) {
            ForEach(rows) { row in
                romanizationView(for: row)
                    .frame(
                        maxWidth: .infinity,
                        alignment: alignment.frameAlignment
                    )
            }
        }
        .accessibilityHidden(true)
    }

    private func romanizationView(
        for row: LyricRubyRow
    ) -> some View {
        let baseColor = primaryColor.opacity(
            appliesTimingEffects && row.hasTimedContent
                ? romanizationOpacity
                : staticRomanizationOpacity
        )
        let renderer = LyricRomanizationTextRenderer(
            playbackTime: playbackTime,
            unplayedOpacity:
                rendererStyle.unplayedOpacity,
            focusOpacityEndpoints:
                rendererStyle.focusOpacityEndpoints,
            revealFeatherWidth:
                rendererStyle
                    .lineProgressionGradientFeather,
            lineFinishProgressAnimationDuration:
                rendererStyle
                    .lineFinishProgressAnimationDuration,
            trailingVisualOverflow:
                row.romanizationTrailingVisualOverflow,
            appliesTimingEffects:
                appliesTimingEffects
                    && row.hasTimedContent,
            timingEffectsStrength:
                timingEffectsStrength
        )
        return Text(
            renderer.styledText(
                row.romanizationText.content,
                baseColor: baseColor
            )
        )
        .font(
            .system(
                size: romanizationFontSize,
                weight: fontWeight.swiftUIWeight
            )
        )
        .foregroundStyle(baseColor)
        .multilineTextAlignment(.leading)
        .fixedSize()
        .transaction { $0.animation = nil }
        .padding(.trailing, row.romanizationTrailingVisualOverflow)
        .frame(width: row.width, alignment: alignment.frameAlignment)
    }
}
