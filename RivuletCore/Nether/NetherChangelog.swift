// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

/// Nether's own release notes, newest first. What's New shows them after an update, and Changelog lists them
/// above Rivulet's. Lines work as in Rivulet's lists: "## " starts a heading. They stay English, as Rivulet's do.
///
/// Add lines to the top entry until it has been installed on a device, then start the next number.
enum NetherChangelog {
    private struct Entry {
        let version: String
        var all: [String] = []
        var tv: [String] = []
        var mobile: [String] = []
    }

    private static let list = [
        Entry(version: "Nether 23",
              all: ["An episode's menu leaves out the page you are on: a show's page has Go to Season, a season's page has Go to Show"]),
        Entry(version: "Nether 22",
              all: ["Details, in the menu of a movie, a show or an episode, opens its page. On Apple TV it was called More Info",
                    "Go to Episode is gone from the menus, because Details opens the same page"],
              mobile: ["The shade under the top bar is back as soon as Home or a title's page scrolls"]),
        Entry(version: "Nether 21",
              all: ["The details button at the top of Home opens the show when an episode is there",
                    "An episode's menu has Go to Show, Go to Season and Go to Episode, and each opens that page"],
              tv: ["Episode Page, in Appearance settings, opens the same page as Go to Episode. Show Page opens the show's preview card, if Preview Card is on"],
              mobile: ["A season has a page of its own, behind Go to Season"]),
        Entry(version: "Nether 20",
              mobile: ["No dark band at the top while a title's page slides in"]),
        Entry(version: "Nether 19",
              mobile: ["Tapping the picture at the top of Home opens the title's page wherever you tap it. The right side did nothing",
                       "A page opened from the top of Home slides in from the right, as in Apple's TV app"]),
        Entry(version: "Nether 18",
              all: ["Choose what an episode or a movie does when you select it: play, open its page or open its show. Continue Watching, the other rows and a show's page each have their own choice, in Appearance settings",
                    "Settings have the same names on Apple TV, iPhone and iPad"],
              tv: ["Those choices replace Instant Resume. If you had turned it off, Continue Watching still opens the title's page",
                   "Preview Card is beside them in Appearance settings"],
              mobile: ["Tapping the picture at the top of Home opens the movie's or show's page, as in Apple's TV app",
                       "Settings have the pages of Apple TV, in the same order. Appearance has what was under Home, Tabs, Library and App Icon. Servers has Plex, Jellyfin, Emby, iCloud Sync and signing out",
                       "On iPhone, Second Tab is now Shortcut Tab, under Tabs, and Search always stays on the right",
                       "On iPad, Edit in the sidebar arranges it and the top bar, so the Sidebar settings and the extra tab after Home are gone. Home, Live TV and Search are always there"]),
        Entry(version: "Nether 17",
              all: ["An episode's page has the studio, genres and region of origin of its show in the information at the bottom"],
              tv: ["The information window has the studio and all genres, on a season's page too"],
              mobile: ["The player's Details are drawn again only when something in them changes. This should end the stutter on iPad when scrolling them, and the crash with Dolby TrueHD Atmos"]),
        Entry(version: "Nether 16",
              all: ["Logos at the top of Home and of a title's page no longer have empty space around them, so the label above sits right over the logo"],
              tv: ["Critics' reviews have the same fresh and rotten icons as on iPhone and iPad",
                   "A show's information, at the bottom of its page and behind the information button, has the video, audio and subtitles of the episode Play starts, as on iPhone and iPad",
                   "The information window of a season's page has them too"]),
        Entry(version: "Nether 15",
              all: ["A subtitle you pick while playing is saved to your server in cases where it was lost, and a failed save is tried again"],
              tv: ["Turning subtitles off and on again brings back the same subtitles, not another language",
                   "A critic's long name no longer pushes a review out of its card on a movie's or show's page"],
              mobile: ["Turning a collection on or off for the top of Home shows in the list at once"]),
        Entry(version: "Nether 14",
              all: ["The top of Home can mix in collections from your server. Choose them in Settings, under the Home hero",
                    "A page's information names Dolby Vision, HDR10 or HDR10+ with the video, and no longer lists the aspect ratio",
                    "Audio and subtitle languages on a page are in the app's language, and no longer in capitals on Apple TV"],
              tv: ["The ratings under About have the same icons as at the top of the page"],
              mobile: ["Episode cards on a show's page are shorter, like those of Apple's TV app",
                       "The season's name above the episodes is white",
                       "The top of Home shows a show's new background after you change it in Plex"]),
        Entry(version: "Nether 13",
              all: ["Movie and show pages have a new layout after Apple's TV app",
                    "A movie with more than one version shows them in a row of cards, with the picture, sound and size of each. Select one to play it",
                    "Mark as Watched is beside Play. Watchlist, favorites and the rest are behind the three dots",
                    "The award or next episode label from the top of Home is on the title's page too"],
              tv: ["The page names the stars and, for a movie, the director at the top",
                   "Critics' reviews have a card of their own beside the ratings"],
              mobile: ["Movie and show pages are black, with a taller picture",
                       "On iPhone, the tags for picture, sound and subtitles stay on one line that scrolls sideways",
                       "Marking a whole show as watched asks first, as on Apple TV",
                       "Collections are on the page too, as on Apple TV"]),
        Entry(version: "Nether 12",
              all: ["The top of Home always shows the description, in your server's language, and no longer a tagline that may be in English"],
              tv: ["The first picture at the top of Home no longer disappears after opening the app",
                   "Movie and show pages explain SDH and audio description in full, as on iPhone and iPad"],
              mobile: ["Settings has Cache & Storage, to see how much is stored and clear it",
                       "On a watched movie's poster, the edition is beside the check mark instead of below it"]),
        Entry(version: "Nether 11",
              all: ["The opening animation no longer leaves a mark on the first leg of the N",
                    "In Portuguese, a movie's or show's release date is no longer labeled as its year"],
              tv: ["Movie and show pages show the full release date, as on iPhone and iPad"],
              mobile: ["Movie and show pages list the video's resolution and format, the original audio and the region of origin, as on Apple TV",
                       "They mark subtitles for the deaf and hard of hearing (SDH), and say when a title has them or audio description",
                       "The Details button at the top of Home has the same icon as on Apple TV"]),
        Entry(version: "Nether 10",
              all: ["The top of Home shows a title's biggest award, such as an Oscar or Emmy win or nomination",
                    "It says when a show's next episode or finale airs, and when your server has every episode of a finished season",
                    "Each of these labels can be turned off in Settings"]),
        Entry(version: "Nether 9",
              all: ["The first picture at the top of Home loads again by itself when the server was not reachable at launch",
                    "Titles at the top of Home say whether they are a movie or a show, with two genres and the year",
                    "Engine Options is in English in every language, with the names and descriptions of the engine's authors"],
              tv: ["Descriptions at the top of Home are no longer cut off after a word like \"Dr.\"",
                   "Passthrough Formats shows TrueHD greyed out, and says why it is not available"],
              mobile: ["The top of Home is taller and looks like the Apple TV app's: the whole picture on a wide screen, a square one from Plex on an upright one",
                       "Home's background is black, in light mode too. On iPhone its name is at the top until you scroll",
                       "Its page dot fills until the next title comes, and titles show their age rating",
                       "On iPad, the top of Home has a short description, as on Apple TV",
                       "On a movie's page, Play moves to its own line when the buttons beside it leave too little room for its label"]),
        Entry(version: "Nether 8",
              all: ["Updated AetherEngine to 7.86.0",
                    "Versions on a movie's page also lists its other editions, by name. Each keeps its own resume point",
                    "MKV files without an index start and seek much faster",
                    "Home rows from Jellyfin and Emby go on loading as you scroll",
                    "Plex servers that refuse large requests load their libraries"],
              tv: ["Passthrough checks the Apple TV's output first, and plays the sound decoded when it would come out as noise",
                   "TrueHD is no longer offered for passthrough: it needs a function Apple does not document. It plays decoded, with its Atmos",
                   "Engine Options has Decode DTS:X, for receivers whose sound cuts out, and Atmos before Upscaling",
                   "Posters no longer show another title's picture for a moment",
                   "Messages say when the server can't be reached"],
              mobile: ["On iPad, leaving the app with the Library menu open no longer crashes it",
                       "The title at the top of Home always matches its picture"]),
        Entry(version: "Nether 7",
              mobile: ["A show's page has tags for picture, sound and subtitles too: those of the episode Play starts, as on Apple TV"]),
        Entry(version: "Nether 6",
              all: ["Nether speaks European Portuguese"],
              tv: ["Choose Nether's language in the Apple TV's Settings, under Apps > Nether, or let it follow the Apple TV"],
              mobile: ["Choose Nether's language in the Settings app, under Apps > Nether > Language"]),
        Entry(version: "Nether 5",
              all: ["In Playback settings, Credits sits with intros, recaps and commercials"],
              mobile: ["On iPad, the Library button in the top bar only opens its menu, and stays on the page you are on until you pick one",
                       "The skip and credits choices in Playback settings show what you picked right away"]),
        Entry(version: "Nether 4",
              all: ["Away from home, videos play in Original quality unless you choose another",
                    "Automatic skips of intros, recaps and commercials count down first, on every device, and Playback settings have the countdown's length",
                    "One setting, Follow Media Server's Tracks, uses the audio and subtitles your server selects, now on Jellyfin and Emby as well as Plex"],
              tv: ["The remote's Play/Pause button resumes a paused video again",
                   "The information window of a movie or episode shows the same tags as its page"],
              mobile: ["Downloads in Settings lists what is downloading, with its progress, and what is saved, with its size",
                       "Swipe a download or tap its three dots to delete it. Downloaded albums are in the list too",
                       "Text subtitles show in Picture in Picture. Picture subtitles, such as PGS, do not",
                       "The tags for the picture and the edition are white, as on Apple TV",
                       "On a sideways iPhone, the buttons at the top of the player sit closer to the edge",
                       "On iPad, the Library button in the top bar still opens its menu after you add a library beside it",
                       "Zooming past black bars works better with slow servers",
                       "At the end of an episode, a card shows the next one with its picture, title and a countdown",
                       "Playback settings have the countdown's length, and a limit on episodes played in a row",
                       "Leaving an episode during its credits marks it as watched"]),
        Entry(version: "Nether 3",
              tv: ["The tags on movie and episode pages have their own line, so the runtime and score show again",
                   "Every button under the player's timeline has an icon and a name",
                   "Speed and Quality have their own buttons beside Audio",
                   "Playback shows everything about what is playing at once"],
              mobile: ["Movie and show pages have their rating at the top, with a choice of source in Home settings",
                       "On iPhone, videos open sideways even with the rotation lock on, and a button turns them upright"]),
        Entry(version: "Nether 2",
              all: ["Every row of the sidebar can be moved, and all but a few hidden",
                    "The progress bar shows chapters, with a switch in Playback settings",
                    "A movie's edition, such as IMAX, shows as a tag on its page",
                    "Nether has its own changelog"],
              tv: ["Press the Siri button on the remote and say a title to search in Nether",
                   "Posters always show a movie's edition, not only when selected",
                   "Fewer buttons in the player: Details is now part of Playback, and a person shows the cast",
                   "The player's Info card shows the tags for what is playing",
                   "The dots on Home stay on the picture when you scroll down"],
              mobile: ["Subtitles are smaller, closer to the size other apps use for the same system setting",
                       "The sidebar on iPad has a Settings button",
                       "Edit in the iPad sidebar and the Sidebar page in settings always match",
                       "Search shows a movie's edition, and its field has a shorter text",
                       "Zooming past black bars is much faster when Plex has preview thumbnails",
                       "The progress bar colors intros, credits and commercials",
                       "The picture at the top of Home ends in a clean edge"]),
        Entry(version: "Nether 1",
              all: ["Full Dolby Vision FEL, with both layers of Profile 7",
                    "Height channels for TrueHD Atmos and DTS:X",
                    "Receiver passthrough, as an experiment",
                    "Sound settings with explanations, and Engine Options for the rest",
                    "Audio and subtitles follow what you picked in Plex",
                    "Tags on movie and episode pages show the picture, sound and subtitles"],
              mobile: ["A player button zooms past black bars"]),
    ]

    /// An entry with nothing for this device is left out.
    static var entries: [(version: String, lines: [String])] {
        let isTV = PlexAPI.platform == "tvOS"
        return list.map { (version: $0.version, lines: $0.all + (isTV ? $0.tv : $0.mobile)) }.filter { !$0.lines.isEmpty }
    }

    static var current: String { entries[0].version }

    /// The entries after the last one seen, at most five. Only the newest when none was.
    static func unseen(since lastSeen: String) -> [String] {
        let versions = entries.map(\.version)
        guard let seen = versions.firstIndex(of: lastSeen) else { return Array(versions.prefix(1)) }
        return Array(versions.prefix(min(seen, WhatsNewRange.limit)))
    }

    /// An entry's heading, in a list that also holds Rivulet's.
    static func title(_ version: String) -> String {
        version.hasPrefix("Nether") ? version : "Rivulet \(version)"
    }
}
