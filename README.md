# Nether

<img src="RivuletiOS/Assets.xcassets/AppIcon.appiconset/Rivulet-iOS-1024.png" width="96" alt="Nether's icon: a thick N">

A personal, noncommercial fork of [Rivulet](https://github.com/l984-451/Rivulet) by Bain Gurley, a video player for Apple
TV, iPad and iPhone. It is made for one person's own devices and Plex server. It is not affiliated with or supported by
Rivulet, Plex, Dolby or DTS.

If you want the app, get [Rivulet](https://github.com/l984-451/Rivulet) itself. No builds are offered here, and problems
with this fork should not be reported to Rivulet's author.

## What is different

The main points. [DIFFERENCES.md](DIFFERENCES.md) has the full comparison with Rivulet, in features and design.

**Picture and sound**
- [AetherEngine](https://github.com/superuser404notfound/AetherEngine) is built with its optional parts switched on: both
  layers of Dolby Vision Profile 7 (FEL), and the height channels of TrueHD Atmos and DTS:X.
- Receiver passthrough, which is experimental and has not worked on the one setup tried.
- The everyday sound settings are in Playback settings, with a short explanation for each. An Engine Options screen has
  nearly every other option of the engine, and says when two of them conflict.
- On Apple TV, HDR10+ films can play as Dolby Vision, for a TV that has Dolby Vision but no HDR10+. Off until switched on.
- A player button that zooms past black bars in the picture.

**Media server**
- Audio and subtitles follow the choice on the media server for each title, and picks are saved back to it. One setting covers
  Plex, Jellyfin and Emby. Only Plex has been tried.
- Videos play in Original quality by default, at home and away.
- Movie and episode pages show what will play: resolution, HDR format, Dolby Vision profile, audio format and subtitles.
  On Apple TV the player's Info card does too.

**Interface**
- In European Portuguese as well as Rivulet's languages. The choice is in the system's own Settings, on Apple TV too.
- On Apple TV, any row of the sidebar can be moved, and all but a few, such as Home, hidden. On iPhone the same goes for the tabs,
  with Search always last. On iPad, the sidebar's own Edit arranges the libraries and the top bar.
- The progress bar shows chapters.
- Movie and show pages follow Apple's TV app, with every tag, score and file detail kept. A movie's versions are a row of cards.
- A movie's edition, such as IMAX, is a tag on its page, and Apple TV posters always show it. Versions lists the movie's other
  editions on the same Plex server, by name.
- Titles at the top of Home say whether they are a movie or a show, with genres, year and age rating. Descriptions there are not
  cut at the first full stop.
- On Apple TV, the Siri button searches inside the app.
- What an episode or a movie does when selected is a choice: play, open its page or open its show. Continue Watching, other rows
  and a show's page each have their own.
- Settings have the same pages, order and names on Apple TV, iPad and iPhone, except where the devices work differently.
- Its own changelog in settings.
- On Apple TV, every button under the progress bar has an icon and a name, and Speed and Quality have their own.
- On iPhone, videos open sideways even with the rotation lock on, and a button turns them upright.
- Titles at the top of Home and on their own page can show their biggest award, when the next episode or a finale airs, and whether
  all episodes are on the server.
  Awards come from IMDb and air dates from TVmaze. Each can be turned off.
- On iPad and iPhone, the top of Home follows Apple's TV app: taller, on a black page, with the whole
  picture on a wide screen and Plex's square one on an upright screen. Tapping the picture opens the title's page.
- The top of Home can mix in any collection from the server. It shows ten titles at most.
- On iPad and iPhone, one downloads screen shows progress and sizes, and deletes with a swipe or a menu.
- On iPad and iPhone, Picture in Picture shows text subtitles.
- Automatic skips of intros, recaps and commercials wait for a countdown you can set and stop.
- On iPad and iPhone, a card with a picture and a countdown offers the next episode, as on Apple TV.
- When a movie ends, a card offers the next one of its series, or a similar one from the server. It never starts by itself, and a
  switch turns it off.
- Its own name and artwork.

**Left out:** Discover, Watch Together, trivia, tips, and anything else that needs the original author's servers.

## Status

| | Apple TV | iPad and iPhone |
|---|---|---|
| Compiles | Yes | Yes |
| Dolby Vision FEL, Atmos and DTS:X height | Work on the owner's device | Being tested |
| Plex audio and subtitle choices | Work on the owner's device | Work on the owner's devices |
| Jellyfin and Emby | Not tested | Not tested |
| Receiver passthrough | Noise on the one setup tried with engine 7.85.0, silence with 7.86.0. No TrueHD | Not possible |

## For whoever works on it

- [HANDOVER.md](HANDOVER.md) explains how the project works, how to do the usual jobs, and what is open. AI tools start at
  [AGENTS.md](AGENTS.md).
- [NETHER.md](NETHER.md) has the rules, the current milestone, and how to update the engine and merge Rivulet's changes.
- Rivulet's files keep Rivulet's name here. `Scripts/nether/apply.py` turns a throwaway copy into Nether for a build.
- GitHub Actions compiles both apps for every pull request and checks that the engine parts are in them. The apps go to a
  private repository of the owner and are never published.

## Licence

Rivulet and the changes made here are licensed under the
[PolyForm Noncommercial License 1.0.0](LICENSE). Nobody may sell this code or anything based on it.

> Required Notice: Copyright (C) 2025-2026 Bain Gurley

Rivulet's full history is kept in this repository. Third-party components keep their own licences.
