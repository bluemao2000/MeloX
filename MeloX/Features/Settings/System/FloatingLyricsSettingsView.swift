import SwiftUI

struct FloatingLyricsSettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var floatingLyrics: FloatingLyricsController

    var body: some View {
        let preferences = settings.floatingLyrics

        Form {
            Section {
                LabeledContent(
                    L10n.string("ui.settings.floating_lyrics.pip"),
                    value: floatingLyrics.isSupported
                        ? L10n.string("ui.common.supported")
                        : L10n.string("ui.common.unsupported")
                )

                Toggle("ui.settings.floating_lyrics.player_button", isOn: $settings.floatingLyrics.showsPlayerButton)
                if !preferences.showsPlayerButton {
                    Toggle("ui.settings.floating_lyrics.airplay_slot", isOn: $settings.floatingLyrics.movesAirPlay)
                }
            }

            Section {
                Toggle(
                    "ui.settings.floating_lyrics.show_translation",
                    isOn: $settings.floatingLyrics.showsTranslation
                )
                Toggle(
                    "ui.settings.floating_lyrics.show_next",
                    isOn: $settings.floatingLyrics.showsNextLine
                )

                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent("ui.settings.floating_lyrics.opacity", value: L10n.percent(preferences.backgroundOpacity))
                    Slider(value: $settings.floatingLyrics.backgroundOpacity, in: 0...1, step: 0.05)
                        .accessibilityLabel("ui.settings.floating_lyrics.opacity")
                }

                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent(
                        L10n.string("ui.settings.floating_lyrics.text_size"),
                        value: L10n.percent(preferences.fontScale)
                    )
                    Slider(
                        value: $settings.floatingLyrics.fontScale,
                        in: FloatingLyricsPreferences.fontScaleRange,
                        step: 0.05
                    )
                    .accessibilityLabel("ui.settings.floating_lyrics.text_size.accessibility")
                }
            } header: {
                Text("ui.common.display")
            } footer: {
                Text("ui.settings.floating_lyrics.display.footer")
            }

            if preferences.showsPlayerButton {
                Section {
                    Label(
                        "ui.settings.floating_lyrics.usage.description",
                        systemImage: "pip"
                    )
                } header: {
                    Text("ui.settings.floating_lyrics.usage.section")
                }
            }
        }
        .navigationTitle("ui.settings.catalog.floating.title")
        .navigationBarTitleDisplayMode(.inline)
    }
}
