import SwiftUI

struct NeteaseLoginView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var library: LibraryStore

    var body: some View {
        NeteaseAccountSignInView { cookie in
            settings.cookie = cookie
            await library.refresh(force: true)
        }
    }
}
