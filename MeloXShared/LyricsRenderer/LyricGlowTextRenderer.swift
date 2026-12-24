import SwiftUI

/// Per-character timing carried inside an `AttributedString` run.
///
/// iOS 16 has no `TextRenderer` / `Text.customAttribute` (both iOS 18), so
/// the timing metadata that used to travel through `TextAttribute` now
/// travels as a plain `AttributedStringKey` value and the karaoke reveal is
/// baked into run foreground colors at render time (see `styledText`).
nonisolated struct LyricTimingTextAttribute: Hashable, Sendable {
    let startTime: TimeInterval
    let endTime: TimeInterval
    let syllableStartTime: TimeInterval
    let syllableEndTime: TimeInterval
    let characterIndex: Int
    let characterCount: Int
    let wordStartTime: TimeInterval
    let wordEndTime: TimeInterval
    let wordCharacterIndex: Int
    let wordCharacterCount: Int
    let usesWordTimingForLongTone: Bool
    let isWhitespace: Bool
}

nonisolated enum LyricTimingAttributeKey: AttributedStringKey {
    typealias Value = LyricTimingTextAttribute
    static let name = "MeloX.lyricTiming"
}

nonisolated enum LyricPlacementAttributeKey: AttributedStringKey {
    typealias Value = LyricRubyPlacementTextAttribute
    static let name = "MeloX.lyricPlacement"
}

struct LyricFocusOpacityEndpoints: Equatable, Sendable {
    let deselected: Double
    let selected: Double
    let selectedUpcoming: Double

    func relativeUpcomingOpacity(at progress: Double) -> Double {
        let progress = Self.unit(progress)
        let outer = deselected + (selected - deselected) * progress
        let upcoming = deselected
            + (selectedUpcoming - deselected) * progress
        guard outer > 0 else { return 0 }
        return Self.unit(upcoming / outer)
    }

    private static func unit(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return min(max(value, 0), 1)
    }
}

/// iOS 16 replacement for the former `TextRenderer` karaoke renderer.
///
/// The public shape (type name, `Style`, `LayoutConfiguration`, memberwise
/// initializer, `animatableData`, `displayPadding`) is unchanged so callers
/// keep constructing it the same way; instead of `.textRenderer(...)` they
/// render `Text(renderer.styledText(content, baseColor:))`.
///
/// Degradations versus the TextRenderer version, by design:
/// - The reveal is per-run opacity interpolation instead of a horizontal
///   gradient front sweeping across each glyph. Characters still light up
///   one by one in time with the syllable timing.
/// - Glow, long-tone expansion/lift, unplayed blur, and ruby horizontal
///   run offsets are dropped (no per-run drawing hooks on iOS 16). The
///   corresponding `Style` fields are retained for source compatibility.
struct LyricGlowTextRenderer {
    struct Style: Equatable, Sendable {
        let glowRadius: CGFloat
        let glowOpacity: Double
        let glowsLongSyllablesOnly: Bool
        let longSyllableDetectionMode:
            LyricsLongSyllableDetectionMode
        let longSyllableDurationThreshold: TimeInterval
        let unplayedOpacity: Double
        let focusOpacityEndpoints: LyricFocusOpacityEndpoints?
        let maximumUnplayedBlurRadius: CGFloat
        let playedRise: CGFloat
        let maximumLongSyllableScale: CGFloat
        let longSyllableExpansionPadding: CGFloat
        let highlightGradientWidth: CGFloat
        let lineProgressionGradientFeather: CGFloat?
        let highlightGradientReduction: CGFloat
        let lineFinishProgressAnimationDuration: TimeInterval?
        let liftMode: LyricsLiftMode
    }

    struct LayoutConfiguration: Equatable, Sendable {
        let width: CGFloat?
        let centersLines: Bool
        let trailsLines: Bool
        let trailingVisualOverflow: CGFloat

        init(
            width: CGFloat?,
            centersLines: Bool,
            trailsLines: Bool = false,
            trailingVisualOverflow: CGFloat = 0
        ) {
            self.width = width
            self.centersLines = centersLines
            self.trailsLines = trailsLines
            self.trailingVisualOverflow = trailingVisualOverflow
        }
    }

    static let glowTailDuration: TimeInterval = 0.55

    var playbackTime: TimeInterval
    let style: Style
    let layoutConfiguration: LayoutConfiguration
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
    /// draws inside the normal text bounds and needs no extra padding.
    var displayPadding: EdgeInsets {
        EdgeInsets()
    }

    /// Returns `content` with a foreground color baked into every run:
    /// played characters at full `baseColor`, upcoming characters dimmed
    /// to the style's unplayed opacity, and the character currently being
    /// sung interpolated between the two by its reveal progress.
    func styledText(
        _ content: AttributedString,
        baseColor: Color
    ) -> AttributedString {
        var result = content
        let effectsStrength = effectiveTimingEffectsStrength
        // Collect first: mutating run attributes while iterating the runs
        // view would invalidate the iteration.
        let runs = Array(content.runs)
        for run in runs {
            let opacity: Double
            if effectsStrength <= 0 {
                opacity = 1
            } else if let timing = run[LyricTimingAttributeKey.self],
                      !timing.isWhitespace {
                let progress = LyricHighlightRevealProgress.progress(
                    playbackTime: playbackTime,
                    timing: timing,
                    detectionMode: style.longSyllableDetectionMode,
                    durationThreshold: style.longSyllableDurationThreshold,
                    lineFinishProgressAnimationDuration:
                        style.lineFinishProgressAnimationDuration
                )
                let unplayed = unplayedOpacity(
                    effectsStrength: effectsStrength
                )
                opacity = unplayed + (1 - unplayed) * progress
            } else if run[LyricTimingAttributeKey.self] != nil {
                // Timed whitespace stays at the unplayed opacity, matching
                // the old renderer's treatment; it is invisible either way.
                opacity = unplayedOpacity(
                    effectsStrength: effectsStrength
                )
            } else {
                opacity = 1
            }
            result[run.range].foregroundColor =
                baseColor.opacity(min(max(opacity, 0), 1))
        }
        return result
    }

    private func unplayedOpacity(effectsStrength: Double) -> Double {
        if let endpoints = style.focusOpacityEndpoints {
            return endpoints.relativeUpcomingOpacity(
                at: effectsStrength
            )
        }
        let unplayedOpacity = min(max(style.unplayedOpacity, 0), 1)
        return 1 - (1 - unplayedOpacity) * effectsStrength
    }

    private var effectiveTimingEffectsStrength: Double {
        guard appliesTimingEffects else { return 0 }
        return min(max(timingEffectsStrength, 0), 1)
    }
}
