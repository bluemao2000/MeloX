import SwiftUI

/// Pronunciation karaoke reveal, iOS 16 edition.
///
/// Formerly a `TextRenderer` (iOS 18); now it bakes per-run foreground
/// colors into the romanization `AttributedString` the same way
/// `LyricGlowTextRenderer.styledText` does for the primary lyric. Ruby
/// text deliberately omits blur, glow, lift, and scale so only the
/// gray-to-white sweep animates. Horizontal ruby placement offsets are
/// dropped (no per-run drawing hooks on iOS 16), so transliteration
/// tokens flow at their natural widths.
struct LyricRomanizationTextRenderer {
    var playbackTime: TimeInterval
    let unplayedOpacity: Double
    let focusOpacityEndpoints: LyricFocusOpacityEndpoints?
    let revealFeatherWidth: CGFloat?
    let lineFinishProgressAnimationDuration: TimeInterval?
    let trailingVisualOverflow: CGFloat
    let appliesTimingEffects: Bool
    var timingEffectsStrength: Double

    var animatableData: AnimatablePair<Double, Double> {
        get {
            AnimatablePair(
                playbackTime,
                timingEffectsStrength
            )
        }
        set {
            playbackTime = newValue.first
            timingEffectsStrength = newValue.second
        }
    }

    /// Retained for source compatibility; the attributed-string renderer
    /// needs no extra display padding.
    var displayPadding: EdgeInsets {
        EdgeInsets(
            top: 0,
            leading: 0,
            bottom: 0,
            trailing: max(trailingVisualOverflow, 0)
        )
    }

    func styledText(
        _ content: AttributedString,
        baseColor: Color
    ) -> AttributedString {
        var result = content
        let effectsStrength = effectiveTimingEffectsStrength
        let runs = Array(content.runs)
        for run in runs {
            let opacity: Double
            if effectsStrength <= 0 {
                opacity = 1
            } else if let timing = run[LyricTimingAttributeKey.self],
                      !timing.isWhitespace {
                let progress = playedProgress(for: timing)
                let unplayed = unplayedOpacity(
                    effectsStrength: effectsStrength
                )
                opacity = unplayed + (1 - unplayed) * progress
            } else {
                opacity = unplayedOpacity(
                    effectsStrength: effectsStrength
                )
            }
            result[run.range].foregroundColor =
                baseColor.opacity(min(max(opacity, 0), 1))
        }
        return result
    }

    private func unplayedOpacity(effectsStrength: Double) -> Double {
        if let focusOpacityEndpoints {
            return focusOpacityEndpoints.relativeUpcomingOpacity(
                at: effectsStrength
            )
        }
        let normalizedUnplayedOpacity = min(
            max(unplayedOpacity, 0),
            1
        )
        return 1
            - (1 - normalizedUnplayedOpacity) * effectsStrength
    }

    private func playedProgress(
        for timing: LyricTimingTextAttribute
    ) -> Double {
        LyricHighlightRevealProgress.progress(
            playbackTime: playbackTime,
            timing: timing,
            // Transliteration shares the source line's progression but never
            // opts into MeloX's synthetic long-tone emphasis path.
            detectionMode: .character,
            durationThreshold: .greatestFiniteMagnitude,
            lineFinishProgressAnimationDuration:
                lineFinishProgressAnimationDuration
        )
    }

    private var effectiveTimingEffectsStrength: Double {
        guard appliesTimingEffects else { return 0 }
        return min(max(timingEffectsStrength, 0), 1)
    }
}
