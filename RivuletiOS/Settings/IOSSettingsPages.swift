// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import SwiftUI

/// Account > Appearance > Tabs: what the tab after Home opens, on iPhone. Nether: a picker of its own, from Rivulet's Library page.
struct IOSSecondTabPicker: View {
    @EnvironmentObject private var browse: BrowseStore
    @ObservedObject private var music = MusicLibraries.shared
    @AppStorage(IOSSecondTab.key) private var secondTab = IOSSecondTab.watchlist
    @AppStorage(IOSSecondTab.titleKey) private var secondTabTitle = ""
    @AppStorage(IOSSecondTab.iconKey) private var secondTabIcon = ""

    /// The libraries not hidden, music included, in the Library tab's order.
    private var tabLibraries: [MediaLibrary] {
        SidebarLibraryOrder.arranged((browse.shownLibraries + browse.shownMusic(music.libraries)).sidebarOrder(servers: browse.providerOrder),
                                     order: browse.libraryOrder)
    }

    /// Keeps the picked library's name and symbol for the tab bar to show while it loads at launch.
    private var secondTabChoice: Binding<String> {
        Binding(get: { secondTab }, set: { id in
            secondTab = id
            let library = tabLibraries.first { IOSSecondTab.id($0) == id }
            secondTabTitle = library.map { browse.labels.title($0.title, providerID: $0.providerID) } ?? ""
            secondTabIcon = library.map { IOSSecondTab.icon($0, isMusic: music.libraries.contains($0)) } ?? ""
        })
    }

    var body: some View {
        Picker("Shortcut Tab", selection: secondTabChoice) {
            if Nether.offersDiscover { Text("Discover").tag(IOSSecondTab.discover) }
            Text("Watchlist").tag(IOSSecondTab.watchlist)
            ForEach(tabLibraries, id: \.self) { library in
                Text(verbatim: browse.labels.title(library.title, providerID: library.providerID))
                    .tag(IOSSecondTab.id(library))
            }
            // A library that is hidden or not loaded yet stays named until another is picked.
            if secondTab != IOSSecondTab.discover, secondTab != IOSSecondTab.watchlist, !tabLibraries.contains(where: { IOSSecondTab.id($0) == secondTab }) {
                Text(verbatim: secondTabTitle).tag(secondTab)
            }
        }
    }
}

/// Account > Appearance: what the Library tab lists.
struct IOSLibrarySettingsView: View {
    @EnvironmentObject private var browse: BrowseStore
    @AppStorage(IOSLibrarySettingsView.showPlaylistsKey) private var showPlaylists = true
    /// The tvOS sidebar's key, so sync and a shared profile agree.
    @AppStorage("showFavoritesTab") private var showFavorites = false

    static let showPlaylistsKey = "iosShowPlaylists"

    var body: some View {
        Section {
            Toggle("Playlists", isOn: $showPlaylists)
        } header: {
            Text("Library")
        } footer: {
            Text("Lists each server's video playlists under Library.")
        }
        if browse.offersFavorites {
            Section {
                Toggle("Favorites", isOn: $showFavorites)
            } footer: {
                Text("Lists your favorite movies and shows from every server under Library.")
            }
        }
    }
}

