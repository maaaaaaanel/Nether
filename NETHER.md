# Nether

A personal, noncommercial fork of [Rivulet](https://github.com/l984-451/Rivulet). Goal: full Dolby Vision FEL, every way
of handling lossless and spatial audio including receiver passthrough, and settings for nearly all engine options.

**Current milestone: 1.**

1. Rivulet imported, engine parts on, both apps compile in CI.
2. Nether's own name, icon, bundle ID and signing. Remove what needs the original author's account or servers: iCloud,
   push, App Attest, app groups, CarPlay, the hosted speech model, the TMDB and insights services.
3. Receiver passthrough and the engine settings screens.
4. TestFlight, private to the owner. Tell the owner when to join the Developer Program: not before a build compiles.
5. Test FEL, HDR, TrueHD Atmos and DTS:X on the owner's devices and fix what fails.

## Rules

- Never say something works until CI has passed. Claude runs on Linux and cannot compile this.
- Report what CI tested, what only the owner's devices can confirm, and what is unknown.
- Small pull requests. Standard macOS runners only, never `-large` or `-xlarge`. Read the whole log, fix every error at once.
- The repository is public: no personal details, addresses or server names in code, docs, logs or screenshots.
- Never publish built apps, in releases or artifacts. The dual-layer Dolby Vision code is covered by Dolby patents
  according to the engine's docs, and this app is for the owner's devices only.
- Never ask for keys, tokens or certificates in chat. They go in GitHub Secrets. Tokens go in the Keychain, never in logs.
- Signing team and bundle ID belong in a git-ignored file, never in the project file (milestone 2).
- Direct play by default.
- Read AetherEngine's docs (`api`, `formats`, `dolby-vision-fel`, `licensing`) at the pinned tag before using an option.
- Every engine setting gets a short explanation. Explain conflicts in the interface. Passthrough is marked experimental.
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
  them uploads the built app), Dependabot, issue templates, the sponsor button, store screenshots and branding.
- Never open issues or pull requests on Rivulet without the owner asking.

## Engine

- Pinned to 7.85.0 (Rivulet uses 7.83.0), because `audioBitstreamPassthroughCodecs` is newer than 7.83.0. Traits are set
  in `project.pbxproj`. `Scripts/nether/check_fork.py` checks both.
- Full FEL and height audio are only connected on Apple TV in Rivulet. Passthrough is not connected at all.
- Needs Xcode 27. The owner's Mac cannot run it, so CI is the only build.

## CI

`nether.yml`: the fork check on Linux, then the Apple TV and iPhone/iPad apps, unsigned Release builds for devices, with
proof from the built app that the engine parts are in. `swiftlint.yml` is Rivulet's.
