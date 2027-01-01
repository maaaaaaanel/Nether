# Handover

For whoever continues Nether: a person, or an AI of any kind. [NETHER.md](NETHER.md) has the rules; this explains the rest. What Nether does
differently from Rivulet, side by side, is in [DIFFERENCES.md](DIFFERENCES.md).
Keep all three current: a pull request that changes how something works, settles a question or closes an open point updates them.

## The project in one minute

- [Rivulet](https://github.com/l984-451/Rivulet) is a Plex app for Apple TV, iPad and iPhone, written in Swift.
- [AetherEngine](https://github.com/superuser404notfound/AetherEngine) is the video engine inside it, a separate package.
- Nether is Rivulet with the engine's optional parts switched on (full Dolby Vision FEL, TrueHD Atmos and DTS:X height), nearly
  all engine options in settings, and changes the owner asked for. Only the owner uses it. It is never published.
- The Apple TV comes first. The Mac app in `RivuletMac/` is Rivulet's: Nether neither builds nor maintains it.

## Where things are

| Place | What |
|---|---|
| `DIFFERENCES.md` | Every difference from Rivulet a user can notice |
| `RivuletCore/` | Code all apps share. No `#if os(...)` allowed |
| `Rivulet/` | The Apple TV app, UIKit |
| `RivuletiOS/` | The iPad and iPhone app, SwiftUI |
| `RivuletCore/Nether/`, `Rivulet/Nether/` | Nether's own code |
| `Scripts/nether/` | Turning the code into Nether, checks, artwork, builds |
| `.github/workflows/nether.yml` | The build for every pull request |

Files join their app by the folder they are in; the Xcode project needs no edit. Most edits to Rivulet's Swift files carry a
`Nether:` comment. To see them all, and then every difference:

```bash
git grep -n "Nether:" -- '*.swift'
```

```bash
git diff $(git merge-base HEAD upstream/main) HEAD -- '*.swift'
```

## Accounts and access

No key, token or certificate is in the repository. Someone taking over needs:

- **GitHub:** this public repository, and the private `nether-builds`. A new owner makes a private repository of their own with
  that name, and the secret `NETHER_BUILDS_TOKEN` here (see [Put it on a device](#put-it-on-a-device)). It must stay private. Its
  two small workflows are a backup: check out Nether, run `Scripts/nether/build.sh tvos package` (or `ios`), keep the file.
- **An Apple Account** to sign the app. A free one works for sideloading, with the limits below. TestFlight, iCloud sync and
  the Top Shelf need the paid Developer Program.
- **Codemagic**, only as a backup for builds. Nothing depends on it.

The name, bundle ID and team come from `Nether.local.json` or environment variables; see `Nether.example.json`.

## The usual jobs

### Change something

1. Read the open issues and choose which go along (see [Small bugs as issues](#small-bugs-as-issues)). Branch from `main`, with a name that says what the work is (`claude/hero-labels`), never one a tool made up. Look in `CLAUDE.md` for the screen you are changing: many odd-looking things there are deliberate.
2. Make the change for Apple TV, iPad and iPhone unless it can only exist on one. Shared logic goes in `RivuletCore/`.
3. Add a line to `RivuletCore/Nether/NetherChangelog.swift` if the owner can notice it, and correct [DIFFERENCES.md](DIFFERENCES.md) if it changes how Nether differs from Rivulet. Start commit messages with the device or area: `Apple TV: …`.
4. Run what works anywhere:

   ```bash
   python3 Scripts/nether/check_fork.py
   ```

   ```bash
   python3 Scripts/nether/engine.py check
   ```

   ```bash
   python3 Scripts/nether/language.py check
   ```

   With a Swift toolchain on Linux, `swiftc -parse <files>` finds typing mistakes. It does not find wrong types or names.
5. Open a draft pull request, collect everything asked for in it, then mark it ready. That starts the Mac builds.
   Only the apps the change can affect are built (see [Read a build](#read-a-build)).
6. When every app that was built is green, give the owner a list of what to test, with the delivered apps.
7. Merge when the owner says it works, with a merge commit. A change to documents only starts no builds.

With an AI, use one chat per pull request and start the next task in a new one. A chat forgets details as it grows, and each new one
starts from these documents. So before a chat ends, whatever it settled has to be written here.

### Small bugs as issues

A small bug does not justify a pull request and a round of builds. It waits as an issue until the next real work.

**Write one**, when the owner says so:

1. Look for an open issue about the same thing, and add to that one instead.
2. Read the code for the likely cause. Ask the owner only what is needed to find the bug. Change no code.
3. Title: the device or area, then what is wrong, as in commit messages: `iPad: logo overlaps the title on show pages`.
4. Body: device and Nether version, what happens, what should happen, how to see it, likely cause and files. Say what is a guess.
5. Labels: `bug` or `enhancement`, and `Apple TV`, `iPhone and iPad` or both. Add `on hold` when the owner says it should wait.
6. Issues are public: no server names, personal details or private screenshots. Name a film or show only when the bug needs it.

**Fix them** with the next work that changes the apps:

1. Tell the owner at the start which open issues go along and which do not, with the reason. NETHER.md says how to choose.
2. One commit for each issue, so one can be undone alone. Its line in the changelog and in the list of what to test, as for any change.
3. Write `Fixes #<number>` for each in the pull request's description, never in a commit message. Merging then closes the issue.
4. When the owner's test shows a fix does not work and it is not repaired there, take its line out of the description and note in
   the issue what was tried. It stays open.

**On hold:** an issue with the label `on hold` is never taken along, however small it is, and does not count towards the five below. Name
it when listing what stays out. Only the owner takes it off hold.

Do not let these wait: a crash or broken playback gets a pull request at once. At about five open issues, suggest a round for them alone.

### Read a build

- A pull request that changes only one platform's folders builds only that app (`Scripts/nether/apps_to_build.py`): `Rivulet/` for Apple TV,
  `RivuletiOS/` for iPhone and iPad. Documents, the release notes and the workflows do not count. Anything else builds both,
  and so does a run started by hand. The first step of the `check` job shows the choice.
- The Mac runners are often taken. GitHub cancels a job that waited about 15 minutes. Run that job again; it is not a fault.
- A push cancels the builds that are waiting or running for the same pull request. When one app is still building, push with `[skip ci]`
  in the message, and start the next build with a normal commit once that app is delivered.
  No notification of it reached the AI watching pull requests 46 and 47, so look at the job itself. A run can be started again only
  once all its jobs have ended. In pull requests 47 and 69 the Apple TV job got a Mac at the third try. In 69 the AI was told when
  everything had passed, but not when a job was cancelled.
- A commit that changes only documents still builds everything while its pull request changes code. With `[skip ci]` in its
  message it starts nothing and leaves a running build alone.
- The Apple TV build takes 11 to 25 minutes, iPad and iPhone 11 to 18.
- A failed build lists its errors at the end of the Build step, all of them at once.
- The step after it proves from the finished app that the engine parts are in it. The last one delivers the app: look for the
  notice "Delivered", because a failed delivery does not fail the build.
- **Not covered:** the unit tests in `RivuletTests/` are neither compiled nor run by any build here. They need Xcode on a Mac.

### Put it on a device

1. Every passing build here also puts its app in the private `nether-builds`: Releases > `pr-<number>`, or `main` for one
   started by hand on `main`. The name shows the commit. It costs no private Mac minutes.
2. Download the `.ipa` from there. Nobody without access to that repository can.
3. Backup, when delivery does not work: in `nether-builds`, Actions > Apple TV, or iPhone and iPad > Run workflow. Ask the owner
   first, every time: Mac minutes there are limited.
4. Apple TV: install it with ATVLoadly, after pairing it with the TV under Settings > Remotes and Devices > Remote App and
   Devices. iPad and iPhone: use Sideloadly on a computer, then allow Developer Mode and trust the account on the device.
5. With a free Apple Account the app stops opening after 7 days until it is installed again. ATVLoadly and Sideloadly can
   renew it. Installing over the old app keeps its settings.

**The delivery token.** The secret `NETHER_BUILDS_TOKEN` of this repository holds a fine-grained access token of the owner that
reaches `nether-builds` only, with Contents read and write. It expires. Then builds still pass but show "App not delivered": make a
new token and replace the secret. `Scripts/nether/deliver.sh` stops when the target is not private.

Sideloaded builds have no app extensions, so the Top Shelf cannot work in them, nor iCloud sync with a free account.

### Take in a new Rivulet version

1. The first time in a new clone: `git remote add upstream https://github.com/l984-451/Rivulet.git`
2. ```bash
   git fetch upstream main && git merge upstream/main
   ```
3. Conflicts: keep Rivulet's new code and put the `Nether:` change back into it. If Rivulet now does the same thing, drop ours.
   Files Nether deleted stay deleted; NETHER.md lists them.
4. Look for new features that call the author's servers and switch those off, as `TMDBConfig` and `InsightsConfig` do. This
   should find only `DiagLog.swift` and `TMDBTransportTests.swift`: `git grep -l gurleystudios -- '*.swift'`
5. If Rivulet moved the engine, compare its version with ours and keep the newest that is at least 7.85.0, with all traits on except `BitstreamMediaClock`.
6. Run both checks above. `check_fork.py` finds lost settings. `apply.py` stops with a message when Rivulet moved something it
   edits; run it only in a throwaway copy.
7. If Rivulet has added Portuguese itself, follow the end of [Languages](#languages). If not, translate its new
   texts into `Scripts/nether/pt-PT.json`: `language.py check` lists those in its catalogs, and the build lists the rest. Until
   then they show in English.
8. Read what git merged by itself too, not only the conflicts: Rivulet's new code does not know what Nether lets people hide or move.
9. Rivulet's `.xcode-version` follows the author's Mac. Keep ours, unless the build needs the newer one.
10. Update [DIFFERENCES.md](DIFFERENCES.md): the versions compared, and what Rivulet now does the same way.
11. Tell the owner what is new and what to try.

A syntax check runs on Linux, though types are checked only by the Mac builds: `docker run --rm -i -v "$PWD":/work:ro -w /work swift:6.2
xargs -P8 -n1 swiftc -frontend -parse -swift-version 5 -enable-bare-slash-regex`, with the changed Swift files on its input.

### Take in a new engine version

Follow "Updating the engine" in NETHER.md. The checks fail while a new option is not accounted for, or while `Package.resolved` has other
versions of the engine's own packages than the engine was released with. `engine.py update` moves those by itself.

### A new iOS, tvOS or Xcode

- Installed apps usually keep working on a new system. Try playback, HDR, audio output and the remote first.
- For a new Xcode, change `.xcode-version`, and `runs-on` for a new major version, here, in `nether-builds` and in
  `codemagic.yaml`. Check first that Rivulet and the engine build with it.

## TestFlight

`testflight.yml` ("Send to TestFlight") builds both apps and sends them to TestFlight. It runs only when the owner starts it, and has
not been used yet.

- Internal testers only: the export option `testFlightInternalTestingOnly` makes Apple hold each build to that.
- The archive is unsigned, because signing while building needs a development certificate and a registered device.
  `testflight_sign.py` then gives it a placeholder signature with its capabilities, and the export replaces that with the real one.
- The workflow keeps no copy of the app. Its logs are public, so it must never print names or account details.

## iCloud sync

**Waits for a paid developer account.** The owner decided on 2026-12-28 to test it and work on it then, not before. Everything here comes
from reading the code at Nether 29. Nothing has been tried on a device.

It is Rivulet's, in `RivuletCore/Sync`. The switch is in Settings, Servers, iCloud Sync: off by default, one for each device. A build
signed with a free account cannot sync (`SyncCatalog.cloudAvailable`).

**What syncs**

| What | How |
|---|---|
| Servers: Plex, Jellyfin and Emby sign-ins | One encrypted CloudKit record (`AccountVault`) |
| Live TV sources: Dispatcharr, Tvheadend, Threadfin, Xtream Codes and playlists, with logins and later edits | The same record |
| Audio and subtitle preferences: language, subtitle mode, `Follow Media Server's Tracks` | Apple's key-value store (`PreferenceMirror`) |
| Home rows, hero, sidebar and library order, sorting, most playback settings, content filter, Live TV layout and favorites, photo slideshow | The same store. The full list is `SyncCatalog` |

Tracks picked for one title are saved on the media server while `Follow Media Server's Tracks` is on, and watch progress always is.
Neither needs iCloud.

**What does not sync:** sound, passthrough, Dolby Vision, upscaling, engine options, streaming quality, audio delay, subtitle height and
delay, Easter Eggs, app icon, downloads, recent searches, saved profile PINs, the content filter's list address, and on iPhone the
Shortcut Tab and whether playlists show.

**Gaps found**

1. Live TV favorites from Plex and Dispatcharr stay on one device when the channel's id holds the server's address
   (`isSyncableChannelId`). A stable server id in its place would fix it.
2. A changed Plex, Jellyfin or Emby sign-in does not replace the old one on a device already signed in (`updatesInPlace: false`).
3. iPhone and iPad may keep showing the old Home rows and sidebar order until the app reloads. Only `RivuletApp.swift` sets
   `CloudSync.onPreferencesApplied`. `RivuletiOSApp.swift` says its views read the settings live, but `BrowseStore` holds
   `libraryOrder` itself and waits for `HomeRowSettings.changedNotification`.
4. Only one user of each Jellyfin or Emby server syncs, the one it was signed in with (`vaultCredential`). Users added later do not.
5. Sign-ins and sources are read when the app opens or comes back to the screen, and after a change on that device. Nothing announces a
   change made on another one.

Know also: Apple TV, iPhone and iPad share the order and hidden rows of the sidebar, so hiding one on a device hides it on the others.
When a setting changed on both sides, iCloud's value wins.

**When there is a developer account**

1. Create the container `iCloud.<bundle ID>.sync` and deploy the record type `Accounts` to production, which TestFlight builds need.
2. Test before changing anything, with two devices on the same iCloud account: a server, a Live TV source, an edit of that source, a
   favorite channel from each kind of source, a Home row, the subtitle language, and signing out of this device and of all.
3. Fix gaps 1 to 3.
4. Suggested, for the owner to decide: sync subtitle height, subtitle delay, Easter Eggs and the other Jellyfin and Emby users, and show
   when it last synced and what is included. Sound, passthrough, Dolby Vision, engine options and audio delay should stay with each device,
   because they depend on the TV and the receiver.

## Languages

Rivulet comes in German, Greek, French, Russian and two kinds of Chinese. Nether adds European Portuguese (`pt-PT`).

The owner installed it on 2026-12-24 and said it works. An AI wrote the texts, so odd wording may still turn up.

**Rivulet's way.** Each app has string catalogs, `Localizable.xcstrings` and `InfoPlist.xcstrings`, with every language of a text
side by side and the English text as the key. The languages are also listed under `knownRegions` in the Xcode project. The app
follows the system's language.

**Nether's way.** Portuguese is in one file, `Scripts/nether/pt-PT.json`. For a build, `apply.py` calls `language.py`, which puts
it into the catalogs of a throwaway checkout, and adds the region to the project. The built app is the same as with Rivulet's way.

- Why: Rivulet changes its catalogs with almost every new text. Some 1,600 entries of ours in there would conflict on updates.
- The price: Xcode does not show Portuguese when the project is opened without `apply.py`.
- Nether's own texts have Portuguese only. In Rivulet's other languages they show in English.
- The compiler finds texts in `String(localized:)` and `Text("...")`. Plain strings stay English.
- The Engine Options screen is English on purpose (owner, 2026-12-25). It is mostly a debug menu, and its words should match what the
  engine's authors write, so their docs can be searched for them. `AudioSettings` has its own translated texts for the sound settings
  that change the same options.

In `pt-PT.json` a value is a text, `{"one", "other"}` for a singular and plural, or a whole catalog entry when two numbers each
need a plural. Write `%1$@`, `%2$lld` where a text takes more than one value. `language.py check` fails when the values differ.
Texts that name Rivulet keep that name there; `apply.py` changes it to Nether as in every other language.

**The choice on iPhone and iPad.** The system offers it in Settings > Apps > Nether > Language, and restarts the app itself.
`UIPrefersShowingLanguageSettings`, set by `apply.py`, asks to show the row even when the device has a single language.

**The choice on Apple TV.** Neither Apple's guides nor the owner's other apps show a language row for each app on tvOS, so:

1. `Rivulet/Nether/Settings.bundle` gives Nether a page in Settings > Apps, with Same as Apple TV and the languages. The system
   stores the choice under `nether.language`.
2. `AppLanguage.start()` is the first line of `RivuletApp.init`, before anything reads a text. It passes the choice to
   `AppleLanguages`, the key the system reads an app's language from, or removes that key for Same as Apple TV. Apple calls the
   key an implementation detail, so look here first if a new tvOS breaks this.
3. A running app cannot change its language. When it comes back to the front after a change, an alert in the new language closes
   it. tvOS gives an app no way to open itself again.
4. `HouseholdDefaults` leaves both keys out of the copy that all Apple TV users share. That copy is put back at launch and would
   undo a choice made while Nether was closed.

A new language needs its code in `Values` and its own name in `Titles` of `Root.plist`, in the same place in both lists. Developers
reported since tvOS 15 that such a page can show the default although another choice is in use
([forum thread](https://developer.apple.com/forums/thread/693815)). Only if the page does not work at all should the choice move
into the app's settings.

**Giving Portuguese to Rivulet.** The owner would like this one day. Rivulet has taken languages from others the same way: German,
Greek and Russian, the last in [its pull request 1007](https://github.com/l984-451/Rivulet/pull/1007). Only when the owner asks:

1. The owner reads the texts in the app first. It would be the owner's contribution, and an AI wrote them.
2. Start from Rivulet's `main`, not from Nether. Add only the texts that are in Rivulet's catalogs, about 1,590, to the catalogs
   of the Apple TV, iOS, Mac and Top Shelf apps, and `"pt-PT"` to `knownRegions`. About 90 texts of the Mac app are not translated yet.
   `InfoPlist` must say Rivulet, not Nether.
3. Run Rivulet's `SettingsDescriptorLengthTests`: descriptions on Apple TV must fit three lines.
4. Leave out the Apple TV language page. It is a feature of its own, and Rivulet's author may not want it.

Once Rivulet has Portuguese and Nether has merged it, delete those texts from `pt-PT.json`, or ours will replace theirs. Remove the
`knownRegions` line from `apply.py` too. Keep the file for Nether's own texts, and keep the language page.

## Decided, do not reopen without the owner

| Decision | Why |
|---|---|
| A fork, not an app of our own | Rivulet's interface is what the owner wants, and updates keep coming |
| Public repository, no published app | Free Mac builds. Dolby patents may cover the dual-layer code, and the licence is noncommercial |
| Rivulet's name stays in its files; `apply.py` renames at build time | Updates merge without conflicts |
| Audio and subtitles follow the media server, with one setting for every server | The owner uses several Plex apps and wants the same choice in all of them. Per-server settings make no sense to them |
| Jellyfin and Emby support stays | The owner may change media server one day |
| Original quality at home and away | The owner does not want Auto to convert a video unasked |
| Texts are the same on every device, by the rules in [The same on every device](#the-same-on-every-device) | The owner uses all three and wants one app |
| "Skip Ad", not "Skip Commercial", and "program", not "programme" | The owner chose both on 2026-12-29. The setting is still called Commercials |
| Settings have the same pages, names and order on every device, unless a device works differently | The owner found Home on iPhone and Appearance on Apple TV confusing |
| The language is chosen in Apple's own Settings, on every device | The owner wants it there, not in the app |
| Portuguese is kept outside Rivulet's string catalogs, for now | Updates merge without conflicts. See [Languages](#languages) |
| Subtitle size and style come from the system settings | That is how native apps do it |
| Movie credits get a Skip button and never skip on their own | A wrong marker would cut off the movie's ending |
| A movie offered after a movie never starts by itself | Nobody chose it, and scenes after the credits would be cut off |
| Only a series offers its next movie. Lists, such as award nominees or trending, do not | "Next" means nothing in a list. In doubt, a similar movie is better than a wrong next one |
| Pinch to zoom stays as Rivulet made it and is not remembered | The owner likes it. The black bars button is separate |
| Look and behaviour follow Apple's own apps | When in doubt, do what the Apple TV app does |
| No Discover, trending or Watch Together | Not wanted. Metadata comes from the Plex server |
| Home always stays, on every device | Hiding it kept the iPhone app from opening, and the app is built around it. It can still be moved |
| No upcoming episodes on a show's page | The owner left them out when Rivulet 1.4.2 (149) added them (2026-12-29). They come from TMDB, not the media server. Rivulet's list has only episodes that have not aired: it never shows aired ones missing from the library. The switch is `Nether.listsUpcomingEpisodes` |
| Award and episode labels, on Home and on a title's page, are the one exception | Awards and air dates are not on the media server. Each has its own switch, and nothing is asked for one that is off |
| Details at the top of Home opens the show, and a Go to entry opens the page it names | The owner took Rivulet's show page with an episode in it for a second show page. See [Show, season and episode pages](#show-season-and-episode-pages) |
| Small bugs wait as issues and are fixed with the next work | A pull request and a round of builds for each is too much |
| Sideloading before the paid Developer Program | Test first, pay later |
| No Picture card in the player | Rivulet's moves a wide film up or down for projectors. Its code remains in `PicturePosition` and the view model |
| No microphone button of our own in Search | The owner wants Apple's or none |
| A dotted build number, like `261223.2048` | tvOS needs a new one to refresh the icon, and Rivulet's own What's New stays closed |

## What is known

**Confirmed by the owner on Apple TV:** full FEL; TrueHD Atmos and DTS:X height; Plex's audio and subtitle choices; the tags on
movie pages, on a line of their own (`tagRow` in `MediaDetailChromeView`); editions; search with the remote's Siri button; the
player's buttons with icons, Speed and Quality as tool buttons (`PlayerRailView`), and the taller Playback pane
(`showsEverything` in `PlayerDetailsPaneView`). **On iPad and iPhone:** subtitle size, the sidebar,
editions, the score at the top of a page, intro and credits colors. **On iPhone:** videos open sideways whatever the rotation lock
says, with a rotate button, and the screen turns back afterwards (`IOSPlayerRotation`; iPad is left out on purpose).

**Receiver passthrough does not work on the one setup tried.** With engine 7.85.0 it played white noise. With 7.86.0 it plays nothing
(owner, 2026-12-25; the formats tried were not said). The noise probably came from tvOS's output clock (formats.md, "The output clock"),
which the engine now checks for Dolby Digital, Dolby Digital Plus and DTS. The silence is not explained. The engine's docs name one
cause: a receiver without a decoder for a format stays silent. The owner thinks it is the setup and does not need passthrough.

**No TrueHD passthrough.** TrueHD, and DTS-HD High Bit Rate, need eight channels, and those get the right clock only through a property
Apple does not document. The engine compiles it with its `BitstreamMediaClock` trait. Nether leaves that off: Apple allows public
functions only, many TVs do not pass eight channels on, and TrueHD Atmos already plays decoded with its heights. The two settings hide
themselves (`EngineOptions.sendsEightChannels`) and come back in a build with the trait. Passthrough Formats shows TrueHD greyed out
instead, as the owner asked, so it is clear that it is possible and left out on purpose.

Search has no microphone in its field on the owner's iPad and iPhone, though `searchDictationBehavior` asks for one. Apple staff
said in January 2025 that `searchable` has no supported way to show it (developer forums, thread 773494). The owner does not
want a button of our own.

**Tested by the owner on 2026-12-24 and reported correct, with how each works**
- Apple TV: the remote's Play/Pause button did not resume a paused video, while a click did. Very likely cause, from the engine's docs
  (AE#1284): with TrueHD Atmos or DTS:X height sound, the engine keeps a silent Atmos stream running for 60 s after a pause. tvOS
  takes that for playback and sends the button as "pause", which did nothing, and the press itself was dropped as its copy.
  `PlaybackInputCoordinator` now plays when "pause" reaches a video paused in the last 65 s. An earlier fix, a longer window for
  dropping the second copy, did not help on the device.
- iPhone and iPad: subtitles in Picture in Picture. The app's own subtitles cannot reach that window, so Apple's player draws them
  there from the engine's copy (`prepareNativeSubtitles`, `setPictureInPictureActive`). Only text
  subtitles: the engine could read picture subtitles (PGS, VobSub) as text, but the owner does not want text recognition. On the
  engine's software route (dual-layer FEL, AV1) it draws both kinds into the picture itself. Live TV has none there.
  The owner's test of the version before this, SRT in two Profile 7 remuxes: FEL showed them, MEL (Apple's player) did not.
- iPhone: the player's top buttons sit closer to the edge when it is sideways, where there is no status bar to leave room for
  (`controlMargins` in `IOSPlayerChrome`).
- iPhone and iPad: one downloads screen (`IOSDownloadsView`) in Settings > Downloads and in the library: what is downloading with a
  bar, then what is saved with its size, music as one row per album. Swipe or the three dots to delete. Quality, cellular and
  Delete All are a page behind it. `DownloadList` in `RivuletCore/Nether` makes the rows. A title played from Settings closes
  that sheet first, because the player opens from the root.
- iPhone and iPad: white tags for the picture and the edition, outlined for sound and subtitles, as on Apple TV. Apple TV's
  information window shows the page's tags too. Everything uses `DetailTags`.
- Original quality away from home by default (`StreamingQuality.awayDefault`). Plex's relay still converts: it is too slow.
- iPhone and iPad: the next episode's card (`IOSUpNextCard`), with the rules of the Apple TV player in
  `RivuletCore/Nether/UpNextCard.swift`: it opens at the credits marker, or one countdown before the end without one, or when the
  credits are set to play out. The Countdown and Limit settings are Apple TV's. Tapping X closes it for that episode, and the controls
  keep a Next Episode button. The countdown waits while the video is paused, during a scrub and behind a sheet. In Picture in
  Picture nobody can close the card, so the credits play out. Leaving an episode in its credits marks it watched, as on Apple TV.
  On a sideways iPhone with the controls up it shrinks to a button.
- Plex's audio and subtitle choices on all three devices, with the setting renamed to `Follow Media Server's Tracks`.
- iPad: the top bar's Library button only opens its menu, and the page changes on a pick. Library stands for its whole section, so
  the tab view asks for the page used last. `tabSelection` in `IOSRootView` refuses that, and `IOSLibraryItemTap` tells a tap on
  Library from one on a pinned page by where the finger was, and takes the tab bar back should it have moved. Rivulet opens the page.
  Known: the highlight in the bar jumps to Library and back on a tap. UIKit moves it before the refusal arrives. The owner is fine with it.
- iPhone and iPad: the skip and credits pickers kept showing the old choice, although the new one was saved and used. SwiftUI redraws
  only for state a view reads, and the observed keys were never read. They now use `trackBinding`. Rivulet has the same bug, on the Mac too.
- One Intros & Credits group in Playback settings, in the same order in both apps: intros, recaps, commercials, credits, the
  countdown, community markers. Autoplay follows it. Rivulet had Credits under Autoplay on Apple TV.
- Automatic skips count down on every device (`SkipCountdown`, 5 seconds by default). Apple TV always had 5; iPhone and iPad skipped at
  once. Stopping it leaves the Skip button. Credits have no automatic skip: for episodes the next episode's countdown does that.
- iPhone and iPad: a show's or season's page has the tags of the episode its Play button starts (`episodeSource` in
  `IOSDetailVersions`), as Apple TV's does (`playTargetSource`). Never a mix of the seasons: that would claim every episode
  has it all. Tested on iPhone.
- Versions on a movie's page lists the movie's other editions from the same Plex library. Plex keeps each edition as a movie of its own
  with the same guid. Rivulet asked the movie's own server only when it had a second movie library (`TitleCopies.servers`). Rows start
  with the edition (`VersionPicker.Option.edition`), and an edition never takes over another's resume point. Jellyfin and Emby have no
  editions of this kind.
- Nether 8 as a whole (engine 7.86.0, Rivulet up to 2026-12-24): on 2026-12-25 the owner reported that everything seems great. Only
  passthrough stayed silent, see above.
- iPhone and iPad: the top of Home after Apple's TV app, which the owner gave as the reference (`IOSHeroLayout`,
  `IOSHeroArtwork`). On 2026-12-25 the owner reported that it looks amazing on both.
  - Wide screen: the 16:9 picture whole, up to 83% of the height. Upright screen, iPad too: up to 71%, with Plex's `backgroundSquare`.
    An upright iPhone has "Home" in large letters over it, gone once the page scrolls.
  - Plex sends the square picture only with a title's full metadata, so it comes with the request for the logo (`PlexLogoResolver.backdrops`).
    Without one, and on Jellyfin and Emby, the wide picture is cropped. How many titles have a square one is unknown; older ones may
    need Refresh Metadata.
  - Shade (`IOSHeroScrim`): on a wide screen about half dark at the bottom edge, on an upright one black below the logo. Measured on the
    owner's screenshots of Apple's app. Measure on a bright picture: a dark one makes the shade look stronger than it is.
  - The page behind it is black, in light mode too (`IOSBlackPage`), and so are library, Discover and Favorites pages with such a picture at the
    top. Apple TV keeps its colored page: the owner wants each as Apple's own app is on that device. A title's page is black too since Nether 13.
  - Beside the white Play, Details is a round button with only an "i" in a circle, as on Apple TV, where Apple has a plus for its watchlist. The owner wants it so.
  - The page margin was kept at 20 points then. Since Nether 25 it is Apple's 34 on iPad, see there.

**Confirmed by the owner on 2026-12-26, with the reasons**
- Movie and show pages: the full release date on every device (`ReleaseText`), the year when the server has no more. Apple TV had only
  the year. In Portuguese a release is "Lançamento", never "Estreia", which is for episodes going on air.
- iPhone and iPad list what Apple TV did about the file: video, original audio, region of origin, SDH and audio description
  (`DetailFacts`, used by both). "Original Audio" is the file's first audio track, as Rivulet has it: servers don't give the real one.
  Left different on purpose: Apple TV has the episode counts in its pop-up, and shows at most 4 genres and 2 studios for lack of room.
- The opening animation left a jagged line on the N's first leg. Rivulet gives each spot to the nearest stretch of the line, so the
  diagonal took part of the leg. `brand.py` now paints as a round brush does, and `LaunchSplashAnimation.slices` closes the gaps
  between parts drawn at different times.
- Labels at the top of Home (`HeroBadges`), on all devices and for every media server:
  - **Awards.** The app downloads the whole files of [IMDb-Awards](https://github.com/Kometa-Team/IMDb-Awards) for nine awards every
    other day and keeps them in its caches folder. None of the data is in this repository: it comes from IMDb, whose terms allow
    personal use only. One award per title: a win before a nomination, then the bigger award, the bigger category, the newer one. The
    order of the awards and which prizes count are in `HeroAward.Event`; small categories show without their name. The badge is text
    between two of Apple's laurel symbols. Never use an award's logo or statuette.
  - **Next episode.** "Every Wednesday" while a season is running and another follows a week later, else the day.
    A season's or series' last episode is called its finale, only when TVmaze knows the season's length, dates every episode and, for
    a series, marks the show as ended. Air dates from [TVmaze](https://www.tvmaze.com/api), up to 14 days ahead, asked twice a day per show by IMDb or
    TheTVDB ID. The date is when it airs, not when the server has it. Without a time, it counts all day.
  - **All episodes.** The newest season is over and the server has as many episodes of every season as TVmaze lists, specials aside. A
    server that numbers a show differently shows no label rather than a wrong one.
  - Apple TV and an iPad on its side show both kinds. An iPhone and an upright iPad have room for one: next episode, then award, then all
    episodes. The rules ran on Linux with the real files and sites; how it looks was only seen in mockups.
- Engine Options in English, in the engine authors' words. Choices keep their stored values, which are the older names (`names` in
  `EngineOptions.values` maps them), so choices made before still apply. The Line Art warning compared with a wrong stored value and
  always showed; fixed.
- One info line on all devices, `HeroInfo`: movie or TV show, two genres, year, then the age rating.
- The description at the top of Home. On Apple TV it was cut at the first full stop, so "Dr. Grace wakes up" became "Dr.". Rivulet
  has this bug too. It now fills up to three lines and ends in "…" (`HeroDescription`).
  Never a tagline: Nether 9 to 11 preferred the server's, which was in English for titles whose description was in Portuguese. iPad has it in two lines. iPhone has none,
  on purpose, as in Apple's TV app.
- iPhone and iPad: Settings > Cache & Storage (`IOSStorageSettingsView`). Rivulet has it on Apple TV and Mac only. Clearing also forgets the
  labels at the top of Home, on Apple TV too. Downloads stay.
- iPhone and iPad posters: a movie's edition is left of the watched check, in one row (`plexWatchState`). It was pushed below it.
  Apple TV has the check in another corner.
- SDH and audio description are explained in full on every device (`MediaSource.accessibilityRows`). Apple TV's columns had a short text.
- Home's first picture stayed empty after some launches on Apple TV until another slide was opened. The cause:
  when Home's rows are not ready at launch, Rivulet looks for trending titles for the hero (`selectHeroItemsIfNeeded`). Nether has none, so
  the search ends empty, by then often after the slides from Recently Added are up, and `resolveHeroWithHubFallback` cleared their
  picture. The slides had not changed, so nothing asked for it again. It now keeps the picture of the slide on screen, and
  `revendHomeMediaHeroIfChanged` asks again when a picture is gone and its slides are not. The bug is Rivulet's too, for a hero that shows lists.
  The earlier fixes did not solve it and stay because each closes a real gap: asking again after a failure (`HeroBackdropRetry`, Nether 9), changed
  URLs that reach the hero, and connections of their own with a 12 s limit for pictures that fill the screen
  (`ImageCacheManager.fullSession`).
- Nether 13: movie and show pages after Apple's TV app, on every device. The owner gave Apple's pages as the reference and approved mockups. The
  condition was to lose nothing Rivulet or Nether showed, so Apple's look carries our tags, scores, reviews and file details.
  - **Top:** the label from Home (`HeroBadges`), the logo, type and genres, the description, then year, length, score and age rating, then
    the tags. A wide screen adds the stars and, for a movie, the director at the trailing edge.
  - **Buttons:** Play and mark as watched, which the owner wanted in the place of Apple's watchlist button. The watchlist comes first in the
    "…", then favorites, playing from the start, playlists and refreshing (`IOSPlexItemMenu`, `DetailPageMenu`). Apple TV keeps its
    information button. A show asks before it marks all of its episodes (`ShowWatchPrompt`, Rivulet's, now shared).
  - **iPhone tags** stay on one line that scrolls sideways, with the subtitles as a speech bubble and a language code
    (`LanguageCode`): in two lines they looked untidy to the owner. iPad and Apple TV have the full text.
  - An episode's card on iPhone and iPad is 0.89 as tall as it is wide, measured on Apple's iPhone app (exactly: see Nether 25). The first try was 1.14, which the owner
    found too tall. The rest of the pages the owner found right on iPhone and iPad.
  - **Versions** are a row of cards under the top (`VersionCard`), only when there is a choice, with a check on the one Play uses. A show's
    are its next episode's, so they are in the "…" instead. On Apple TV, copies found late are added only while the page rests at its top,
    so no row moves under the remote.
  - **Order of the rows:** versions, episodes, trailers, related, extras, cast, collection, about, then the information columns.
  - iPhone and iPad pages are black in light mode too, Apple TV's stay colored, each as in Apple's app.
  - Left out from Apple's pages: sharing, where to watch, purchases, provider icons and content warnings. The server has none of it.
  - Apple TV's page for a single episode keeps Rivulet's layout.
  - Rivulet's files hold the frame, our parts are new files: `IOSDetail*.swift` in `RivuletiOS/Nether`, and `DetailPageMenu`,
    `DetailHeroLabel`, `VersionCardCell` and `CriticReviewsCard` in `Rivulet/Nether`. Rivulet changes to `IOSPlexDetailView` or
    `MediaDetailChromeView` will conflict and need reading.
- Apple TV: the ratings under About have the icons of the page's top (`MediaRating.emoji`), as iPhone and iPad already had.
- A page's information: the video line has Dolby Vision, HDR10 or HDR10+ too, and the aspect ratio is gone, as the owner sees no use for it.
  Languages go through `LanguageCode.display`: Plex sends a name, not a code, which Rivulet's Apple TV page wrote in capitals.
- Collections at the top of Home, on every device and server (Settings, the hero, Collections). A chosen one is kept with the hero's playlists
  (`HomePlaylistPins`, `isCollection`), so sync and reset cover it. `HeroCollections` lists them by library. Watched titles are left out, as
  for the watchlist. Home's limit of ten, taken in turn from each list, is Rivulet's (`HomeHero.cap`) and stays: the owner wants a limit and
  is fine with that one. Rivulet's reset text said "Trending only", which is not what Nether's reset does, so it is replaced.
- iPhone and iPad: a show's picture at the top of Home was the old one after the owner had changed it in Plex. A season's address in a Home row
  still named the old background, and Plex answers an old address with the resized copy it made then. Clearing the app's cache could not
  help. Home now asks for the show's current backgrounds (`HeroBackdrops`), in the request that finds the logo, and waits up to 1.5 s for
  them. Apple TV loads the original file and did not have this. The cause fits all the owner saw but was not measured on the server.
- Nether 15: on iPhone and iPad, a collection's check in the hero's settings changes at once. It only did after leaving the screen: SwiftUI
  does not draw a library's rows again while its list of collections is the same. Each row now watches the choice itself
  (`HeroCollections.chosenIDs`). On Apple TV, a critic's long byline no longer pushes the review out of its card (`CriticReviewsCard`):
  the card's edge had the same layout priority as the text.
- Nether 15, Apple TV: turning subtitles off and on gave English instead of the Portuguese track that Plex had selected. The menu's On used
  Rivulet's saved language, which Nether does not write while it follows the server. It now goes by the last subtitle shown
  (`ServerTracks.trackToTurnOn`), or the device's language when there is none. iPhone and iPad list the tracks and have no such switch.
- Nether 15: the owner reported that a subtitle picked while playing did not reach Plex. With Nether 15 it does, on all
  three devices. Two gaps were closed, and which of them was the cause is not known: a
  pick was dropped without a word when the player's list and Plex's differ, such as a subtitle file that did not load (`ServerTracks.streamID`
  now takes the nearest stream), and a failed request was not repeated. Both are in the diagnostics log as `[tracks]`. If it comes back,
  find out whether the title's subtitles are in the file or beside it, whether another version of the title is shown in Plex, and whether
  something else changes the selection on the server afterwards.
- Nether 16, Apple TV: a show's information columns and its information window have the video, languages and accessibility of the episode Play
  starts, as iPhone and iPad had. The tags at the top already did. A show has no file of its own, so the columns said "Unknown". Both read
  `shownSource` (`RivuletCore/Nether/EpisodeSource.swift`). The columns ask again after watching, and keep their focus card when they change.
  The information window of a season's own page has them too, from the season's episode that Play starts.
- Nether 16, Apple TV: critics' reviews have the tomato and the green face of the scores, as iPhone and iPad had. They were a green and a
  red thumb (`CriticReview.Verdict.emoji`).
- Nether 16: the owner saw a gap between a logo and the label above it, on some titles. The code had one cause for sure: a wide logo stood in
  a box of full height, in its middle on Apple TV's Home and at its bottom on iPhone and iPad. The view is now as tall as the logo is drawn
  (`HeroLogoView`, `hugsLogo`). The other is transparent margins in the logo files, which `LogoTrim` cuts at Home's top, on a title's
  page and in the small logo over Apple TV's episodes. Whether the owner's files have such margins was not looked at. Continue Watching's cards
  and the pause screen are left alone. A logo that had a margin is now drawn larger.
- Nether 17: an episode's page showed no studio, genre or region of origin in the information at the bottom. Servers keep them on the show,
  and the page read only the episode. `MediaItemDetail.filled(from:)` (`RivuletCore/Nether/ShowFacts.swift`) takes what is missing from the
  show, on both apps and in Apple TV's information windows. What the episode says itself wins.
  Seasons lack the same things and take them from the show too: on iPhone and iPad at the bottom of the page, on Apple TV in the
  information window, because a season's page there has no information columns. That window never listed the studio, and only the first
  genre, for any title; it now has a row for each.
  How to open that page: [Show, season and episode pages](#show-season-and-episode-pages).
- Nether 17, iPhone and iPad: on the owner's iPad, scrolling the player's Details stuttered, and with a TrueHD Atmos file it crashed. Neither
  happened on iPhone. From the code: the player's screen is drawn again at every tick of its clock, about 20 times a second, and the sheet's
  `List` was rebuilt with it. The sheet now reads once a second, is drawn only when a row changes, and is plain rows instead of a `List`.
  That explains the stutter. Both are gone on the owner's iPad. What crashed is not known: the guess is that the list failed on rows
  changing under the finger, and no crash report was seen. Do not put a `List` back there.
- Nether 18, iPhone and iPad: a tap on the picture at the top of Home opens the title's page, as in Apple's TV app (`pageLink` in
  `IOSPlexHomeHero`). An episode or season opens its show, and since Nether 21 Details does too. It is a clear link over each
  page of the pager, so a swipe still pages. The library pages' hero is the same view. Apple TV has no touch, so nothing changes there.
- Nether 18: what selecting a title does is a setting (`SelectAction` in `RivuletCore/Nether`), in Appearance on every device, under When You
  Select (or Tap) a Title, with Apple TV's Preview Card. Four places: episodes in Continue Watching, movies in Continue Watching, episodes
  in any other row, a grid or Search, and the episode list of a show's or season's page. Play, the title's page, or the show's page,
  where each makes sense.
  - Until something is chosen, Continue Watching plays on Apple TV and opens the page on iPhone and iPad, as before. An episode in another
    row opens its page, which on Apple TV is the episode's own since Nether 21.
  - On Apple TV they replace Rivulet's Instant Resume row. Its stored value is still read as the starting choice
    (`playsContinueWatching`), so put its row back never: it would do nothing once a choice is made.
  - Apple TV: Episode Page opens the episode's own page, since Nether 21. Show Page opens the show, with its
    preview card if that is on. In the card a row's episodes are their shows, one card for each (`ShowCards`).
  - Left alone: movies outside Continue Watching and shows always open their page. So do a playlist's entries
    on Apple TV, whatever is chosen.
  - iPhone and iPad: rows, grids and Search go through `IOSSelectLink`. Its long press menu always has Details, for the title's page,
    except a season's, which has Go to Show and Go to Season.
- Nether 18: iPhone and iPad settings have Apple TV's pages, groups and order, which the owner asked for. `IOSAppearanceSettingsView` joins
  Rivulet's Home, Tabs, Library and App Icon entries, `IOSServersSettingsView` the servers, iCloud Sync and signing out of Plex, and
  `IOSAboutSettingsView` is a page. Rivulet's pages hold the parts: the hero, the shortcut tab's picker, the library switches.
  - Names match too: Intros, Recaps, Commercials, Community Markers, Sources and Licenses. Three differ on purpose: Select and Tap, Sidebar
    and Tabs (iPhone), Remote and Skip Buttons.
  - iPhone: Tabs also has Shortcut Tab, which was Second Tab: what the tab after Home opens. Search cannot be moved, because the system
    puts a search tab at the trailing end whatever its place in the list (`SidebarRows.tabs`).
  - iPad: the owner found a Sidebar page pointless beside the sidebar's own Edit, so it is gone, with the tab after Home, which repeated a page
    under Library. Edit cannot move or hide Home, Live TV and Search, so they always show, in their first order (`isMainRowShown`, `mainRows` in
    `IOSRootView`). What was stored for them is ignored on iPad.
  - Only on iPhone and iPad, as before: Shortcut Tab (iPhone), the Playlists and Favorites switches, Crossfade and Downloads.
  - Only on Apple TV, as before: Profile Picker, Match Apple TV User, Top Shelf, Titles Under Posters, Preview Card, Personalized
    Recommendations, the library page's rows, Generated Subtitles, Passthrough Formats, Resume or Restart Prompt, Pause Screen, Content Filtering,
    Combine Sources, Force Refresh Libraries and the remote's tests. Startup Controls and Before Movies came to iPhone and iPad in Nether 31.
- Nether 19, iPhone and iPad: the owner found that taps on the right side of the picture at the top of Home did nothing. From the code: the
  parallax holds the next page's artwork over that side, and `clipped()` hides it but does not stop it from taking taps. The artwork now takes
  none, only the link over it does.
- Nether 19, iPhone and iPad: a page opened from there, by the picture or Details, slides in from the right as in Apple's TV app
  (`IOSPlexDetailRoute(slidesIn:)`). Rivulet's zoom looked jarring to the owner from a picture that fills the screen. Rows keep the zoom.
- Nether 20: a title's page has no shade under the top bar at first (`scrollEdgeEffectHidden` in `IOSPlexDetailView`). The owner's video
  of the iPhone showed it as a dark band with a hard edge until the slide ended. The iPad had none.
- Nether 21: Home's details button, and what an episode opens and has in its menu, on all three devices, with the preview card on Apple TV.
  See [Show, season and episode pages](#show-season-and-episode-pages). What Nether 22 changes is below.
- Nether 22, iPhone and iPad: the owner saw no shade under the top bar, even while scrolling, on Home and on a title's page. From the
  code: it stayed off until the picture was nearly gone, which is most of a screen. Home always did that, with a rule from Rivulet's smaller
  hero, and Nether 20 copied it to the title's page. It is now off only within 20 points of the top (`isAtTop`).
- Nether 22: a title's menu has Details, which opens its page, on every device, and an episode's also has Go to Show and Go to Season. Go to
  Episode is gone, because Details opens the same page, and the owner wants episodes and movies alike. Apple TV's More Info is now Details,
  a text Rivulet already has in every language. In Russian it reads "about the file", which Rivulet's own iPhone menu has too.
- Nether 23, all three devices: an episode's menu leaves out the page it is held on. On a show's page: Details and Go to Season. On a
  season's page: Details and Go to Show. Elsewhere all three. The rule is `EpisodeMenuPlace` in `RivuletCore/Nether`.
- Nether 23, engine 7.87.0 and Rivulet up to 2026-12-25: on 2026-12-27 the owner reported that every test passed. On Apple TV: TrueHD
  Atmos in step from the start, after seeks and after a resume; Profile 7 FEL; DTS:X; subtitles in time; Play/Pause. On iPhone and
  iPad: playback, Picture in Picture closed from the Home Screen, and resuming after a break. The new Engine Options entry
  (`embeddedClosedCaptionPreference`) was not on the list.
  - The Apple TV first seemed to lack the new menu entries: it still had Nether 22. When a device lacks a change, look at the top of
    Settings > About > Changelog before looking for a fault.
- Nether 24 as a whole, on 2026-12-27: the owner reported that every test passed, on all three devices, except for the swipes in the
  next list. Its parts:
  - Nether 24, Apple TV ([issue 44](https://github.com/maaaaaaanel/Nether/issues/44)): the information at the bottom of an episode's page
    was cut off. The page scrolls in fixed steps, and the last one showed exactly one screen. Columns too tall for the lower half of it
    now move up into the empty space under the title (`fitInfoColumns` in `MediaItemDetailPageViewController`). An episode with extras
    already had a step of its own for the columns and is unchanged.
  - Nether 24, iPhone and iPad ([issue 45](https://github.com/maaaaaaanel/Nether/issues/45)): More at the top of a title's page opens a
    window like that of Apple's TV app (`IOSDetailMoreSheet`): genres, description, facts, tags, information, languages. The line above an
    episode's description was the show's tagline, which now shows only in the About card. When the description is an episode's, the
    release date and length in the window are that episode's too.
  - Nether 24, iPhone and iPad: a show's episodes are one row across all seasons, after a video of Apple's TV app from the owner, and as
    Apple TV already had it. The season's name follows the card at the leading edge.
    - `ShowEpisodes` in `RivuletCore/Nether` puts the episodes in order and says where the row starts, `IOSEpisodesRow` draws it. All
      episodes load in one request (`allEpisodes`), as on Apple TV, instead of one per season.
    - The menu goes to the episode to go on with in that season, or its first when all are watched, as it did before. It lists Specials
      last, like the row and Apple TV; they were first. Seasons without episodes are left out.
    - Only a finger changes the name. A picked season too short to reach the leading edge, such as Specials at the end, keeps its name.
    - Play no longer depends on the season shown: without a next episode from the server it starts the season the page opened on.
    - Download Season and the season's own extras follow the name. Extras are asked for once the row has stayed in a season for 0.6 s.
- Nether 25 on iPhone and iPad, on 2026-12-27: the owner reported that every test passed, with the app built in
  [pull request 47](https://github.com/maaaaaaanel/Nether/pull/47). Its parts:
  - Nether 25, iPhone: a swipe through a show's episodes goes as far as its speed takes it, and stops with a card on the
    leading margin, as in Apple's TV app (`isCards` in `IOSShelfRow`). Rivulet moves its wide cards one at a time, which the owner found too slow once all seasons
    were in one row. Trailers, extras, Continue Watching and posters now swipe the same way; cast and Live TV's rows still go one at a time.
    The first version was merged without a build, as the owner asked, and never
    compiled. It stopped with a card in the middle.
  - Nether 25, iPhone and iPad: episode cards after the owner's screenshots of Apple's app and Nether with the same still.
    - Apple's card is 276 by 244.7 points on an iPhone 440 points wide, with gaps of 12, and 277.5 by 246.5 on a sideways iPad
      1408 points wide, with gaps of 20. The two being nearly the same, every other screen gets these sizes too, which is a guess.
      A card rests on the page margin, so what is left of it, less the gap, shows the end of the card before: 8 points on iPhone and
      14 on iPad, as in Apple's app. The owner wants that hint that one can scroll back.
    - On iPad the page margin is 34 points, as Apple's (`IOSShelfGeometry.leading`), on every page with a picture at the top, a title's page
      and a person's. Pages with the system's large title keep 20, because the system puts that title there (`pageMargin`,
      `besideTitle`): See All, a library's list, Live TV, music.
    - The blur (`IOSCardPicture`): the still's last line goes on to the bottom edge, and all of it is blurred more and more, from 0 above
      the text to 40 points, and darkened to 64%. The old one faded within a short band to a darker, enlarged copy of the still.
      Run on the owner's screenshot with the same numbers, it came within a few of 255 levels of Apple's card under the still.
    - The description and the length are one text size larger, the title is lighter, the "…" larger and fainter, the border one pixel.
    - Trailers and extras have the same blur, width, gaps and resting place (`isCards`). Their height is still 0.66 of the width: Apple's was not
      seen. Cast and Live TV's rows keep Rivulet's gap of 8.
  - Nether 25, iPhone and iPad: Continue Watching after the owner's screenshots of both apps.
    - Apple's card is 276 by 189.3 points on iPhone and 277.5 by 190.5 on iPad: the 16:9 picture and 34 points under it. Rivulet's was 282 by
      218, the tvOS card's shape. The row rests, swipes and is spaced as the episodes' (`isCards`). Where the page margin is 20 on iPad (Home without
      a picture at the top) the gap is 12, so the card before still shows.
    - The blur is `IOSCardPicture` again, placed for one line of text (`continueTextHeight`), with a shade of its own that starts 70 points
      above it and ends half dark (`continueShade`). The recipe run on five of Apple's own cards came within 3 to 8 of 255 levels of them.
    - Also Apple's: the text's size, the shorter progress bar, the play symbol on titles not started, the one-pixel border (`IOSCardBorder`).
      The owner prefers "54 min left" to Apple's plain "54m".
    - The "…" (`IOSCardMenuButton`, the episode cards' too) has the long press's menu.
    - The title's placement knows that the picture ends above the card's edge (`artHeight`). Mac keeps Rivulet's card.
  - Nether 25, iPhone and iPad: every row of posters has Apple's width and gaps, 116 and 12 points on iPhone, 172 and 20 on iPad, and swipes
    as the cards do (`IOSShelfRow`). Rivulet's were 128 and 142 wide with gaps of 8, always a whole number of posters. The owner chose it
    knowing that an iPad on its side shows 7 instead of 9. Grids, such as a whole library, are unchanged.
  - Nether 25, iPhone and iPad: the first row sits closer to the picture at the top of Home, by 15 points, measured beside Apple's app.
    The page's row spacing of 30 also counted after the picture (`IOSPlexHeroFeed`).
- Nether 25 on Apple TV, on 2026-12-27: the owner reported that every test passed, with the app built in the same pull request. Its parts:
  - Nether 25, Apple TV: Continue Watching and the show page's episodes after the owner's photos of both apps on the TV, straightened to
    1920 by 1080. Photos measure less exactly than screenshots.
    - Sizes, gaps, margins, progress bar and the episodes' shade were already Apple's.
    - Continue Watching (`ContinueWatchingCardCompositor.render`, only Apple TV draws with it): the blur grows from 0 to 56 points and the
      shade is black, the iPad's numbers. Rivulet's was one blur of 8 points under gray, fitted to pictures from Apple's servers, which
      Apple's app darkens differently. Run on three of Apple's cards in the photo, the new one is 3 to 9 of 255 levels off, the old 15 to 24.
      A changed recipe needs a new `diskVersion` in `ContinueWatchingCardCache`.
    - Titles not started have the play symbol.
    - Episodes: five lines of description instead of four, and the date always under the room for five (`footerFloor`), also when the
      text is shorter. In the photo the dates are on one line; what Apple does when every text in the row is short was not seen.
      Search's episode row uses the same card.
  - Nether 25, Apple TV: the first row sits closer to the picture at the top of Home, measured beside Apple's app.
    - Apple TV, while a row has focus: 30 points. Rivulet kept 80 between the picture's end and the row, Apple 50 (`heroBackdropFloor`).
      The picture, its buttons and its dots stay where they were, so both `showcase…Lift` values are 30 less.
  - Nether 25, Apple TV: the columns of the player's Playback pane are stretched to fill the box (`rebuild` in `PlayerDetailsPaneView`). Four fit,
    and a film with little to show needs three, which left the right side empty. The owner chose this over a narrower box.
    Live TV's Details use the same view.
- Nether 26 on Apple TV, on 2026-12-27: the owner reported that everything works. Back on Home (issue 48):
  `ScrollToTopTransition` slides a picture of the old page and the real page together, both
  see-through, so the hero showed twice. While the hero is still in view, `scrollBackToHero` now moves focus to Play first and then
  scrolls, as Up does. Everywhere else the transition stays, and the picture shows only what lies below the real page's edge.
  Also used by libraries, music, photos, folders, settings, Live TV and the guide, most of them only when chosen again in the sidebar.
- Nether 30 on iPhone and iPad, on 2026-12-29: the owner reported that all tests passed, with the app built in
  [pull request 60](https://github.com/maaaaaaanel/Nether/pull/60).
  - [Issue 57](https://github.com/maaaaaaanel/Nether/issues/57): on a page opened with Details, Go to Show or Go to Season in the touch and
    hold menu, an actor or a related title opened under the page, which then showed again. Those pages came from a state beside the
    stack's own list of pages, and the two did not mix. Now every page of a title goes into the list, a library's folders too: see
    [How pages open on iPhone and iPad](#how-pages-open-on-iphone-and-ipad).
  - iPad ([issue 56](https://github.com/maaaaaaanel/Nether/issues/56)): the tags in the window behind More start where the text does. They
    had the page's margin of 34 points, not the window's 20.
- Nether 33 on every device, on 2026-12-29: the owner reported that everything passed, with the apps built in
  [pull request 64](https://github.com/maaaaaaanel/Nether/pull/64).
  - The same texts and player features everywhere ([issue 58](https://github.com/maaaaaaanel/Nether/issues/58)). See
    [The same on every device](#the-same-on-every-device). Asked for while testing: delays in milliseconds on every device, and steppers with only
    plus and minus on iPhone and iPad.
  - iPhone and iPad: pulling down to refresh Home or Library no longer reports a server error with the server reachable
    ([issue 63](https://github.com/maaaaaaanel/Nether/issues/63)). Going by the code: SwiftUI cancels a refresh when the page is drawn again, and
    the cancelled requests were counted as failures of the server. A cancelled request now stays a cancellation (`plexCall` in
    `PlexErrorMapping.swift`, `HomeFeed`), and the refresh runs in a task of its own that the page cannot cancel (`BrowseStore.refreshFromPull`).
    A server that does answer with an error is named with what it said.
  - Apple TV: the Live label covered the audio and subtitles buttons in the Live TV player. It was as tall as the gap between the buttons and
    the bar, by Rivulet's design. It now sits above the buttons, level with the channel's name.
  - Not on the lists the owner went through one by one: S2, E5 in every place, Skip Ad on a marked ad, the Up Next countdown's new words, empty
    pages, and the changed descriptions in settings.
- Nether 32 on every device, on 2026-12-29: the owner reported that everything passed, with the apps built in
  [pull request 62](https://github.com/maaaaaaanel/Nether/pull/62). The card at the end of a movie has a second choice on Plex. The owner found on Nether 31 that only movies
  with a next one in their series offered anything. The Rivulet update did not change that code. Plex's related list is short, and for many
  movies empty or all watched, and it had 5 s at the start of the movie, when the server is busiest. Which of the two it was is not known:
  the server's answers were not looked at. So now it gets 15 s, and when nothing is left the library is asked for its best rated
  unwatched movies of the same genres, those with the most in common first (`sharingGenres`). Jellyfin and Emby search the whole
  library for similar titles themselves, so they have no such second choice.
  Found while testing, on iPhone and iPad: refreshing Home shows a server error although the server is reachable
  ([issue 63](https://github.com/maaaaaaanel/Nether/issues/63)), fixed in Nether 33.
- Nether 31 on every device, on 2026-12-29: the owner reported that everything passed but the similar movie at the end of a movie, fixed in
  Nether 32. The apps were built in [pull request 62](https://github.com/maaaaaaanel/Nether/pull/62). Rivulet up to 1.4.2 (149), its `main` on 2026-12-28 (`62b2f905`). The engine was already the same, 7.87.0.
  - New on iPhone and iPad: Startup Controls, and Before Movies with Plex's trailers and pre-rolls. Both are in Playback, in Apple TV's order and
    groups. During such a clip the player has no chapters, marker colors, black bars button or track menus: those belong to the movie.
  - New on iPhone and iPad: Home opens on the rows of the last launch while the server answers (`HomeFeedCache`). The file holds no
    token and no address. Clear All Cache removes it (ours), and so does signing out of Plex.
  - New on Apple TV: with Startup Controls hidden, resuming hides the controls too. A Dolby Vision video that the server converts and
    the TV refuses is tried again as HDR10. Direct play, and so FEL, does not go through that code.
  - Jellyfin and Emby: movies split into parts play as one. Its reports go through `ReportedTracks` as before, on the first file's
    clock. Not tried against a real server.
  - Left out: [upcoming episodes](#decided-do-not-reopen-without-the-owner). On Apple TV Rivulet's code for them stays in the files, so
    updates merge, but `UpcomingEpisode.load` always answers with none and asks nothing, and the setting's row is gone. On iPhone and iPad
    the episode row is Nether's own, so that part was not taken. To have them there, the row needs work.
  - Home can no longer be hidden, on any device (owner, 2026-12-29). The owner hid it on the iPhone and the app did not open again. Going
    by the code, the app chose the hidden tab at every launch, which crashes UIKit; Rivulet's `shownTab` now prevents that, and Nether adds
    Search to it. A Home hidden before comes back by itself (`SidebarRows.fixed`). The owner's iPhone opens again.
  - Rivulet's `requiresControls` replaced our `onlyWithControls`, which did the same.
  - Xcode stays at 27.2 (`.xcode-version`); Rivulet moved to 27.3.
- Nether 29 on Apple TV, on 2026-12-28: the owner reported that it works
  ([issue 54](https://github.com/maaaaaaanel/Nether/issues/54)). The first title in the search results has 13.5 points more room above it (`titleRise`, added to the title's box in `makeHubSectionLayout`). Raised titles
  no longer fitted their box there, and Search hides what is above it. Only when that row is first and its title is raised: People
  never was. Not done with the page's content inset, because the search keyboard collapses and comes back by it.
- Nether 28 on every device, on 2026-12-28: the owner reported that everything passed, with the apps built in
  [pull request 53](https://github.com/maaaaaaanel/Nether/pull/53). That covers what was still untested from Nether 27 and before, the sound
  settings and the black bars button included. One thing was found: the first title in Apple TV's search results was cut off at the top
  ([issue 54](https://github.com/maaaaaaanel/Nether/issues/54)), fixed in Nether 29. Its parts:
  - Nether 28, Apple TV: Info in the player shows three lines of the description, where Apple's player and Rivulet have two. The owner
    wants the empty line used. Select still opens all of it.
  - Nether 28, Apple TV: rows and their titles, after the owner's photos of both apps on the TV.
    - A movie's or show's page: 126 points between one row's pictures and the next one's, as in Apple's app. It was about 180, and 200
      above Related (`gapBelow` in `BelowFoldCollectionView`). The gap under a show's episodes is as before: it was set in Nether 25.
    - Titles of rows never move, everywhere: Home, libraries, Search, people, and the pages of movies, shows, seasons and episodes. Rivulet
      moved a title 13 to 20 points up while a picture under it had focus, and says Apple's app does so. The owner sees none there and does
      not want it. Titles now always rest 13.5 higher (`titleRise`), so the grown picture stays clear of them. No picture moved for it.
  - Nether 28, all three devices: on a movie's or show's page, Related comes before Extras, as the owner asked.
    - Titles of the same collection are in Related too (`splitRelated`); Rivulet left them out. A series' own films lead the row, but only
      those the server lists as related: Nether adds none. The owner saw few titles there for Dune and Spider-Man: Brand New Day. On the
      servers Rivulet's author measured, Plex's list is films in the library by the same director and lead actors, so a film whose people have few
      others there gets few. Going by the code: Plex's answer for these two was not looked at.
    - The collection's row prefers a real series, by the rule of the card at the end (`MovieSuggestion.series`), when Plex names a list
      first. Without a real series, Plex's choice stays. Movies on Plex only: Emby shows a title's first collection, Jellyfin none.
  - Nether 28, all three devices: a card at the end of a movie offers another one (`MovieSuggestion` in `RivuletCore/Nether`). Agreed with
    the owner on 2026-12-28:
    - First the earliest unwatched movie of the same series released after this one, else the first unwatched title the server calls
      similar, else, since Nether 32 and on Plex, one with the same genres, else nothing. Always from the same server. Other editions of the movie are left out.
    - Only a collection that is a series counts, not a list such as award nominees or trending. No server says which is which, and names
      can be in any language, so the titles decide (`isSeries`): at least half share a word with this movie's title or hold the
      collection's name. In doubt a similar movie is offered, as the owner prefers, so a series such as James Bond or Marvel is missed.
      Every collection of the movie is read on Plex.
    - It never counts down or starts by itself, so scenes after the credits are safe. An unfinished suggestion resumes.
    - It is the episode's card with its own heading, and opens by the Credits setting. Countdown only sets how long before the end it opens
      when there is no credits marker. Suggest a Movie at the End, under Intros & Credits, turns it off.
    - Closed during the credits, it does not come back at the end. On Apple TV, closing it after the end closes the player.
    - The Lock Screen's Next button does not go to it.
    - Known: Jellyfin has no collections here, as Rivulet does not read them, and Emby gives only a movie's first one.
  - Nether 27, all three devices ([issue 50](https://github.com/maaaaaaanel/Nether/issues/50)): a subtitle whose title says SDH, hearing
    impaired or hard of hearing counts as SDH, also without the file's mark. "Non-SDH" does not. The rule is `SubtitleSDH`, used for the
    server's streams and for the player's own tracks. Both have to use it: `ServerTracks.streamID` compares the two lists.
    - Besides a title's page, it changes what is picked automatically: turning subtitles back on tells the plain track from the SDH one,
      and with `Follow Media Server's Tracks` off, SDH Subtitles finds these tracks. The server's own selection for a title stays as it is.
    - "CC" in a title does not count, nor do words in other languages. The search for new subtitles still goes by the server's mark.
    - The rule and the matching ran on Linux with the issue's tracks. That Plex sends no mark for that file was not looked at.
  - Nether 27, Apple TV ([issue 51](https://github.com/maaaaaaanel/Nether/issues/51)): the player's audio menu shows the Enhance Dialogue
    level that was picked (`pickedOptions` in `CardTrackListView`). It read the system's setting before tvOS had saved it, going by the code.
  - iPhone and iPad: the black bars button. It worked on the iPad with test videos of every shape, but failed on a 1.43:1 film on a
    slow remote mount: the search read 12 frames and gave up after 25 s. It now settles for six or more after 20 s and gives up after
    75 s (`BarStills`). Plex's preview thumbnails make it quick. A film with full-frame scenes is not zoomed, so they are never cut.

**Confirmed by the owner on 2026-12-31: Nether 34**, [pull request 66](https://github.com/maaaaaaanel/Nether/pull/66). Every test on the list
passed on Apple TV, iPhone and iPad. Not on the list, so not tried: Seerr, Ignore Dialnorm, Resume Snap Back and the welcome screen.

- Nether 34, every device: collections chosen for the top of Home disappeared after a restart, while settings showed them as selected
  beside the same ones deselected (reported by the owner on the iPhone).
  - Cause, from reading the code: `MediaProviderRegistry` named the Plex server by its machine ID only in the session in which it was
    picked. From the next launch on it made up a stand-in from the server's address, and another one when the address changed. Settings
    saved under one ID did not match the other. Rivulet has this too.
  - Fix: always the machine ID that is saved at sign-in. `PlexServerIDs.adopt` moves what was saved under a stand-in, at every launch
    and sign-in change, and keeps one of each. It covers Home's and the hero's lists, row order, hidden and moved libraries, the
    iPhone's Shortcut Tab, photo views and recent searches. Its own three tests passed on Linux. The owner's devices kept the collections.
  - Known: a stand-in does not say which server it was. All go to the selected one, so a choice made on another Plex server before
    this version may show nothing and has to be made again.
  - A new setting that holds a server's ID needs nothing: stand-ins are no longer saved while the machine ID is known.
- Nether 34, every device: engine 8.0.0, from 7.87.0. It is a major version only because FFmpeg now comes from the package
  `FFmpegBuild-SPM` (the same frameworks, a smaller download). No code of ours had to change for it. FFmpegBuild 4.5.0 and LibDovi 2.4.0
  came with it. The fixes that matter most here are in the changelog. It has four new options:

  | Option | In Nether | Why |
  |---|---|---|
  | `convertsHDR10PlusToDolbyVision` | Playback > HDR10+ as Dolby Vision, off, Apple TV | Asked for by the owner, outside Engine Options |
  | `resumeSnapBackSeconds` | Engine Options > Playback > Resume Snap Back | A resume can show its picture sooner, but starts a few seconds earlier |
  | `audioBitstreamIgnoresDialnorm` | Engine Options > Audio Bitstream Passthrough > Ignore Dialnorm, Apple TV | Only for passthrough. The engine's authors have not tried it on a receiver |
  | `liveStartAudioLeadSeconds` | Left out | Only for channels without a rewind window, and the app gives every channel one |

- Nether 34, Apple TV: HDR10+ as Dolby Vision (`HDR10PlusSetting`), under Dolby Vision in Playback settings and shown only on a TV
  with Dolby Vision, as that one is.
  - Not on iPhone and iPad, by the owner's decision (2026-12-31). Apple lists HDR10+ for recent iPhones' own screens, so converting there
    gains nothing and loses HDR10+'s tone curves. It could only help on an external TV without HDR10+, which nobody has tried.
  - What it does: a screen without HDR10+ shows such a film as plain HDR10, with one brightness setting for the whole film. The engine turns
    HDR10+'s brightness for each scene into Dolby Vision metadata (Profile 8.1). The picture data and HDR10+'s own tone curves are untouched;
    the curves are not carried over.
  - It needs a film (not Live TV) in HEVC with HDR10+ and no Dolby Vision of its own. Everything else plays as before.
  - Off by default, as in the engine. It is meant for screens without HDR10+, and the app cannot ask a TV whether it has that. The
    engine's authors tried it on one TV, which has HDR10+ too.
  - Not together with Passthrough or Video Processing: both leave the AVPlayer path, and the engine then notices only after it has switched the
    TV to Dolby Vision. So `EngineOptions.apply` does not ask for it with either, and the setting's description or Engine Options says so.
  - Details in the player keeps "HDR: HDR10+" and adds "Playing As: Dolby Vision (from HDR10+)" when the engine really converts.
  - It has its own key and is not on the Engine Options screen, so there is one place to change it.
  - **Confirmed (owner, 2026-12-31)** on a TV with Dolby Vision and without HDR10+: a clip with HDR10+ Profile B and Dolby Digital Plus switched
    the TV to Dolby Vision. iPhone and iPad play it as HDR10+. A whole film has not been tried: the owner has none with HDR10+ and no Dolby
    Vision.
  - **Two clips stayed HDR with engine 8.0.0.** Engine 8.1.0 fixed both, confirmed in Nether 35. The app passes the option on correctly, and height sound is not in the way:
    - Sound that starts well before the picture. Engine 8.0.0 looked at only the first 512 packets of any kind (`headPacketFuse`), and TrueHD has
      1200 a second. In the clip (Profile B, TrueHD Atmos) sound starts 838 ms early. A file made the same way had 906 packets before
      its first picture. Very likely the cause, as iPhone and iPad, which look at every picture, do show HDR10+. It comes from how the clip
      was cut, so whole films should rarely have it.
    - HDR10+ whose unused last bits are not all zero. Engine 8.0.0 refused it (`validT35`), so iPhone and iPad said HDR10 too. The clip's
      (Profile A, DTS:X) bytes were decoded: every value is valid, 339 bits in 43 bytes, and the 5 left over are `10000`. Such a file
      was called HDR10 everywhere in the app. Profile A itself is not the problem.
    - The owner reported both on 2026-12-31:
      [AetherEngine issue 1537](https://github.com/superuser404notfound/AetherEngine/issues/1537). Since 8.1.0 the engine reads up to 8192
      packets or 32 MB to reach the first picture, and no longer checks the left over bits.
- Nether 34, every device: Rivulet up to 1.5.0 (150), its `main` on 2026-12-31 (`ce792ea3`). Rivulet still has engine 7.87.0.
  - Seerr, which requests titles that are not in the library, came along and does nothing until it is set up under Servers. The owner keeps it for now
    (2026-12-31); it has not been tried. A title that is not in the library gets its page from Plex's own catalog.
  - Search: tabs, Live TV, and Best Guesses, which finds a title by its description. That uses a model of about 17 MB inside the app
    and runs on the device.
  - Apple TV: a card under Top Results follows the Select settings (`followSelectAction`), and a season opens its show. In Rivulet it
    always opens the title's page.
  - iPhone and iPad: Rivulet's new `IOSDetailInfoSheet.swift` is deleted, as `IOSDetailMoreSheet` does the same. Keep it deleted when merging.
  - iPhone and iPad: the welcome screen, and `rivulet://` links to titles by TMDB or IMDb ID, are Rivulet's.
  - Rivulet's director line on Apple TV replaced ours.
  - Xcode stays at 27.2 (`.xcode-version`).
- Nether 35, every device: engine 8.1.0, from 8.0.0. No new options and no code of ours had to change; its packages are the same.
  - **Confirmed (owner, 2027-01-01)** on Apple TV, iPhone and iPad. With HDR10+ as Dolby Vision on, the two clips that stayed HDR (see Nether 34)
    now switch the TV to Dolby Vision. iPhone and iPad call both HDR10+. Dolby Vision FEL, TrueHD Atmos and Plex's tracks play as before.
  - The owner reported the test list as a whole. An 8K film and AirPlay to a TV were optional in it, so do not count them as tried.
    The passthrough fixes of 8.1.0 were not in it.

**Built, not yet confirmed on a device**
- `Follow Media Server's Tracks` covers Jellyfin, Emby and, on Apple TV, the account's other Plex servers too. It was Plex only; the
  stored key is still `followPlexSubtitles`, so the choice made then stays. Jellyfin and Emby have no selection per title: they give a
  default from the user's settings there, and remember the stream numbers in the playback reports. `ReportedTracks` puts those
  in every report, because a report without them makes Jellyfin forget. Written from the servers' known behavior, never tried
  against a real Jellyfin or Emby server.

**Open**
- iPhone: the black bars button cuts more than a third of the picture in two of the test videos. A limit was offered. The owner's
  full test on 2026-12-28 passed without one. Change nothing there without asking.
- Unit tests are not run by any build. The owner wants that later: see [The tests](#the-tests).
- TestFlight: the workflow is written, not used yet.
- iCloud sync: never tried on a device, and has known gaps. It waits for a paid developer account: see [iCloud sync](#icloud-sync).

## The same on every device

Since Nether 33, from [issue 58](https://github.com/maaaaaaanel/Nether/issues/58). Follow these for every new text, and watch for them when merging Rivulet, whose
two apps differ in all of them.

- The player: Details (technical), Info (about the title), Speed, Quality, Audio Delay, Subtitle Delay, Subtitle Height, Go Live, Now
  Playing, Up Next and "Up Next in 5", Dismiss, Couldn't Play, Stop Recording, Watch. Live TV uses the same words as movies and shows.
- One meaning per icon: ⓘ is Info. Details on iPhone and iPad has a gauge.
- Episodes are "S2, E5", everywhere. Live TV guides send their own forms; `GuideEpisode` turns those it knows into this one and leaves
  the rest as sent. Upcoming episodes, which are off, still have Rivulet's form.
- Starting over is "Start from Beginning", in the player and in menus.
- An empty page has a short title, "No Favorites", and one sentence on what to do. Never a long sentence as the title.
- Descriptions of a setting say the same everywhere. Apple TV gives each setting its own, iPhone and iPad put a group's in one footer.
- The words "program" and "Ad". Rivulet's code keeps `programme` in its own names.
- Stay different on purpose: Select and Tap, Sidebar and Tabs, Remote and Skip Buttons, and Enhance Dialogue, which only tvOS has.

**Player features that were missing, and where they are**

| Feature | Where | How |
|---|---|---|
| Subtitle Delay, iPhone and iPad | `SubtitleDelay` (shared), `stepSubtitleDelay` in `AetherPlayer` | Steps of 100 ms up to 15 s, kept for each title and channel, as on Apple TV. Channels that AVPlayer plays itself give each subtitle as it starts, so there it can only come later, on every device. The engine now keeps image subtitles 15 s behind and ahead, which it needs more memory for |
| Details in Live TV, iPhone and iPad, and its Video and Audio on Apple TV | `LiveDetails.swift` (shared), `liveStream` in both `AetherPlayer` files | What the engine read from the stream. A channel that AVPlayer plays itself may give little or nothing. The stream's address is never shown: it can hold a sign-in |
| Info for movies and shows, iPhone and iPad | `IOSPlayerInfoPane`, `infoContent` in `IOSPlexPlayerView.swift` | Apple TV's Info card. Not during trailers and pre-rolls |

**Aligned later the same day, as the owner asked**

- Playback errors: "Couldn't Play" with the reason below, "Format Not Supported" when the device can't play the format, and the server's two,
  "Playback Stopped" and "Server Can't Play This". Apple TV no longer says "Invalid Stream".
- "Your saved PIN no longer works. Enter it again."
- Signing out of Jellyfin or Emby asks "Sign Out of Jellyfin?" first. Apple TV signed out at once.
- "12 channels" for a Live TV source.
- "Start from Beginning" in a title's menu too.
- Delays are in milliseconds, "+300 ms", for audio and subtitles. Subtitles go in steps of 100, audio in steps of 10. On iPhone and iPad the
  steppers have only a plus and a minus, without words beside them. Both asked for by the owner after testing.
- When a title ends and nothing follows, the player closes, on every device. iPhone and iPad stayed on the last picture. In Watch Together, a guest
  waits for the host. "End of Series", which issue 58 asked for, is not shown anywhere: the text is in Rivulet's `PostVideoOverlayView`, but
  Apple TV closes the player instead. The owner chose closing over the card on 2026-12-29.

**Stays on Apple TV only, by the owner's decision (2026-12-29):** in Live TV, watching several channels at once, choosing another stream of a
channel (Dispatcharr), Scores, and paging teletext. Going by the code, Scores never appears in Nether: its games come from the server of
Rivulet's author (`ScoresClient`), which Nether does not ask.

## Show, season and episode pages

Changed in Nether 21, [pull request 41](https://github.com/maaaaaaanel/Nether/pull/41), merged through [pull request 40](https://github.com/maaaaaaanel/Nether/pull/40), on 2026-12-26, because the owner could not tell the pages apart.

| Page | Apple TV | iPhone and iPad (`IOSPlexDetailView`) |
|---|---|---|
| Show | `PreviewCarouselViewController`, all episodes in one row | The show, all episodes in one row, with a season menu |
| Season | `SeasonDetailViewController`, the poster and a list of its episodes | The season alone, only with `opensSeason: true` |
| Episode | `MediaItemDetailPageViewController`, no other episodes | The episode, no other episodes |

**What changed, and what it was in Rivulet**

| | Rivulet, until Nether 20 | Nether 21 | Commit |
|---|---|---|---|
| Details at the top of Home, for an episode or a season, Apple TV | The show page's layout with the episode or season in it. For an episode it looked like the show, but Play and Mark as Watched were about the episode alone | The show (`presentHeroDetail`) | `efb1133` |
| The same for an episode, iPhone and iPad | The episode's page | The show (`detailTarget` in `IOSPlexHomeHero`) | `efb1133` |
| Go to Episode, Apple TV | The season's page | The episode's page | `2447c45` |
| Go to Season, Apple TV | Did not exist | The season's page, on the episode (`goToSeason`) | `2447c45` |
| Go to Season, iPhone and iPad | The show's page: every season was taken to its show | A page of the season alone (`openSeason`) | `2447c45` |
| Go to Episode, iPhone and iPad | Did not exist | The episode's page | `2447c45` |
| Selecting an episode, Apple TV: Continue Watching, other rows, libraries, Search, a playlist | The preview card, then the show page's layout with the episode in it | The episode's page (`presentEpisodePage`), or the show's preview card with Show Page | In pull request 40 |

The owner first wanted to leave that last one, then asked for it on 2026-12-26: there must be only one page for an episode, as on iPhone
and iPad. The owner likes the preview card, so Show Page opens the show's.

Nether 22 took Go to Episode out again, on every device: Details in the same menu opens the episode's page, as it does a movie's. The
menus are Details, Go to Show, Go to Season, in every row, not only Continue Watching's.

Nether 23 made the menu depend on the page: a show's page has no Go to Show, a season's page no Go to Season (`EpisodeMenuPlace`). Until
then Apple TV had neither on both pages, as in Rivulet, and iPhone and iPad had both.

### How pages open on iPhone and iPad

Since Nether 30 each tab has one list of open pages, its stack's path, and `IOSPageStack` is the one place that makes such a stack. Live TV
has its own, as no title's page opens there. A page gets into the list in two ways only:

- A link with a value: `NavigationLink(value:)`, with the value's page registered in `IOSPlexDestinations`.
- `openPage`, which the menus use through `open` and `openSeason` in `IOSPlexActionHost`.

Never open a page from which a title can be opened with `navigationDestination(item:)` or `NavigationLink { … }`: those are not in the list,
and what is opened next can land underneath (issue 57). Rivulet did both, the menus the first and a library's folders the second, so watch
for it when merging. Photo albums, the photo map and settings still do, as no title opens from them.

**To go back**

- Go to entries: `git revert 2447c45` conflicts with Nether 22's menus, so change by hand: `goToActions` and its callers in
  `PlexHomeViewController`, `showItems` and Details in `IOSPlexActions.swift`, and the menu tests in `JellyfinBrowseSurfaceTests`.
- Home's details button only: `git revert efb1133`. `NetherChangelog.swift` and `IOSPlexHomeHero.swift` conflict. In the second, keep
  `slidesIn: true` and give Details `target` instead of `detailTarget`.

Then correct this section, the row under Decided, and the release notes.

**Left as it was**

- Selecting a season's tile opens its show, on every device. Only Go to Season and, on Apple TV, a season's name on the show's page open
  a season's page.

## What could go to Rivulet

Looked at on 2026-12-25; nothing has been sent. **Only when the owner asks**, and under the owner's name. Rivulet's README asks for one
change per pull request, a test on a real Apple TV, and a question first before anything that changes how a screen looks. Each change
starts from Rivulet's `main`, without Nether's names, settings or engine parts. Search Rivulet's issues again first.

| Change | Fits because | Before sending |
|---|---|---|
| Choices for Home and the sidebar survive a restart (a Plex server keeps one ID) | A bug on every device. Its own comments describe the changing ID | Test on the owner's devices first |
| Home's first picture loads by itself | A bug, still in Rivulet for a hero that shows lists. Confirmed on the owner's Apple TV | |
| Skip and credits pickers show the new choice (iPhone, iPad, Mac) | A bug, small, confirmed on the owner's devices | Fix the Mac app too |
| Home's descriptions are not cut at "Dr." (Apple TV) | A small, clear bug, confirmed on the owner's device | |
| Play is not cut off beside five buttons (iPhone) | A bug, though it changes a layout. Confirmed on the owner's device | Nether 13 has no such row any more: the code is in commit `dbb8fbe1` |
| A season's slide shows the show's current background (iPhone, iPad) | A small bug: a changed background stays the old one. Confirmed on the owner's devices | |
| Versions lists a movie's other editions | A gap in a feature Rivulet has | Ask first: it adds rows |
| Follow the server's audio and subtitles, as an option | Asked for in [issue 943](https://github.com/l984-451/Rivulet/issues/943) | Large. Off by default there. Jellyfin and Emby untested |
| Text subtitles in Picture in Picture (iPhone, iPad) | Missing in Rivulet | Large. Ask first |
| European Portuguese | Rivulet took other languages this way | See [Languages](#languages) |

The iPad's Library menu has an open report, [issue 983](https://github.com/l984-451/Rivulet/issues/983): a pick does not change the
library. Nether rewrote that code and picks work for the owner, but whether that report has the same cause is not known.

**Not for Rivulet:** the engine parts, Engine Options and passthrough, the name and artwork, what Nether switched off, and matters of
taste such as the player's buttons, the sidebar and the downloads screen. The Play/Pause fix matters only with height sound, which
Rivulet's own builds leave out.

## The tests

`RivuletTests/` has about 4,300 tests in 459 files, nearly all Rivulet's. No build runs them yet; the owner wants to leave that
for later. The plan then: run them only when a new Rivulet or engine version comes in, and by hand before a build for a device.
Everything here comes from reading the tests (December 2026), not from running them.

**Skip these, do not delete them** (deleted files come back as conflicts in later merges). They cover what Nether switched off,
13 files with 75 tests:

- Discover: `DiscoverForYou`, `DiscoverRows`, `DiscoverRecommendationService`, `TMDBDiscoverService`.
  Keep `DiscoverOwnership` and `WatchProfileBuilder`: the watchlist and Home's recommendations use that code.
- Watch Together: `WatchTogether`.
- Trivia: `TriviaFact`, `InsightsTriviaPanel`, `InsightsTriviaRowLayout`.
- The original author's servers: `AppAttestClient`, `IngestPass`, `SettingsUsageTelemetry`, `DiagnosticsReport`, `RatingsTMDBFallback`.

**Less important here.** About 1,250 tests in 112 files cover Jellyfin, Emby, Live TV, music and photos. The features are still in
the app and some of the code is shared, so keep them unless they get in the way.

**Out of date, fix these first.** They expect something Nether changed on purpose:

| Test | Expects | Nether |
|---|---|---|
| `HeroSourcesTests`: default, mix, per profile and reset | Trending in the hero | Recently Added, never Trending |
| `TMDBTransportTests`: `testProxyRequestsAreUnchanged`, `testWithoutKeyAsksTheProxy` | The author's server | An address that never answers |
| `JellyfinClientTests`, `EmbyClientTests` and `Mocks/FakeEmbyServer.swift`: the sign-in header | `Client="Rivulet"` | `Client="Nether"` |

**May fail, look at them in the first run:** `SettingsDescriptorLengthTests` (our setting descriptions may be too long for the
panel), and `PlexPlaybackLifecycleTests` and `PlexPlaybackReportingTests` (playback now first asks Plex which subtitle is selected).

Run them on a checkout where `apply.py` has not been run: some compare texts and identifiers that it changes.
