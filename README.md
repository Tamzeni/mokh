# Mokh

[![Tests](https://github.com/Tamzeni/mokh/actions/workflows/tests.yml/badge.svg)](https://github.com/Tamzeni/mokh/actions/workflows/tests.yml)

**Mokh** (Arabic for "brain") is an offline brain-training app for iPhone and iPad: 27 original mini-games across
six skill areas, each game in a world of its own, with an adaptive level per game and a 0-1000 rating that
tracks how you are doing. In English and 46 more languages.

No account, no network, no ads. Everything stays on the device.

**[Get Mokh on the App Store](https://apps.apple.com/us/app/mokh-mind-games-offline/id6850004377)** - free, for iPhone and iPad.

<p align="center"><img src="docs/demo.gif" width="240" alt="A tour of Mokh's screens"></p>

<p align="center">
  <img src="docs/screenshots/home.png" width="19%" alt="Home screen">
  <img src="docs/screenshots/ricochet.png" width="19%" alt="Blind Bounce">
  <img src="docs/screenshots/pourOver.png" width="19%" alt="Fill Line">
  <img src="docs/screenshots/sumDrop.png" width="19%" alt="Free Fall">
  <img src="docs/screenshots/crossroads.png" width="19%" alt="Signal Boss">
</p>
<p align="center">
  <img src="docs/screenshots/gridRecall.png" width="19%" alt="Afterglow">
  <img src="docs/screenshots/inkClash.png" width="19%" alt="Ink Trap">
  <img src="docs/screenshots/scaleSense.png" width="19%" alt="Heavyweight">
  <img src="docs/screenshots/tracker.png" width="19%" alt="Shell Game">
  <img src="docs/screenshots/stats.png" width="19%" alt="Stats screen">
</p>

## Features

- **27 games, six areas** - speed, memory, attention, flexibility, problem solving and math.
- **Adaptive difficulty** - three right answers in a row raise the level, one miss lowers it (levels 1-20).
  Each game remembers your level between rounds.
- **Three difficulties** - Easy, Medium and Hard set the range of levels for every game. Rounds earn points, and
  Mokh suggests moving up when you have enough. It never switches by itself.
- **A world per game** - every game has its own backdrop, icon and colours, drawn in code, in light and dark mode.
- **Today's session** - three games picked from the areas you played least, played back to back.
- **Stats** - a rating per game, per area and overall, compared only against your own history: change over
  7 days, 30 days or all time, an activity grid and plain-language insights. Drag the trend to read any day,
  tap an area to focus the page on it, open a day to see its rounds.
- **Touch first** - swipes, drags and taps rather than rows of buttons.
- **47 languages** - with right-to-left layouts for Arabic, Hebrew and Urdu. Boards, arrows and sums never mirror.
  The translations have not had a native review yet: [corrections are welcome](https://github.com/Tamzeni/mokh/issues/41).
- **Accessibility** - marks on every colour that decides an answer (iOS setting Differentiate Without Color),
  Reduce Motion, larger text on every screen outside the boards, and VoiceOver labels.
- **How to play** - a short intro before each game's first round, and again from the pause menu.
- **Fully offline** - SwiftUI and SwiftData, light and dark mode, iPhone (portrait) and iPad (any orientation or window size: grids on Home, a two-column Stats dashboard, boards that scale to fill the screen). Two small MIT-licensed
  Swift packages add particle and shine effects: [Vortex](https://github.com/twostraws/Vortex) and
  [Pow](https://github.com/EmergeTools/Pow).

## Games

| Area | Games |
|---|---|
| Speed | Same Again, Bin Blitz, Dot Burst, Tile Dash, Signal Boss |
| Memory | Afterglow, Light Trail, Rewind, Pair Heist, Blind Bounce |
| Attention | Dead Centre, Misfit, Hair Trigger, Shell Game, Fill Line |
| Flexibility | Ink Trap, Switch Up, Rule Hunt, Contrarian |
| Problem solving | Next in Line, Heavyweight, Flip Side, Missing Piece |
| Math | Free Fall, Face Off, Sign Here, Nail It |

The games are built on public cognitive-science paradigms (n-back, flanker, Stroop, go/no-go,
task switching, mental rotation and others), with Mokh's own names, art and code.
Mokh is a hobby project, is not affiliated with any other brain-training product, and makes
no medical or cognitive-benefit claims.

## Build and run

Requires a recent Xcode with an iOS 18+ simulator or device.

1. Open `Mokh.xcodeproj`.
2. Under *Signing & Capabilities*, pick your own team and change the bundle ID (the project carries no team).
3. Run the `Mokh` scheme.

Tests from the command line (use any simulator you have installed):

```bash
xcodebuild -project Mokh.xcodeproj -scheme Mokh -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
```

The UI tests are one per area (`testSpeed`, `testMemory`, ...), so add
`-only-testing:MokhUITests/AllGamesUITests/testSpeed` to run just one.

`testflight.sh` archives and uploads to TestFlight; it reads the team and App Store Connect key
from `~/.appstoreconnect/mokh.env`, outside the repo.

## Project layout

- `Mokh/Core` - `GameSession` (clock, score, level staircase), `GameInfo`, `Catalog`,
  `Stats` (rating maths) and the SwiftData `PlayRecord`.
- `Mokh/UI` - home, the game host (how-to, practice, countdown, HUD, pause, results) and stats screens.
- `Mokh/Games/<Area>/<Game>.swift` - one file per game: its `GameInfo`, a pure `Logic` struct
  and its view. `Speed/TwinCheck.swift` is the reference to copy when adding a game.
- `MokhTests` - unit tests of the session, the stats and every game's puzzle generator.
- `MokhUITests` - end to end: every game is opened, played through a short round and checked in Stats.

### Debug launch arguments

Debug builds only:

- `-uitest` - 5 second rounds and an in-memory store.
- `-open <gameID>` - jump straight into a game.
- `-level <n>` - start rounds at level n (1-20).
- `-roundSeconds <n>` - round length.
- `-demoData` - an in-memory store filled with a month of made-up rounds.
- `-statsTab` - open on the Stats tab.
- `-colorMarks` - show the colour marks as if Differentiate Without Color were on.

`shots.sh <dir> [level]` screenshots every game mid-round in the booted simulator.

## How the rating works

A round's rating is `1000 * (1 - exp(-score / refScore))`, where `refScore` is the game's reference
score for a strong round. A game's rating is the mean of the best 3 of its last 10 rounds, an area's
rating is the mean of its played games, and the overall rating is the mean of the areas played.

## Versioning

Mokh follows [semantic versioning](https://semver.org). Releases are tagged `vMAJOR.MINOR.PATCH`
and listed under [Releases](../../releases); changes are in [CHANGELOG.md](CHANGELOG.md).

## Contributing

Issues and pull requests are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md). Security problems go
through [SECURITY.md](SECURITY.md).

## Privacy

Mokh collects no data: see the [privacy policy](https://mokh-app.pages.dev/privacy).

## License

[MIT](LICENSE). The Mokh name and app icon are not covered by that license. The bundled Rubik font
(`Mokh/Fonts`) is under the SIL Open Font License 1.1, included beside it.
[Vortex](https://github.com/twostraws/Vortex) and [Pow](https://github.com/EmergeTools/Pow) are MIT-licensed.
The app's About screen shows every notice.