/// Account > Playback: streaming quality, skip buttons, automatic skips and the markers they use.
struct IOSPlaybackSettingsView: View {
    @AppStorage(IOSPlexPlayback.hidePlaybackControlsOnStartKey) private var hidesStartupControls = false
    @AppStorage(SkipLengthKeys.back) private var skipBackwardSeconds = 10
    @AppStorage(SkipLengthKeys.forward) private var skipForwardSeconds = 30
    @AppStorage(SkipCountdown.storageKey) private var skipCountdown = SkipCountdown.fiveSeconds
    @AppStorage(AutoplayCountdown.storageKey) private var autoplayCountdown = AutoplayCountdown.fiveSeconds.rawValue
    @AppStorage(AutoplayLimit.storageKey) private var autoplayLimit = AutoplayLimit.off.rawValue
    @AppStorage("useIntroDB") private var useIntroDB = false
    @AppStorage(MovieSuggestion.storageKey) private var suggestsMovie = true
    /// Same keys as the tvOS Home and Away Streaming Quality settings.
    @AppStorage(StreamingQuality.homeKey) private var homeQuality = StreamingQuality.homeDefault
    @AppStorage(StreamingQuality.awayKey) private var awayQuality = StreamingQuality.awayDefault
    @AppStorage(AetherPlayer.upscaleKey) private var upscales = false
    @AppStorage(ChapterMarks.key) private var showsChapterMarks = true
    @AppStorage(StereoWithSubwoofer.key) private var stereoWithSubwoofer = false
    @AppStorage(DolbyVisionProfile7Mode.key) private var dolbyVisionMode = DolbyVisionProfile7Mode.dualLayer
    @AppStorage(HDR10PlusSetting.key) private var convertsHDR10Plus = false
    /// Bumped on every track-intent write: `TrackIntentStore` is not observable.
    @State private var trackRevision = 0
    @EnvironmentObject private var plex: PlexSession

