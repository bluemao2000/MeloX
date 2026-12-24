import Foundation
import SwiftUI

@main
struct MeloXApp: App {
    @Environment(\.scenePhase) private var scenePhase

    @StateObject private var settings: AppSettings
    @StateObject private var api: NeteaseAPI
    @StateObject private var library: LibraryStore
    @StateObject private var cloud: CloudMusicStore
    @StateObject private var downloads: DownloadStore
    @StateObject private var player: PlayerStore
    @State private var phoneWatchSync: PhoneWatchSyncService
    @StateObject private var listenTogether: ListenTogetherStore
    @StateObject private var lyrics: LyricsStore
    @StateObject private var floatingLyrics: FloatingLyricsController
    @StateObject private var lyricsNotifications:
        LyricsNotificationController
    @StateObject private var screenAwakeCoordinator: ScreenAwakeCoordinator
    @StateObject private var releaseNotes: AppReleaseNotesStore
    @State private var isLowPowerModeEnabled = ProcessInfo.processInfo.isLowPowerModeEnabled

    init() {
        let settings = AppSettings()
        #if DEBUG && targetEnvironment(simulator)
        if MeloXDesignPreview.isEnabled {
            settings.hasCompletedOnboarding = true
            settings.setAppLanguage(.simplifiedChinese)
            settings.lastSelectedTab = .home
            if ProcessInfo.processInfo.environment["MELOX_UI_LIBRARY_HOME"] == "1" {
                settings.setTab(.libraryAlbums, visible: true, in: .home)
            }
        }
        #endif
        let releaseNotes = AppReleaseNotesStore(
            currentVersion: Bundle.main.appReleaseVersion,
            hadCompletedOnboarding: settings.hasCompletedOnboarding,
            currentReleaseNotes: AppReleaseNotesLoader.load()
        )
        let api = NeteaseAPI(settings: settings)
        let library = LibraryStore(api: api, settings: settings)
        let cloud = CloudMusicStore(api: api, settings: settings)
        let downloads = DownloadStore(api: api, settings: settings)
        let lyricsNotifications = LyricsNotificationController(
            preferences: settings.lyricsNotifications
        )
        let player = PlayerStore(
            api: api,
            settings: settings,
            library: library,
            downloads: downloads,
            lyricsNotificationController: lyricsNotifications,
            onPlaybackRecorded: { song in
                library.recordRecentlyPlayed(song)
            }
        )
        let listenTogether = ListenTogetherStore(
            api: api,
            player: player
        )
        let phoneWatchSync = PhoneWatchSyncService(
            settings: settings
        )
        let lyricService = LyricsService(api: api, settings: settings, library: library)
        let lyrics = LyricsStore(service: lyricService)
        let floatingLyrics = FloatingLyricsController(
            player: player,
            settings: settings,
            lyricsStore: lyrics
        )
        _settings = StateObject(initialValue: settings)
        _api = StateObject(initialValue: api)
        _library = StateObject(initialValue: library)
        _cloud = StateObject(initialValue: cloud)
        _downloads = StateObject(initialValue: downloads)
        _player = StateObject(initialValue: player)
        _phoneWatchSync = State(initialValue: phoneWatchSync)
        _listenTogether = StateObject(initialValue: listenTogether)
        _lyrics = StateObject(initialValue: lyrics)
        _floatingLyrics = StateObject(initialValue: floatingLyrics)
        _lyricsNotifications = StateObject(
            initialValue: lyricsNotifications
        )
        _screenAwakeCoordinator = StateObject(initialValue: ScreenAwakeCoordinator())
        _releaseNotes = StateObject(initialValue: releaseNotes)
    }

    var body: some Scene {
        WindowGroup {
            ContentView(initialTab: settings.launchTab)
                .environmentObject(settings)
                .environmentObject(api)
                .environmentObject(library)
                .environmentObject(cloud)
                .environmentObject(downloads)
                .environmentObject(player)
                .environmentObject(listenTogether)
                .environmentObject(lyrics)
                .environmentObject(floatingLyrics)
                .environmentObject(lyricsNotifications)
                .environmentObject(screenAwakeCoordinator)
                .environmentObject(releaseNotes)
                .environment(\.effectiveLyricsRefreshRate, effectiveLyricsRefreshRate)
                .environment(\.locale, settings.appLanguage.locale)
                .tint(.red)
                .preferredColorScheme(
                    settings.appearance.preferredColorScheme
                )
                .onReceive(
                    NotificationCenter.default.publisher(
                        for: .NSProcessInfoPowerStateDidChange
                    )
                ) { _ in
                    isLowPowerModeEnabled = ProcessInfo.processInfo.isLowPowerModeEnabled
                }
                .task {
                    phoneWatchSync.start()
                    await lyricsNotifications
                        .refreshAuthorizationStatus()
                }
                .onChange(of: scenePhase) {
                    guard scenePhase == .active else { return }
                    Task {
                        await lyricsNotifications
                            .refreshAuthorizationStatus()
                    }
                }
        }
    }

    private var effectiveLyricsRefreshRate: LyricsRefreshRate {
        isLowPowerModeEnabled ? .lowPowerValue : settings.lyricsRefreshRate
    }
}
