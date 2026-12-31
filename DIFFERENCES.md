# Nether and Rivulet: the differences

Everything a user can notice that is not the same in Nether and in [Rivulet](https://github.com/l984-451/Rivulet), in features and
in design. It describes how things are now, not when they changed: that is in the app's changelog (`NetherChangelog.swift`). The
reasons, and what was tested on a device, are in [HANDOVER.md](HANDOVER.md).

**Compared:** Nether 34 with Rivulet 1.5.0 (150), its `main` on 2026-12-31 (`ce792ea3`). Nether uses AetherEngine 8.0.0, Rivulet 7.87.0.
The Rivulet side was read from its code, not tried in its app.

**Devices:** "All" is Apple TV, iPad and iPhone. "Mobile" is iPad and iPhone. What is not listed works as in Rivulet.

**Contents:** [Picture and sound](#picture-and-sound) · [Audio and subtitle tracks](#audio-and-subtitle-tracks) · [Player](#player) ·
[End of a title](#end-of-a-title) · [Home](#home) · [Movie, show and episode pages](#movie-show-and-episode-pages) ·
[Cards, rows and posters](#cards-rows-and-posters) · [Navigation and search](#navigation-and-search) · [Downloads](#downloads) ·
[Settings](#settings) · [Words and languages](#words-and-languages) · [Look and identity](#look-and-identity) ·
[Left out](#left-out) · [Rivulet's bugs fixed here](#rivulets-bugs-fixed-here) · [Keep this current](#keep-this-current)

## Picture and sound

| What | Rivulet | Nether | Devices |
|---|---|---|---|
| Dolby Vision Profile 7 (FEL) | The enhancement layer's brightness is folded into Profile 8.1 (FEL Curves). Dual Layer only in a copy you build yourself | Dual Layer, which combines both layers, is built in and the default | All |
| HDR10+ films on a TV with Dolby Vision but no HDR10+ | Play as plain HDR10 | Can play as Dolby Vision, with brightness for each scene (HDR10+ as Dolby Vision, off by default) | Apple TV |
| Height channels of TrueHD Atmos and DTS:X | Only in a copy you build yourself. Otherwise lossless up to 7.1 | Built in, chosen with Audio Output | All |
| Audio Output setting | None | Lossless, Lossless with Height, Dolby Surround, and on Apple TV Passthrough | All |
| Receiver passthrough | None | Experimental. It has not worked on the one setup tried | Apple TV |
| Sound adjustments | Stereo with Subwoofer | Also Night Mode, Dialogue Boost, Raise Quiet Films, Headphone Surround and Most Channels | All |
| Engine Options | None | A screen with nearly every other engine option, and warnings when two conflict | All |
| Quality away from home | Auto, which may convert | Original, as at home | All |

## Audio and subtitle tracks

| What | Rivulet | Nether | Devices |
|---|---|---|---|
| Which tracks play | Rivulet's language settings | The tracks the media server selects for that title (Follow Media Server's Tracks, on by default). Picks are saved back. Off brings Rivulet's rules back | All |
| Turning subtitles on again | The saved language | The subtitles that were showing | Apple TV |
| SDH subtitles | Known by the file's mark | Also by a title that says SDH or hard of hearing | All |
| Subtitle Delay | Apple TV only | Everywhere, in steps of 100 ms | Mobile gained it |
| Subtitle size | A fifth larger than other apps show for the same system setting | The same as other apps | Mobile |
| Subtitles in Picture in Picture | None | Text subtitles. Not picture subtitles such as PGS | Mobile |

## Player

| What | Rivulet | Nether | Devices |
|---|---|---|---|
| Buttons under the bar | Info, Chapters, Up Next, Insights, Details, Playback Options, in words only | Info, Chapters, Up Next, Cast, Details, each with an icon | Apple TV |
| Speed and Quality | Cards inside Playback Options | Buttons of their own beside Audio | Apple TV |
| Details | One of two boxes | One taller box with everything about what is playing | Apple TV |
| Info card | HD, 4K, HDR and CC badges, two lines of description | The tags of the title's page, three lines of description | Apple TV |
| Picture card, which moves a wide film up or down | Yes | Left out | Apple TV |
| Chapters on the progress bar | None | The bar is cut into chapters, with a switch | All |
| Intros, credits and ads on the progress bar | Colored on Apple TV only | Colored everywhere | Mobile gained it |
| Info: picture, description, tags, Start from Beginning | Apple TV only | Everywhere | Mobile gained it |
| Black bars that are part of the picture | Pinch to zoom | Also a button that finds the bars and zooms past them | Mobile |
| Turning the screen | Follows the rotation lock | Opens sideways even with the lock on, with a button to turn upright | iPhone |
| Automatic skips | Count down 5 seconds on Apple TV, at once on mobile | Count down everywhere: none, 3, 5 or 10 seconds, and can be stopped | All |
| Details in Live TV | On Apple TV, without the stream's video and audio | Everywhere, with format, HDR, size, frame rate and audio tracks | All |
| Live label | Between the buttons and the bar, where it covered buttons | Above the buttons | Apple TV |

## End of a title

| What | Rivulet | Nether | Devices |
|---|---|---|---|
| Next episode | Apple TV: a card with a picture. Mobile: a small button with a fixed 5 second countdown | The card everywhere, with Apple TV's Countdown and Limit settings | Mobile gained it |
| Leaving during the credits | Marks as watched on Apple TV | Marks as watched everywhere | Mobile gained it |
| After a movie | Nothing | A card offers the next movie of its series, a similar one, or on Plex one of the same genres. It never starts by itself, and has a switch | All |
| Nothing follows | Mobile stays on the last picture | The player closes | Mobile |

## Home

"The hero" is the large picture at the top.

| What | Rivulet | Nether | Devices |
|---|---|---|---|
| What the hero shows at first | Trending | Recently Added. Trending is not offered | All |
| Collections in the hero | No, only playlists | Any collection of the server | All |
| Line under the logo | One genre, with the type on Apple TV and the year on mobile | Movie or TV Show, two genres, year and age rating | All |
| Description | On Apple TV a tagline, or the first sentence: "Dr. Grace" became "Dr." None on mobile | The server's description: up to three lines on Apple TV, two on iPad, none on iPhone | All |
| Awards | None | The biggest award, such as an Oscar win, between laurels. From IMDb, with a setting | All |
| Next episode or finale, all episodes available | None | Labels with air dates from TVmaze, each with a switch | All |
| Hero size, wide screen | At most 60% of the height | The whole 16:9 picture, up to 83% | Mobile |
| Hero size, upright screen | At most 46% of the height | Up to 71%, with Plex's square picture | Mobile |
| Background | A wash of the picture's colors | Black, in light mode too | Mobile |
| Page name | None with a hero | "Home" in large letters over the picture until you scroll | iPhone |
| Page dot | Plain | Fills until the next title comes | Mobile |
| Touching the picture | Nothing | Opens the title's page | Mobile |
| How that page opens | Zooms out of the picture | Slides in from the right | Mobile |
| Details of an episode in the hero | Its own page, or on Apple TV the show's layout with the episode in it | The show's page | All |

## Movie, show and episode pages

Movies and shows follow Apple's TV app. Rivulet's scores, reviews and file details are all still there.

| What | Rivulet | Nether | Devices |
|---|---|---|---|
| Buttons | Play and a row of round ones: versions, watchlist, favorite and more. On mobile, Mark as Watched is behind "…" | Play and Mark as Watched, the rest behind "…". Apple TV keeps its information button, mobile its download button | All |
| Tags | On Apple TV, the file's best picture and sound | What will play: edition, resolution, HDR format, Dolby Vision profile, audio and subtitles. On Apple TV on their own line | All |
| Tags on a show's page | On Apple TV, those of its next episode | The same everywhere | Mobile gained it |
| Label above the logo | None | The award or next episode label from Home | All |
| Stars and director at the top | Apple TV only | Apple TV and a wide iPad | iPad |
| Versions | A list behind a button | A row of cards with the picture, sound and size of each | All |
| A movie's other editions on the same Plex server | Only with a second movie library | Always, by name. Each keeps its own resume point | All |
| Order of the rows | Extras before related titles. On Apple TV, the collection before both | Related, extras, cast, collection | All |
| Related | Leaves out titles of the same collection | Keeps them | All |
| Collection shown | The one Plex names first | A real series before a list such as trending movies | All |
| Collection row | Apple TV only | Everywhere | Mobile gained it |
| Background | A wash of the picture's colors | Black. Apple TV keeps its colors | Mobile |
| Episodes on a show's page | One season at a time. On iPhone as a list | One row that goes on through all seasons, and the season's name follows | Mobile |
| More at the top | Unfolds the description | Opens a window with facts, tags, information and languages | Mobile |
| Marking a whole show as watched | Asks first on Apple TV only | Asks first everywhere | Mobile |
| Release date | Only the year on Apple TV | The full date | Apple TV |
| Information at the bottom | The video's shape, no HDR format. Nothing for what only the show knows | The HDR format instead of the shape. An episode takes studio, genres and region from its show | All |
| The same facts on both apps | Mobile lacks some | Mobile also has video, original audio, region, SDH and audio description | Mobile |
| Critics' reviews | Apple TV: thumbs, in a window | Their own card beside the ratings, with fresh and rotten icons | Apple TV |

### Which page opens

| What | Rivulet | Nether | Devices |
|---|---|---|---|
| Selecting an episode or a movie | One switch, Instant Resume, on Apple TV | Play, its page or its show, chosen for Continue Watching, other rows and a show's page | All |
| An episode's page on Apple TV | The preview card, then the show's layout | One page of its own | Apple TV |
| Menu of an episode | Go to Episode opened the season on Apple TV. On mobile a season opened the show | Details, Go to Show and Go to Season, each opening what it names, less the page you are on | All |
| A season's own page | Apple TV only | Everywhere, through Go to Season | Mobile gained it |

## Cards, rows and posters

Sizes are in points, measured on Apple's TV app.

| What | Rivulet | Nether | Devices |
|---|---|---|---|
| Continue Watching card | Apple TV: a blurred band under gray. Mobile: 282 by 218, Apple TV's shape | The blur grows softly to the bottom. Mobile: about 276 by 190 | All |
| Play symbol on a title not started | No | Yes, as in Apple's app | All |
| "…" on a card | No | On Continue Watching, with the menu of touching and holding | Mobile |
| Episode cards | Four lines of description on Apple TV | Apple TV: five, with the dates on one line. Mobile: Apple's size, about 276 by 245 | All |
| Posters in a row | 128 wide on iPhone, 142 on iPad, 8 apart | 116 and 12 apart on iPhone, 172 and 20 on iPad | Mobile |
| Swiping a row of cards | One card at a time | As far as the swipe's speed takes it, resting on the left edge | Mobile |
| Side margin on iPad | 20 | 34 on Home and on pages with a picture at the top | iPad |
| Titles of rows | Move up when a picture under them is highlighted | Stay still, 13.5 higher | Apple TV |
| Space between rows | About 180 on a title's page | 126, and Continue Watching is closer to the hero | Apple TV |
| Edition on a poster | Always on mobile, on Apple TV only while highlighted | Always. On mobile beside the watched check, not under it, and in search too | All |

## Navigation and search

| What | Rivulet | Nether | Devices |
|---|---|---|---|
| Selecting a movie or an episode under Top Results | Opens its page | Follows the Select settings, like the other results | Apple TV |
| Sidebar | Search and Home are fixed, and Live TV can't be hidden | Every row moves, and all but Home hide | Apple TV |
| Tabs | A fixed order. Only the second tab can be chosen | Can be moved and hidden, except that Home and Library stay and Search is last. Shortcut Tab is the second one | iPhone |
| Sidebar | Its own Edit, beside library settings in the app | Only its own Edit, for the pages under Library and the top bar. It has a Settings button | iPad |
| Library in the top bar | Goes to the page used last and opens a menu | Only opens the menu | iPad |
| The remote's Siri button, while the app is open | Does not open the app's Search page | A short press and a title show the results on the Search page | Apple TV |

## Downloads

| What | Rivulet | Nether | Devices |
|---|---|---|---|
| Downloads screen | Saved titles, in the library. Settings has only the options | One screen in both places: progress, then saved titles with their sizes, albums included | Mobile |
| Deleting one | A swipe | A swipe or the three dots | Mobile |

## Settings

| What | Rivulet | Nether | Devices |
|---|---|---|---|
| Pages, groups, names and order | Different on Apple TV and mobile | The same, except where the devices work differently | All |
| Appearance and Servers pages | Apple TV only | Everywhere | Mobile gained it |
| Cache & Storage | Not on mobile | Everywhere | Mobile gained it |
| Intros & Credits | Skips and credits in separate groups | One group, with the countdown | All |
| Changelog and What's New | Rivulet's | Nether's own first, then Rivulet's | All |
| Signing out of Jellyfin or Emby | At once on Apple TV | Asks first everywhere | Apple TV |

## Words and languages

| What | Rivulet | Nether | Devices |
|---|---|---|---|
| European Portuguese | No | Yes. Engine Options stays in English | All |
| Choosing the language on Apple TV | Follows the system | A page in the Apple TV's Settings > Apps > Nether | Apple TV |
| The same thing on two devices | Often two names | One name, by the rules in [HANDOVER.md](HANDOVER.md#the-same-on-every-device) | All |
| Episode numbers | S2 E5, among other forms | S2, E5 | All |
| A few words | Programme, Go to Live, Watching, Play Version | Program, Go Live, Now Playing, Versions | All |
| Empty pages | Vary | A short title and one sentence on what to do | All |

## Look and identity

- Its own name, bundle ID and icon: a thick N in two close colors on a plain background, without Rivulet's stars.
- The opening animation draws the N, in cooler and softer light.
- One rule for doubt: do as Apple's TV app does on that device. So Home is black on iPad and iPhone and colored on Apple TV.

## Left out

| What | Why |
|---|---|
| Discover and trending | Not wanted. What is shown comes from the owner's servers |
| Watch Together | Its relays allow Rivulet, not Nether |
| Upcoming episodes on a show's page | They come from TMDB, not from the server |
| Trivia, and scores that did not come from the media server | They need the servers of Rivulet's author |
| Scores of live games in Live TV | The same servers. Rivulet's code and button are still there, but the button stays hidden as nothing answers |
| Leave a Tip, and sending diagnostics or crash reports | They go to Rivulet's author |
| CarPlay | Not planned. Apple has to allow it for each app |
| Rivulet's permission for separate Apple TV users | Not requested for Nether's builds |
| The Mac app | Its code stays Rivulet's. Nether does not build it |
| App Store, public TestFlight and downloads | Nether is for its owner's devices only |

Where Rivulet gets the speech model for Generated Subtitles from its author's Apple account, Nether downloads it from Hugging Face.

Not a decision, but true today: the Top Shelf and iCloud sync are kept, and need a paid Apple developer account that Nether does not have yet.

## Rivulet's bugs fixed here

Those still in the version compared above. [What could go to Rivulet](HANDOVER.md#what-could-go-to-rivulet) says which might be offered.

- **All:** collections and playlists chosen for Home, the order of its rows, and moved or hidden libraries stay after a restart. Rivulet
  gives the Plex server another ID from the second launch on, so they come loose.
- **All:** Jellyfin and Emby reports carry the chosen tracks, so the server does not forget them. Never tried on a real server.
- **Apple TV:** Home's first picture loads by itself after a failed start. The hero no longer shows twice on the way back up. Play/Pause
  resumes with height sound. Enhance Dialogue shows the level just picked. Information on an episode's page is not cut off.
- **iPad and iPhone:** skip and credits settings show the new choice. Refreshing does not report an error when the server answers. A page
  opened from a menu no longer has the next one open underneath it. A show's new background appears on Home.

## Keep this current

- A pull request that adds, changes or removes a difference changes its row here. Correct the row, do not add a history.
- After taking in a new Rivulet version: update the versions under "Compared", and remove what Rivulet now does the same way.
- To check this list against the code, see the two commands in [HANDOVER.md](HANDOVER.md#where-things-are).
