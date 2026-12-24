import Foundation
import Combine

@MainActor
final class FloatingLyricsPreferences : ObservableObject {
    static let fontScaleRange = 0.75...1.35
    static let defaultFontScale = 1.0

    private enum Key {
        static let showsPlayerButton = "floatingLyrics.showsPlayerButton"
        static let movesAirPlay = "floatingLyrics.movesAirPlay"
        static let showsTranslation = "floatingLyrics.showsTranslation"
        static let showsNextLine = "floatingLyrics.showsNextLine"
        static let backgroundOpacity = "floatingLyrics.backgroundOpacity"
        static let fontScale = "floatingLyrics.fontScale"
    }

    @Published var showsPlayerButton: Bool {
        didSet { defaults.set(showsPlayerButton, forKey: Key.showsPlayerButton) }
    }

    @Published var movesAirPlay: Bool {
        didSet { defaults.set(movesAirPlay, forKey: Key.movesAirPlay) }
    }

    @Published var usesAirPlaySlot: Bool { !showsPlayerButton && movesAirPlay }

    @Published var showsTranslation: Bool {
        didSet {
            defaults.set(showsTranslation, forKey: Key.showsTranslation)
        }
    }

    @Published var showsNextLine: Bool {
        didSet {
            defaults.set(showsNextLine, forKey: Key.showsNextLine)
        }
    }

    @Published var backgroundOpacity: Double {
        didSet { defaults.set(backgroundOpacity, forKey: Key.backgroundOpacity) }
    }

    @Published var fontScale: Double {
        didSet {
            defaults.set(fontScale, forKey: Key.fontScale)
        }
    }


    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        backgroundOpacity = defaults.object(forKey: Key.backgroundOpacity) as? Double ?? 1
        showsPlayerButton = defaults.object(forKey: Key.showsPlayerButton) as? Bool ?? true
        movesAirPlay = defaults.bool(forKey: Key.movesAirPlay)
        showsTranslation = defaults.object(
            forKey: Key.showsTranslation
        ) as? Bool ?? true
        showsNextLine = defaults.object(
            forKey: Key.showsNextLine
        ) as? Bool ?? true

        let storedFontScale = defaults.object(
            forKey: Key.fontScale
        ) as? Double ?? Self.defaultFontScale
        fontScale = min(
            max(storedFontScale, Self.fontScaleRange.lowerBound),
            Self.fontScaleRange.upperBound
        )
    }

    func reset() {
        showsPlayerButton = true
        movesAirPlay = false
        showsTranslation = true
        showsNextLine = true
        backgroundOpacity = 1
        fontScale = Self.defaultFontScale
    }
}
