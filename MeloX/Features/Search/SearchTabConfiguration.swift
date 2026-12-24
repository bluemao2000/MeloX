import SwiftUI

import Combine
@MainActor
final class SearchTabState : ObservableObject {
    @Published var query = ""
    @Published var sourceID = ""
    @Published var scope: SearchKind = .songs
    @Published var suggestions: [String] = []
    @Published var isPresented = false
}

struct SearchTabConfiguration: ViewModifier {
    @Environment(\.musicUsesSidebar) private var usesTabletNavigation
    @EnvironmentObject private var settings: AppSettings
    @ObservedObject var search: SearchTabState

    func body(content: Content) -> some View {
        content
            .searchable(text: $search.query, isPresented: $search.isPresented, placement: usesTabletNavigation ? .navigationBarDrawer(displayMode: .always) : .automatic, prompt: "ui.search.prompt")
            .searchSuggestions {
                if search.sourceID.isEmpty, settings.searchSuggestionsEnabled {
                    ForEach(search.suggestions, id: \.self) { suggestion in
                        Label { Text(verbatim: suggestion) } icon: { Image(systemName: "magnifyingglass") }
                            .searchCompletion(suggestion)
                    }
                }
            }
            .searchScopes($search.scope) {
                if search.sourceID.isEmpty {
                    ForEach(SearchKind.allCases.filter {
                        $0 != .podcasts || settings.isContentFeatureEnabled(.podcasts)
                    }) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
            }
    }
}
