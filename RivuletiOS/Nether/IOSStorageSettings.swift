// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// Settings > Cache & Storage, as on Apple TV: how much is stored, and clearing what can be downloaded again.
struct IOSStorageSettingsView: View {
    @EnvironmentObject private var browse: BrowseStore
    /// Nil while it is measured.
    @State private var usage: (artwork: Int64, total: Int64)?
    @State private var isConfirming = false
    @State private var isClearing = false

    var body: some View {
        Form {
            Section {
                LabeledContent("Artwork", value: text(usage?.artwork))
                LabeledContent("Total Storage", value: text(usage?.total))
            }
            Section {
                Button("Clear All Cache", role: .destructive) { isConfirming = true }
                    .disabled(isClearing)
                    .confirmationDialog("Clear All Cache?", isPresented: $isConfirming, titleVisibility: .visible) {
                        Button("Clear Cache", role: .destructive) { clear() }
                    } message: {
                        Text("Removes all cached images and metadata. They download again as needed.")
                    }
            } footer: {
                Text("Your downloads, settings and accounts are kept.")
            }
        }
        .navigationTitle("Cache & Storage")
        .navigationBarTitleDisplayMode(.inline)
        .task { await measure() }
    }

    private func text(_ bytes: Int64?) -> String {
        bytes.map(StorageUsage.formatted) ?? String(localized: "Calculating…")
    }

    private func measure() async {
        let bytes = await Task.detached(priority: .utility) {
            [StorageUsage.bytes(in: ArtworkRequest.cacheDirectory), StorageUsage.totalBytes()]
        }.value
        usage = (bytes[0], bytes[1])
    }

    private func clear() {
        isClearing = true
        usage = nil
        Task {
            await IOSArtworkCache.shared.clear()
            URLCache.shared.removeAllCachedResponses()
            PlexThumbnailService.shared.clearAllCache()
            ArtworkTitleCheck.clearDisk()
            browse.forgetSavedHome()
            await HeroBadges.shared.clear()
            // Measured before Home asks for its pictures again.
            await measure()
            await browse.watchStateDidChange()
            isClearing = false
        }
    }
}
