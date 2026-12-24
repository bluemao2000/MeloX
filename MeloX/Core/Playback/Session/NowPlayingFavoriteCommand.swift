import Combine
import Combine
import MediaPlayer

@MainActor
final class NowPlayingFavoriteCommand {
    private let command = MPRemoteCommandCenter.shared().likeCommand
    private let library: LibraryStore
    private let settings: AppSettings
    private var songID: Int?
    private var target: Any?
    private var observation: AnyCancellable?

    init(library: LibraryStore, settings: AppSettings) {
        self.library = library
        self.settings = settings
        command.isEnabled = false
        command.isActive = false
    }

    isolated deinit {
        observation?.cancel()
        if let target { command.removeTarget(target) }
    }

    func represent(_ item: Song?) {
        let song = item.flatMap { $0.id > 0 && $0.musicSource == nil && !$0.isPodcastProgram ? $0 : nil }
        guard song?.id != songID else { return }
        songID = song?.id
        observation?.cancel()
        if let target { command.removeTarget(target) }
        target = nil
        command.isEnabled = false
        command.isActive = false
        guard let song else { return }

        target = command.addTarget { @Sendable [weak self] event in
            guard let feedback = event as? MPFeedbackCommandEvent else { return .commandFailed }
            let isLiked = !feedback.isNegative
            let handle: @MainActor @Sendable () -> MPRemoteCommandHandlerStatus = { [weak self] in
                self?.setLiked(isLiked, for: song) ?? .noActionableNowPlayingItem
            }
            if Thread.isMainThread { return MainActor.assumeIsolated(handle) }
            return DispatchQueue.main.sync(execute: handle)
        }

        // iOS 16: Observations (iOS 26) replaced by Combine change feeds.
        let update: @MainActor () -> Void = { [weak self] in
            guard let self, self.songID == song.id else { return }
            let enabled = settings.systemFavoriteCommandEnabled && library.hasCurrentFavoriteStatus
            let liked = enabled && library.contains(song: song)
            let title = L10n.string(liked ? "ui.common.unfavorite" : "ui.common.favorite", locale: settings.appLanguage.locale)
            command.localizedTitle = title
            command.localizedShortTitle = title
            command.isActive = liked
            command.isEnabled = enabled
        }
        update()
        observation = library.objectWillChange
            .merge(with: settings.objectWillChange)
            .receive(on: DispatchQueue.main)
            .sink { _ in
                // objectWillChange fires before the mutation lands; defer
                // one runloop turn so the new values are visible.
                DispatchQueue.main.async { update() }
            }
    }

    func setLiked(_ liked: Bool, for song: Song) -> MPRemoteCommandHandlerStatus {
        guard songID == song.id, settings.systemFavoriteCommandEnabled, library.hasCurrentFavoriteStatus else {
            return .noActionableNowPlayingItem
        }
        library.setSongLiked(song, isLiked: liked)
        return .success
    }
}
