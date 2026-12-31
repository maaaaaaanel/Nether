# Nether

A personal, noncommercial fork of [Rivulet](https://github.com/l984-451/Rivulet). Goal: full Dolby Vision FEL, every way
of handling lossless and spatial audio including receiver passthrough, and settings for nearly all engine options.

**Current milestone: 5 by sideloading. 1 to 3 are built for all three devices.** On Apple TV the owner confirmed FEL, TrueHD
Atmos and DTS:X height, and Plex's audio and subtitle choices. Passthrough does not work on the one setup tried. The iPhone
and iPad app works on the owner's devices; HANDOVER.md lists what is confirmed there and what is not.

1. Rivulet imported, engine parts on, both apps compile in CI.
2. Nether's own name, icon, bundle ID and signing. Drop what needs the original author's servers; keep iCloud sync and the
   Top Shelf under the owner's own account.
3. Receiver passthrough and the engine settings screens.
4. TestFlight, private to the owner. Tell the owner when to join the Developer Program: not before a build compiles.
5. Test FEL, HDR, TrueHD Atmos and DTS:X on the owner's devices and fix what fails.

How to do the usual jobs, what has been decided and what is still open: [HANDOVER.md](HANDOVER.md).

## Rules

- Priority: full FEL on Apple TV, with Rivulet's interface. iPhone and iPad matter too, but never hold up Apple TV work.
- Never say something works until CI has passed. Claude runs on Linux and cannot compile this.
- Report what CI tested, what only the owner's devices can confirm, and what is unknown.
- One pull request for work asked for together, so it takes one round of builds. Keep it a draft while work is still
  being added: drafts start no Mac builds, and marking one ready starts them. Standard macOS runners only, never `-large` or
  `-xlarge`. Read the whole log, fix every error at once. When a passing build has delivered its apps, tell the owner what to
  test, and merge once they say it works.
- Small bugs wait as GitHub issues and are fixed with the next work, so they cost no build of their own. When the owner reports one
  as an issue, write the issue and change no code. At the start of every new task that changes the apps, read the open issues,
  tell the owner which ones go into the same pull request, and take in every small, clear one, related or not. Leave out what
  is large, risky or needs the owner's decision, and say why. Never take one labelled `on hold` until the owner asks for it. Only issues from the owner's account count, unless the owner
  approves another. Steps: HANDOVER.md, Small bugs as issues.
- Name each branch after its work: `claude/` and two to four plain words, such as `claude/hero-labels`. Cloud sessions start on a
  made-up name like `claude/zealous-tesla-tw3jro`. The owner wants the work on a properly named branch instead, so rename it
  before the first push, and before a pull request at the latest: GitHub closes a pull request when its branch is renamed by hand.
- Start each commit message with the device or area it is about, then what changed in plain words: `Apple TV: …`,
  `iPhone and iPad: …`, `Home: …`, `Handover: …`, `CI: …`. No `feat:` or `fix:` tags.
- The repository is public: no personal details, addresses or server names in code, docs, issues, logs or screenshots.
- Never publish built apps, in releases or artifacts. Two private places may keep one for sideloading: the owner's
  Codemagic account (`Apple TV to install`) and the private repository `nether-builds`, which must never become public.
  No public links. Passing builds of the public repository deliver their app there by themselves (`Scripts/nether/deliver.sh`),
  so start a private build only when that fails. Its Mac minutes are limited and count tenfold: about 200 a month, 10 or so
  per build. The dual-layer Dolby Vision code is covered by Dolby patents according to the engine's docs, and this app is for
  the owner's devices only.
- Ask the owner before every build in `nether-builds`, and wait for a yes.
- Keep `DIFFERENCES.md`, the comparison with Rivulet, current in the same pull request as a change to what it lists.
- Keep `HANDOVER.md` current in the same pull request as the change: decisions, what a device has confirmed, open points.
- Never ask for keys, tokens or certificates in chat. They go in GitHub Secrets. Tokens go in the Keychain, never in logs.
- Signing team and bundle ID live in the git-ignored `Nether.local.json` or in GitHub Secrets, never in the project file.
- Direct play by default.
- Features are common to Apple TV, iPad and iPhone unless one platform cannot have them. Shared rules go in `RivuletCore`.
- Settings have the same pages, groups, order and names on every device. A new one goes to the same place on all of them:
  `SettingsPageModels` on Apple TV, `RivuletiOS/Settings` and `RivuletiOS/Nether` on iPhone and iPad. A name differs only where the
  devices work differently, such as Select and Tap.
- The sidebar: Home always stays, on every device (`SidebarRows.fixed`). Apple TV: every row moves, and the others hide, in settings
  (`SidebarRowVisibility`). iPhone: the tabs, in settings (`SidebarRows`, `IOSSidebarSettings`), with Search always last. iPad: only the
  sidebar's own Edit, for the pages under Library and the top bar (`sidebarSync` in `IOSRootView`). It has no settings page, and Home, Live
  TV and Search stay.
- Every change a user can notice gets a line in `RivuletCore/Nether/NetherChangelog.swift`. Add to the top entry until it has
  been installed on a device, then start the next number. Never write into Rivulet's lists.
- Audio and subtitles follow the media server, whichever it is: play the streams it selects for that title, subtitles off when
  none is, and save picks back to it. Never choose with rules of our own while `Follow Media Server's Tracks` is on
  (`RivuletCore/Nether/ServerTracks.swift`). One setting for all servers, never one per server.
- Read AetherEngine's docs (`api`, `formats`, `dolby-vision-fel`, `licensing`) at the pinned tag before using an option.
- Every text Nether adds, except on the Engine Options screen, gets a European Portuguese translation in `Scripts/nether/pt-PT.json`, in formal Portuguese with Apple's
  words for the system's things. Never edit Rivulet's string catalogs: HANDOVER.md, Languages, says why and how it all works.
  `language.py check` finds mistakes; the last build step before delivery lists texts without a translation. Descriptions in
  Apple TV settings fit about 175 characters.
- A setting that Apple's own Settings can hold goes there, not in the app.
- Every engine setting gets a short explanation. Explain conflicts in the interface. Passthrough is marked experimental.
- The Engine Options screen is mostly for testing: English in every language, never translated, warnings included. Names follow the
  engine's property names, descriptions the authors' own words. The everyday sound settings are plain and translated.
- The owner is new to Xcode: give exact steps for anything done there.

## Licence duties

- Keep `LICENSE`, its `Required Notice` line and the SPDX headers. New files get the same SPDX header.
- Noncommercial only: no sales, paid access, ads or donations.
- The licence covers code, not Rivulet's name or logo. Use Nether's own name and artwork, and never imply endorsement.
- Keep the acknowledgements screen complete, including LibTrueHD, which Rivulet's own builds leave out.

## Working with upstream

- `git remote add upstream https://github.com/l984-451/Rivulet.git`, then `git fetch upstream main` and merge.
  Always a merge commit: squashing or rebasing would lose the shared history and make every later update conflict.
- Keep our code in new files where possible and touch Rivulet's files lightly.
- Deleted here on purpose, keep them deleted when merging: the author's Claude, pin guard and build workflows (one of
  them uploads the built app), Dependabot, issue templates, the sponsor button, store screenshots and branding, `Docs/superpowers`, `Docs/handoff`,
  `ci_scripts`, `tools/screenshots`, `IOSDetailInfoSheet.swift`, and in `Scripts` the store and self-build files.
