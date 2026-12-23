import PlexKit
import SwiftUI

struct LibraryView: View {
    let items: [MediaSummary]

    var body: some View {
        Group {
            if items.isEmpty {
                NoServerView()
            } else {
                ScrollView {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: PosterMetrics.width), spacing: PosterMetrics.spacing)],
                        spacing: PosterMetrics.spacing
                    ) {
                        ForEach(items) { item in
                            PosterLink(item: item)
                        }
                    }
                    .padding()
                }
            }
        }
        #if os(iOS)
        .navigationTitle("Library")
        #endif
    }
}
