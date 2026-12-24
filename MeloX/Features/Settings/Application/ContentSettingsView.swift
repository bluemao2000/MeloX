import SwiftUI

struct ContentSettingsView: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        let recognition = settings.songRecognition

        Form {
            Section("ui.settings.content.section.discovery") {
                Picker("ui.settings.content.album_region", selection: $settings.musicArea) {
                    Text("ui.region.all").tag("ALL")
                    Text("ui.region.china").tag("ZH")
                    Text("ui.region.europe_america").tag("EA")
                    Text("ui.region.korea").tag("KR")
                    Text("ui.region.japan").tag("JP")
                }

                Toggle("ui.settings.content.show_play_count", isOn: $settings.showPlayCount)
            }

            Section {
                Picker("ui.recognition.source", selection: $settings.songRecognition.audioSource) {
                    ForEach(SongRecognitionAudioSource.availableCases) { source in
                        Text(source.title).tag(source)
                    }
                }
                Picker(
                    "ui.settings.content.recognition_duration",
                    selection: $settings.songRecognition.duration
                ) {
                    ForEach(
                        SongRecognitionDuration.allCases
                    ) { duration in
                        Text(
                            L10n.joined(
                                [duration.title, duration.detail],
                                separatorKey:
                                    "ui.common.metadata_separator"
                            )
                        )
                        .tag(duration)
                    }
                }
            } header: {
                Text("ui.settings.content.section.recognition")
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text(recognition.audioSource.detail)
                    if !SongRecognitionAudioSource.availableCases.contains(.systemAudio) {
                        Text("ui.recognition.system_audio_availability")
                    }
                    if recognition.duration.isContinuous {
                        Text("ui.settings.content.recognition.footer.continuous")
                    } else {
                        Text("ui.settings.content.recognition.footer.limited")
                    }
                }
            }
        }
        .navigationTitle("ui.settings.content.title")
        .navigationBarTitleDisplayMode(.inline)
    }
}