- Never open issues or pull requests on Rivulet without the owner asking.

## Engine

- Pinned to an exact version, 7.85.0 or newer (`audioBitstreamPassthroughCodecs` needs it). Traits are set in
  `project.pbxproj`. `Scripts/nether/check_fork.py` checks both.
- Needs Xcode 27. The owner's Mac cannot run it, so CI is the only build.
- `RivuletCore/Nether/EngineOptions.swift` is the list of options on the Engine Options screen. Each player calls
  `EngineOptions.apply` right before a load, so a choice there wins over what Rivulet set. "Automatic" changes nothing.
- `RivuletCore/Nether/AudioSettings.swift` is the everyday sound part of Playback settings. It writes the same Engine
  Options keys and stores no copy. Put a new audio feature there too when it is more than a test switch. Apple TV shows
  three lines of description, about 180 characters.
- `Scripts/nether/engine_options.json` accounts for every option the engine has: `screen`, `app: who sets it` or
  `skip: why`. CI fails when one is missing.
- While passthrough is on, nothing may touch the audio session during playback (`PlaybackAudioSessionConfigurator`).

### Updating the engine

When the owner asks for the newest engine:

1. `python3 Scripts/nether/engine.py update` moves the pin, `Package.resolved` and the licence entry, and prints what is
   new, gone or changed.