    var body: some View {
        Form {
            audioAndSubtitles

            IOSAudioSettings()

            Section {
                Toggle("Stereo with Subwoofer", isOn: $stereoWithSubwoofer)
            } footer: {
                Text("Plays surround soundtracks as stereo with the subwoofer channel mixed into left and right, for 2.1 speakers on a stereo connection.")
            }

            Section {
                Picker("Startup Controls", selection: $hidesStartupControls) {
                    Text("Shown").tag(false)
                    Text("Hidden").tag(true)
                }
            } header: {
                Text("Start & Pause")
            } footer: {
                Text("Hidden starts playback with the controls out of view. Tap the video to show them.")
            }

            Section {
                Toggle("Chapter Markers", isOn: $showsChapterMarks)
            } footer: {
                Text("Splits the player's progress bar into the title's chapters.")
            }

            Section {
                Picker(String(localized: "streaming.home", defaultValue: "Home"), selection: $homeQuality) { qualityOptions }
                Picker("Away", selection: $awayQuality) { qualityOptions }
            } header: {
                Text("Streaming Quality")
            } footer: {
                Text("Original plays the file untouched. Auto converts only when your connection needs it. Away covers cellular, a personal hotspot, Low Data Mode and connections outside your home network.")
            }

            Section {
                Picker("Skip Forward", selection: $skipForwardSeconds) {
                    ForEach(SkipLengthKeys.options, id: \.self) { Text("\($0) seconds").tag($0) }
                }
                Picker("Skip Back", selection: $skipBackwardSeconds) {
                    ForEach(SkipLengthKeys.options, id: \.self) { Text("\($0) seconds").tag($0) }
                }
            } header: {
                Text("Skip Buttons")
            } footer: {
                Text("These also set how far a double tap jumps.")
            }

            Section {
                skipPicker("Intros", marker: "intro")
                skipPicker("Recaps", marker: "recap")
                skipPicker("Commercials", marker: "commercial")
                Picker("Credits", selection: trackBinding(
                    get: { CreditsBehavior.current() }, set: { CreditsBehavior.set($0) }
                )) {
                    ForEach(CreditsBehavior.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                Toggle("Suggest a Movie at the End", isOn: $suggestsMovie)
                Picker("Skip Countdown", selection: $skipCountdown) {
                    ForEach(SkipCountdown.allCases, id: \.self) { Text($0.description).tag($0) }
                }
            } header: {
                Text("Intros & Credits")
            } footer: {
                Text("Manual shows a skip button, Automatic skips on its own after the countdown, and Off shows nothing. The X beside the button stops the countdown. For Credits, Up Next opens the next episode card when they start, Skip Button shows only Skip Credits, and Off waits for the end. A suggested movie is the next one in the collection, or a similar one from your server, and never starts by itself.")
            }

            Section {
                Toggle("Community Markers", isOn: $useIntroDB)
            } footer: {
                Text("Fills in missing intro, recap and credits markers from introdb.app and TheIntroDB. Only the show's IMDb ID and episode number are sent.")
            }

            Section {
                Picker("Countdown", selection: $autoplayCountdown) {
                    ForEach(AutoplayCountdown.allCases, id: \.rawValue) { Text($0.description).tag($0.rawValue) }
                }
                Picker("Limit", selection: $autoplayLimit) {
                    ForEach(AutoplayLimit.allCases, id: \.rawValue) { Text($0.description).tag($0.rawValue) }
                }
            } header: {
                Text("Autoplay")
            } footer: {
                Text("Countdown is how long the next episode's card waits before it plays. Without a credits marker, the card opens that long before the end. Off disables autoplay. Limit is how many more episodes play on their own after the one you picked.")
            }

            if plex.isConfigured {
                NavigationLink("Before Movies") { IOSBeforeMoviesSettingsView() }
            }

            if AetherPlayer.displaySupportsDolbyVision {
                Section {
                    Picker("Dolby Vision", selection: $dolbyVisionMode) {
                        ForEach(DolbyVisionProfile7Mode.choices(dualLayerBuilt: AetherPlayer.buildsFEL), id: \.self) { Text($0.title).tag($0) }
                    }
                } footer: {
                    Text("Dual Layer combines both layers of Profile 7. FEL Curves adds the enhancement layer's brightness to Profile 7, Standard plays it as Profile 8.1, and HDR10 plays its HDR10 base layer.")
                }

                Section {
                    Toggle("HDR10+ as Dolby Vision", isOn: $convertsHDR10Plus)
                } footer: {
                    Text(HDR10PlusSetting.detail)
                }
            }

            Section {
                Toggle("Upscale SD and 720p", isOn: $upscales)
            } footer: {
                Text("Sharpens SD and 720p video with Apple's machine learning upscaler. Uses more power, and stops if the device can't keep up. HDR, Dolby Vision and Live TV are not changed.")
            }

            Section {
                NavigationLink { EngineOptionsView() } label: { Text(verbatim: "Engine Options") }
            } footer: {
                Text("Every option of the player engine, for testing and fine tuning. The Sound settings above change the same options.")
            }
        }
        .navigationTitle("Playback")
    }

    /// Same intents as the tvOS Audio & Subtitles settings, saved per Plex profile.
    private var audioAndSubtitles: some View {
        let _ = trackRevision
        let followsServer = ServerTracks.follows
        let subtitlesOn = !followsServer && SubtitleMode.current != .off
        return Section {
            Toggle("Follow Media Server's Tracks", isOn: trackBinding(get: { ServerTracks.follows },
                                                                    set: { ServerTracks.follows = $0 }))
            Picker("Audio Language", selection: trackBinding(
                get: { TrackIntentStore.audioIntent.map { TrackLanguage.normalize($0.language) } ?? "" },
                set: { TrackIntentStore.audioIntent = $0.isEmpty ? nil : AudioIntent(language: $0) }
            )) {
                Text(TrackLanguage.audioSettingName(nil)).tag("")
                ForEach([TrackLanguage.original] + TrackLanguage.sortedChoices, id: \.self) {
                    Text(TrackLanguage.audioSettingName($0)).tag($0)
                }
            }
            .disabled(followsServer)
            Picker("Subtitles", selection: trackBinding(get: { SubtitleMode.current },
                                                        set: { TrackIntentStore.setSubtitles(mode: $0) })) {
                ForEach(SubtitleMode.choices, id: \.self) { Text($0.title).tag($0) }
            }
            .disabled(followsServer)
            Picker("Subtitle Language", selection: trackBinding(
                get: { TrackLanguage.normalize(TrackIntentStore.subtitleLanguage) },
                set: { TrackIntentStore.setSubtitles(language: $0) }
            )) {
                ForEach(TrackLanguage.sortedChoices, id: \.self) { Text(TrackLanguage.displayName($0)).tag($0) }
            }
            .disabled(!subtitlesOn)
            Toggle("SDH Subtitles", isOn: trackBinding(get: { TrackIntentStore.subtitleSDH },
                                                       set: { TrackIntentStore.setSubtitles(sdh: $0) }))
                .disabled(!subtitlesOn)
        } header: {
            Text("Audio & Subtitles")
        } footer: {
            Text("Follow Media Server's Tracks plays the audio and subtitles your Plex, Jellyfin or Emby server selects for each title, and saves your picks there. Without it, Foreign Audio shows subtitles when a title's audio is in another language, and only forced subtitles otherwise. Saved for each Plex profile.")
        }
        .onAppear { trackRevision += 1 }
    }

    /// For a choice kept outside this view, which only redraws for state its body reads. An `@AppStorage` nothing
    /// reads does not count: the skip pickers kept showing Manual after another choice was saved.
    private func trackBinding<Value>(get: @escaping () -> Value, set: @escaping (Value) -> Void) -> Binding<Value> {
        Binding(get: get, set: { set($0); trackRevision += 1 })
    }

    private var qualityOptions: some View {
        ForEach(StreamingQuality.allChoices, id: \.self) { Text($0.label).tag($0) }
    }

    private func skipPicker(_ title: LocalizedStringKey, marker: String) -> some View {
        Picker(title, selection: trackBinding(
            get: { MarkerSkipMode.current(for: marker) },
            set: { MarkerSkipMode.set($0, for: marker) }
        )) {
            ForEach(MarkerSkipMode.allCases, id: \.self) { Text($0.label).tag($0) }
        }
    }
}

private struct IOSBeforeMoviesSettingsView: View {
    @AppStorage(CinemaExtras.countKey) private var trailerCount = 0
    @AppStorage(CinemaExtras.preRollsKey) private var playPreRolls = CinemaExtras.defaultPlayPreRolls

    var body: some View {
        Form {
            Section {
                Picker("Trailers", selection: $trailerCount) {
                    ForEach(CinemaExtras.countOptions, id: \.self) { count in
                        Text(count == 0 ? String(localized: "Off") : count.formatted()).tag(count)
                    }
                }
                Toggle("Play Pre-Rolls", isOn: $playPreRolls)
            } footer: {
                Text("Play trailers and pre-rolls from your Plex server when starting a movie from the beginning.")
            }
        }
        .navigationTitle("Before Movies")
    }
}

/// Downloads > Quality and Storage: quality, cellular, storage and Delete All.
struct IOSDownloadSettingsView: View {
    @AppStorage(DownloadCenter.qualityKey) private var quality = StreamingQuality.original
    @AppStorage(DownloadTransfer.cellularKey) private var overCellular = false
    @EnvironmentObject private var downloads: DownloadCenter
    @State private var confirmingDeleteAll = false

    var body: some View {
        Form {
            Section {
                Picker("Download Quality", selection: $quality) {
                    ForEach(DownloadCenter.qualityChoices, id: \.self) { Text($0.label).tag($0) }
                }
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Original saves the file as it is on the server. Smaller sizes are converted by the server first, and a size at or above the file's own downloads the Original.")
                    Text("Only Plex converts. Jellyfin and Emby always download the original file.")
                }
            }

            Section {
                Toggle("Download over Cellular", isOn: $overCellular)
            } footer: {
                Text("When off, downloads wait for Wi-Fi on cellular, a personal hotspot or Low Data Mode.")
            }

            Section {
                LabeledContent("Storage Used",
                               value: ByteCountFormatter.string(fromByteCount: downloads.storageUsed, countStyle: .file))
                Button("Delete All Downloads", role: .destructive) { confirmingDeleteAll = true }
                    .disabled(downloads.deleteAllRemovesEverything ? downloads.records.isEmpty : downloads.visibleRecords.isEmpty)
                    .confirmationDialog("Delete all downloads?", isPresented: $confirmingDeleteAll, titleVisibility: .visible) {
                        Button("Delete All Downloads", role: .destructive) { downloads.deleteAll() }
                    } message: {
                        if downloads.deleteAllRemovesEverything {
                            Text("Every download on this device is removed, for every profile.")
                        }
                    }
            }
        }
        .navigationTitle("Quality and Storage")
    }
}
