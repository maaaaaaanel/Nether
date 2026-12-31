// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import SwiftUI

/// Account > Servers, as on Apple TV: Plex, Jellyfin, Emby, Seerr and iCloud Sync. Only for the owner, not a restricted profile.
struct IOSServersSettingsView: View {
    @EnvironmentObject private var plex: PlexSession
    @ObservedObject private var sync = CloudSync.shared
    @State private var showingSignIn = false
    /// Bumped when the page shows again, so the rows re-read their stored accounts.
    @State private var revision = 0

    var body: some View {
        Form {
            Section {
                let _ = revision
                if plex.isSignedIn {
                    NavigationLink { IOSServerPicker() } label: {
                        LabeledContent {
                            Text(plex.serversSummary ?? "")
                        } label: {
                            Label("Plex", systemImage: "server.rack")
                        }
                    }
                } else {
                    Button { showingSignIn = true } label: { Label("Sign In to Plex", systemImage: "server.rack") }
                }
                ForEach(OtherServerKind.all, id: \.kind) { server in
                    NavigationLink { IOSServerSignInView(server: server) } label: {
                        LabeledContent {
                            Text(server.account()?.name ?? "")
                        } label: {
                            Label("\(server.kind.displayName) Server", systemImage: "server.rack")
                        }
                    }
                }
                NavigationLink { IOSSeerrSettingsView() } label: {
                    LabeledContent {
                        Text(verbatim: SeerrSettings.isConfigured ? SeerrSettings.displayHost : "")
                    } label: {
                        Label("Seerr", systemImage: "tray.and.arrow.down")
                    }
                }
            }

            // A build signed without iCloud (a free Apple ID) cannot sync.
            if SyncCatalog.cloudAvailable {
                Section {
                    Toggle("iCloud Sync", isOn: Binding(get: { sync.isEnabled }, set: { sync.setEnabled($0) }))
                } header: {
                    Text("iCloud")
                } footer: {
                    Text(sync.status == .noAccount
                         ? "Sign in to iCloud in the Settings app to sync."
                         : sync.status == .on && sync.blockedAccountIDs.contains(PlexAuthManager.syncID)
                         ? "iCloud has a different Plex account."
                         : "Keeps your settings, servers and Live TV sources the same on your Apple TV, iPhone and iPad. Sign-ins are encrypted in iCloud. Watch progress stays with your servers.")
                }
            }
        }
        .navigationTitle("Servers")
        .onAppear { revision += 1 }
        .sheet(isPresented: $showingSignIn) { IOSPlexConnectionSheet().iosSessionObjects(plex) }
    }
}

/// The end of the Plex page: signing out of the account.
struct IOSPlexSignOutSection: View {
    @EnvironmentObject private var plex: PlexSession
    @ObservedObject private var sync = CloudSync.shared
    @State private var confirming = false

    var body: some View {
        let synced = sync.isSynced(accountID: PlexAuthManager.syncID)
        Section {
            Button("Sign Out", role: .destructive) { confirming = true }
                .confirmationDialog("Sign Out of Plex?", isPresented: $confirming, titleVisibility: .visible) {
                    if synced {
                        Button("This Device Only") { plex.signOut(scope: .thisDevice) }
                        Button("All Devices", role: .destructive) { plex.signOut(scope: .everywhere) }
                    } else {
                        Button("Sign Out", role: .destructive) { plex.signOut() }
                    }
                } message: {
                    Text(synced
                         ? "Your Plex sign-in is shared through iCloud. Sign out of this device only, or of every device?"
                         : "This signs out of every Plex server on your account.")
                }
        }
    }
}