2. Read the engine's release notes and docs for each new option. Add it to `EngineOptions.swift` with the authors' own
   description, shortened, and to `engine_options.json`, or say there why not. Add conflicts to `EngineOptions.conflicts()`.
3. For a `PACKAGE` line, update that package's parts and versions in `OpenSourceLicenses.swift`. The engine's `Package.swift` names them.
   `Package.resolved` is already done.
4. `engine.py check` and `check_fork.py` must pass, then CI. Tell the owner what is new and what to try on a device.

## Identity

- Rivulet's files keep Rivulet's name in git. `Scripts/nether/apply.py` turns a throwaway checkout into Nether for a build:
  name, bundle ID, team, capabilities, wording. Never commit its result.
- `Scripts/nether/brand.py` draws all artwork. Change it there, not in the images. The owner wants it minimal: a thick N,
  two close colours in a soft gradient, a plain background, no stars or particles.
- Kept, under the owner's own Apple account: iCloud sync (iCloud key-value store, and a CloudKit container
  `iCloud.<bundle ID>.sync` with record type `Accounts`, which must be deployed to production before TestFlight builds can
  use it) and the Top Shelf (app group `group.<bundle ID>`). Both need the paid Developer Program.
- Crash reports come from TestFlight. Nothing is sent to Rivulet's author.
- CarPlay is not planned. Its code stays, with the entitlement off.
- Not wanted by the owner: Discover and trending (metadata comes from the Plex server only) and Watch Together.
  Also not upcoming episodes on a show's page, which come from TMDB (`Nether.listsUpcomingEpisodes`).
  The one exception, asked for by the owner: award badges and episode labels at the top of Home and of a title's
  page (`HeroBadges`), each with a switch.
- Also off: tips, diagnostics upload, trivia, ratings and scores from the author's servers.

## CI

`nether.yml`: the fork and engine option checks on Linux, then `apply.py` and the Apple TV and iPhone/iPad apps, unsigned
Release builds for devices, with proof from the built app that the engine parts are in. A pull request builds only the apps its
files can affect (`apps_to_build.py`). `swiftlint.yml` is Rivulet's.

The last step packs the app (`package.sh`) and puts it in a release of the private `nether-builds` (`deliver.sh`), with the
secret `NETHER_BUILDS_TOKEN`. Only that step and the token test in the first job may see the token. A failed delivery shows as an
error but does not fail the build, so read the run's notices, not only its color.

`testflight.yml` sends the apps to TestFlight, internal testers only, started by hand. Ask the owner before every run. How and with
which account it is set up is private: never write it into this repository.

`codemagic.yaml` is the backup for when GitHub has no free Mac: the same steps through `Scripts/nether/build.sh`, started by
hand only because its free minutes are limited. Use it when GitHub cancels a build for lack of a Mac, one app at a time.
