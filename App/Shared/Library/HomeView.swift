import PlexKit
import SwiftUI

struct HomeView: View {
    let movies: [MediaSummary]
    let shows: [MediaSummary]

    var body: some View {
        Group {
            if movies.isEmpty && shows.isEmpty {
                NoServerView()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: PosterMetrics.shelfSpacing) {
                        PosterShelf(title: "Movies", items: movies)
                        PosterShelf(title: "TV Shows", items: shows)
                    }
                    .padding(.vertical)
                }
            }
        }
        #if os(iOS)
        .navigationTitle("Home")
        #endif
    }
}

/// Shown until the app can sign in to Plex (milestone 2).
struct NoServerView: View {
    var body: some View {
        ContentUnavailableView(
            "No Server",
            systemImage: "server.rack",
            description: Text("Signing in to Plex arrives in the next version of Nether.")
        )
    }
}
