// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import StoreKit
import SwiftUI

/// The Account sheet behind every tab's avatar: profile, server, settings pages, About.
struct IOSAccountView: View {
    @EnvironmentObject private var plex: PlexSession
    @ObservedObject private var profiles = PlexUserProfileManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showingSignIn = false

    var body: some View {
        NavigationStack {
            Form {
                if plex.isSignedIn {
                    accountSections
                } else {
                    signedOutSection
                }

                if Nether.offersWatchTogether, plex.isSignedIn {
                    IOSWatchTogetherJoinSection()
                }

                // Nether: Apple TV's pages, in its order.
                Section("Settings") {
                    NavigationLink {
                        IOSAppearanceSettingsView()
                    } label: {
                        Label("Appearance", systemImage: "paintbrush")
                    }
                    NavigationLink {
                        IOSPlaybackSettingsView()
                    } label: {
                        Label("Playback", systemImage: "play.rectangle")
                    }
                    // Sources and server choice are the owner's, not a restricted profile's.
                    if !profiles.isRestrictedProfile {
                        NavigationLink {
                            IOSServersSettingsView()
                        } label: {
                            Label("Servers", systemImage: "server.rack")
                        }
                        NavigationLink {
                            IOSLiveTVSettingsView()
                        } label: {
                            Label("Live TV", systemImage: "play.tv")
                        }
                    }
                    NavigationLink {
                        IOSMusicSettingsView()
                    } label: {
                        Label("Music", systemImage: "music.note")
                    }
                    NavigationLink {
                        IOSPhotoSettingsView()
                    } label: {
                        Label("Photos", systemImage: "photo.on.rectangle")
                    }
                    NavigationLink {
                        IOSDownloadsView()
                    } label: {
                        Label("Downloads", systemImage: "arrow.down.circle")
                    }
                    NavigationLink {
                        IOSStorageSettingsView()
                    } label: {
                        Label("Cache & Storage", systemImage: "internaldrive")
                    }
                    NavigationLink {
                        IOSAboutSettingsView()
                    } label: {
                        Label("About", systemImage: "info.circle")
                    }
                }
            }
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showingSignIn) { IOSPlexConnectionSheet().iosSessionObjects(plex) }
    }

    @ViewBuilder
    private var accountSections: some View {
        Section {
            HStack(spacing: 14) {
                IOSPlexAccountAvatar(url: profiles.selectedUser?.avatarURL ?? plex.profileImageURL, size: 60)
                VStack(alignment: .leading, spacing: 2) {
                    Text(profiles.selectedUser?.displayName ?? plex.profileDisplayName ?? "Plex")
                        .font(.title3.weight(.semibold))
                    if let server = plex.selectedServerName {
                        Text(server).foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)
        }

        if profiles.hasMultipleProfiles {
            Section {
                NavigationLink {
                    IOSProfilePicker().navigationTitle("Switch Profile")
                } label: {
                    Label("Switch Profile", systemImage: "person.2")
                }
            }
        }
    }

    private var signedOutSection: some View {
        Section {
            VStack(spacing: 12) {
                Image(systemName: "person.crop.circle")
                    .font(.system(size: 56))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text("Sign in to watch your Plex libraries.")
                    .multilineTextAlignment(.center)
                Button("Sign In to Plex") { showingSignIn = true }
                    .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
    }
}

/// Every server on the account; the ones checked show their content. A click turns one on or off.
/// Nether: with Sign Out below them, as on Apple TV.
struct IOSServerPicker: View {
    @EnvironmentObject private var plex: PlexSession
    @Environment(\.dismiss) private var dismiss
    @State private var servers: [PlexDevice]?
    @State private var loadError: String?
    @State private var connectingID: String?
    @State private var notice: ServerNotice?
    /// Bumped after a toggle so the checkmarks re-read.
    @State private var revision = 0

    var body: some View {
        List {
            Section {
                ForEach(servers ?? []) { server in
                    Button { toggle(server) } label: {
                        let _ = revision
                        IOSServerRow(
                            server: server,
                            isCurrent: connectingID == nil && plex.isServerEnabled(server),
                            isConnecting: connectingID == server.id
                        )
                    }
                    .disabled(connectingID != nil)
                }
            }
            // Only once the list is settled, so it never moves under a finger.
            if servers != nil || loadError != nil { IOSPlexSignOutSection() }
        }
        .overlay {
            if let loadError {
                ContentUnavailableView("Couldn’t Load Servers", systemImage: "exclamationmark.triangle", description: Text(loadError))
            } else if servers == nil {
                ProgressView()
            }
        }
        .navigationTitle(Text(verbatim: "Plex"))
        .onChange(of: plex.isSignedIn) { _, signedIn in if !signedIn { dismiss() } }
        .task { await load() }
        .refreshable { await load() }
        .alert(notice?.title ?? "", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(notice?.message ?? "")
        }
    }

    private func load() async {
        do {
            servers = try await plex.accountServers()
            loadError = nil
        } catch let error where isCancellationError(error) {
        } catch {
            if servers == nil { loadError = error.localizedDescription }
        }
    }

    private func toggle(_ server: PlexDevice) {
        connectingID = server.id
        Task {
            switch await plex.toggleServer(server, among: servers ?? []) {
            case .changed: break
            case .onlyServer: notice = .onlyServer
            case .unreachable: notice = .unreachable(server.name)
            }
            connectingID = nil
            revision += 1
        }
    }
}

/// Account > Leave a Tip: one-time tips that unlock nothing.
private struct IOSTipJarView: View {
    @State private var products: [Product]?
    @State private var thanked = false

    var body: some View {
        List {
            Section {
                if let products, !products.isEmpty {
                    ForEach(products, id: \.id) { product in
                        Button {
                            Task { thanked = await TipJar.purchase(product) }
                        } label: {
                            LabeledContent(product.displayName, value: product.displayPrice)
                        }
                    }
                } else if products != nil {
                    Text("The App Store couldn't be reached. Try again later.").foregroundStyle(.secondary)
                } else {
                    ProgressView()
                }
            } footer: {
                Text("Rivulet is free and open source. A tip helps keep it going.")
            }
        }
        .navigationTitle("Leave a Tip")
        .task { products = await TipJar.products() }
        .alert("Thank You", isPresented: $thanked) {
            Button("OK") {}
        } message: {
            Text("Your tip helps keep Rivulet going.")
        }
    }
}
