# Nether

A native Plex client for Apple TV, iPad and iPhone. Swift 6, SwiftUI, playback by
[AetherEngine](https://github.com/superuser404notfound/AetherEngine). Personal use for now.

**Current milestone: 1** (skeleton, CI, empty app with the engine and its traits, then the MacBook guide).

## Milestones

1. Project skeleton, CI, an empty app that compiles for both platforms with AetherEngine and its traits. Then guide
   the owner through opening it on the MacBook and running it on the Apple TV.
2. Plex sign-in, server selection, one library grid, detail page, playback of one file with the debug overlay.
3. Test FEL, HDR, TrueHD Atmos and DTS:X on the owner's devices and fix what fails. If Xcode 26.3 cannot install to
   the devices, TestFlight moves ahead of this; tell the owner when to join the Developer Program.
4. Full design: home, continue watching, search, seasons and episodes, subtitles, audio settings, progress sync.
5. TestFlight, if the owner pays for the Developer Program.

## Rules

- Never say something works until CI has passed. Claude runs on Linux and cannot compile SwiftUI.
- Report what CI tested, what only the owner's devices can confirm, and what is unknown.
- Small pull requests. The repository is public, so standard macOS runners are free; never use `-large` or `-xlarge`
  ones. Still review before each build, read the whole log and fix every error at once.
- Code must compile on Xcode 27 and 26.3. tvOS 27 / iOS 27 APIs need a compile-time guard (`#if compiler(>=6.4)`)
  as well as `#available`.
- The committed project must open in Xcode with nothing else installed. No XcodeGen.
- Only capabilities a free Apple account allows. No entitlements file so far.
- Signing team and bundle ID live in `Config/Local.xcconfig` (ignored by git), never in the project file.
- The repository is public: no personal details, addresses or server names in code, docs, logs or
  screenshots. Never attach built apps to public releases or artifacts.
- Never ask for keys, tokens or certificates in chat. They go in GitHub Secrets.
- Plex sign-in uses the plex.tv PIN/link flow. The token goes in the Keychain and is never logged: use `AccessToken`,
  send it as a header, never in a URL we build for logging, and call `EngineLog.registerSecret` before playback.
- Direct play only. No server transcoding.
- Features that would block an App Store release sit behind `NETHER_PERSONAL_FEATURES` (see below).
- Read AetherEngine's README and docs (`installation`, `api`, `formats`, `dolby-vision-fel`, `licensing`) at the pinned
  tag before writing player code. Do not guess its API.
- Design: should feel like Apple's own TV app. System components, SF Symbols, system fonts, standard focus. Original
  artwork and naming; no Apple or Plex logos. iPad: sidebar in landscape, hidden behind its button when upright.
- The owner is new to Xcode: give exact steps for anything done there.
- TestFlight workflow stays manual-only and disabled until the owner says otherwise.

## Playback decisions (for milestone 2 onwards)

- Profile 7 FEL: `preferDualLayerDolbyVision = true` with `dolbyVisionHandling = .automatic`. Turn on
  `objectAudioRendering` so Atmos heights survive. Fall back to the engine's normal route when dual-layer is not possible.
- Debug overlay: video route and why, Dolby Vision profile, source audio codec, actual audio output, dropped frames.
- Later: every audio option the engine offers, each with a short explanation. Explain conflicts in the UI. Passthrough
  options are marked experimental.

## Device constraints

- The owner's Mac is Intel and can run Xcode 26.3 at most.
- The owner's devices run system version 27. Apple lists Xcode 26.3 device support only up to 26.2, so installing from
  the Mac may fail. Untested. If it does, TestFlight comes before milestone 3.

## Layout

| Path | What |
| --- | --- |
| `App/Shared` | SwiftUI code for every target. New files are picked up without touching the project |
| `App/iOS`, `App/tvOS` | Per-platform files (asset catalogs) |
| `Packages/PlexKit` | Plex API and models. No UI imports; tests run on Linux |
| `Packages/PlayerEngine` | Pins AetherEngine, sets its traits, re-exports it |
| `Config/Nether.xcconfig` | Shared build settings, `NETHER_PERSONAL_FEATURES` |
| `Scripts/check_project.py` | Pins, traits, licences and secrets check |
| `Scripts/ci` | What the macOS workflows run |

Targets: `Nether` (iPhone, iPad), `Nether TV`, and `Nether TV Preview` (the TV interface without the engine; code there
uses `#if NETHER_NO_ENGINE`).

## AetherEngine facts (7.85.0, checked 2026-12-23)

- Pinned exactly. Traits are set in `Packages/PlayerEngine/Package.swift`: `DualLayerDolbyVision`, `TrueHDObjectAudio`,
  `DTSXObjectAudio`.
- Officially supports Xcode 27 only. Xcode 26.3 is best effort upstream, so our own Xcode 26.3 workflow has to pass on every bump.
- **DTS:X heights are missing from Xcode 26.3 builds.** Swift 6.2 rejects one line of the engine's DTS:X code (seen in
  7.48.0 to 7.85.0), so `PlayerEngine/Package.swift` adds `DTSXObjectAudio` only from Swift 6.4. Check on every bump
  whether that is fixed. Upstream's own 26.3 check builds without traits, so it does not notice.
- **No Apple TV Simulator on Intel Macs.** LibDovi and LibTrueHD have no x86_64 tvOS Simulator slice in any release.
  `Nether TV Preview` exists for that reason. The iOS Simulator slices do include x86_64.
- `NETHER_PERSONAL_FEATURES = NO` turns gated features off at run time in our code. An App Store build should also drop
  the `DualLayerDolbyVision` trait from `PlayerEngine`, because the trait decides what is compiled into the binary.
- When bumping: change the version in `PlayerEngine/Package.swift`, `Package.resolved`, `Licences.swift` and the texts
  in `App/Shared/Licences` if they changed. `check_project.py` catches mismatches.
- `EngineLog.handler` is called from engine threads: mark the closure `@Sendable`.

## CI

| Workflow | Runs | Runner |
| --- | --- | --- |
| `linux.yml` | Every push | `ubuntu-24.04` |
| `apple.yml` | Pull requests and pushes to `main` that change app code, or by hand | `xcode-27`, Xcode 27.2 |
| `xcode26.yml` | Pull requests that change app code, or by hand | `macos-15`, Xcode 26.3 |
| `testflight.yml` | Disabled | needs the variable `NETHER_TESTFLIGHT_ENABLED` |

Trait proof: `check-engine.sh` looks for trait-only symbols in the built app, and `check_engine_report.py` reads what
the running app reports through `AetherEngine.OptionalComponent`.

Claude cannot download artifacts from a cloud session (blocked storage host), so the owner looks at the screenshots.

App switches used by CI: `--sample-data`, `--write-engine-report`, `--tab home|library|settings`.
