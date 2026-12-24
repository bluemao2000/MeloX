import Foundation
import Combine

@MainActor
final class LyricsStore : ObservableObject {
    @Published private(set) var songID: Int?
    @Published private(set) var lyrics: [LyricLine] = []
    @Published private(set) var plainText: String?
    @Published private(set) var source: LyricSource?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?


    private let service: LyricsService


    private var loadGeneration = 0

    init(service: LyricsService) {
        self.service = service
    }

    func load(for song: Song?) async {
        loadGeneration += 1
        let generation = loadGeneration

        songID = song?.id
        lyrics = []
        plainText = nil
        source = nil
        errorMessage = nil
        isLoading = song != nil

        guard let song else { return }

        #if DEBUG && targetEnvironment(simulator)
        if MeloXDesignPreview.isEnabled {
            lyrics = MeloXDesignPreview.lyricLines
            isLoading = false
            return
        }
        #endif

        do {
            let loaded = try await service.load(
                for: LyricsSongMetadata(song: song)
            ) { [weak self] update in
                guard let self, generation == self.loadGeneration else {
                    return
                }
                self.lyrics = update.lines
                self.plainText = update.plainText
                self.source = update.source
                self.errorMessage = nil
                self.isLoading = false
            }
            try Task.checkCancellation()
            guard generation == loadGeneration else { return }

            lyrics = loaded.lines
            plainText = loaded.plainText
            source = loaded.source
            errorMessage = loaded.lines.isEmpty && loaded.plainText == nil
                ? L10n.string("ui.error.lyrics.unavailable")
                : nil
            isLoading = false
        } catch is CancellationError {
            return
        } catch {
            guard generation == loadGeneration else { return }
            errorMessage = error.localizedDescription
            isLoading = false
        }
    }

    func fetch(for song: Song) async throws -> [LyricLine] {
        let resolved = try await service.load(
            for: LyricsSongMetadata(song: song),
            onUpdate: { _ in }
        )
        return resolved.lines
    }
}
