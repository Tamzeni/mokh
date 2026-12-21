# Mokh

[![Tests](https://github.com/Tamzeni/mokh/actions/workflows/tests.yml/badge.svg)](https://github.com/Tamzeni/mokh/actions/workflows/tests.yml)

**Mokh** (Arabic for "brain") is an offline brain-training app for iPhone: 27 original mini-games across
six skill areas, an adaptive level per game and a 0-1000 index that tracks how you are doing.

No account, no network, no ads. Everything stays on the device.

<p align="center"><img src="docs/demo.gif" width="240" alt="A tour of Mokh's screens"></p>

<p align="center">
  <img src="docs/screenshots/home.png" width="19%" alt="Home screen">
  <img src="docs/screenshots/ricochet.png" width="19%" alt="Ricochet">
  <img src="docs/screenshots/pourOver.png" width="19%" alt="Pour Over">
  <img src="docs/screenshots/sumDrop.png" width="19%" alt="Sum Drop">
  <img src="docs/screenshots/crossroads.png" width="19%" alt="Crossroads">
</p>
<p align="center">
  <img src="docs/screenshots/gridRecall.png" width="19%" alt="Grid Recall">
  <img src="docs/screenshots/inkClash.png" width="19%" alt="Ink Clash">
  <img src="docs/screenshots/scaleSense.png" width="19%" alt="Scale Sense">
  <img src="docs/screenshots/tracker.png" width="19%" alt="Tracker">
  <img src="docs/screenshots/stats.png" width="19%" alt="Stats screen">
</p>

## Features

- **27 games, six areas** - speed, memory, attention, flexibility, problem solving and math.
- **Adaptive difficulty** - three right answers in a row raise the level, one miss lowers it (levels 1-20).
  Each game remembers your level between rounds.
- **Today's session** - three games picked from the areas you played least, played back to back.
- **Stats** - an index per game, per area and overall, compared only against your own history: change over
  7 days, 30 days or all time, a trend chart, an activity grid and plain-language insights.
- **Touch first** - swipes, drags and taps rather than rows of buttons.
- **How to play** - a short intro before each game's first round, and again from the pause menu.
- **Fully offline** - SwiftUI and SwiftData, light and dark mode, iPhone portrait. Two small MIT-licensed
  Swift packages add particle and shine effects: [Vortex](https://github.com/twostraws/Vortex) and
  [Pow](https://github.com/EmergeTools/Pow).

## Games

| Area | Games |
|---|---|
| Speed | Twin Check, Quick Sort, Flash Count, Tap Rush, Crossroads |
| Memory | Grid Recall, Path Echo, Back Track, Pair Vault, Ricochet |
| Attention | Center Arrow, Odd One, Hold Fire, Tracker, Pour Over |
| Flexibility | Ink Clash, Rule Flip, Shape Shift, Opposite Day |
| Problem solving | Sequence Lab, Scale Sense, Spin Match, Pattern Grid |
| Math | Sum Drop, Greater Side, Missing Sign, Target Total |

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

`testflight.sh` archives and uploads to TestFlight; it reads the team and App Store Connect key
from `~/.appstoreconnect/mokh.env`, outside the repo.

## Project layout

- `Mokh/Core` - `GameSession` (clock, score, level staircase), `GameInfo`, `Catalog`,
  `Stats` (index maths) and the SwiftData `PlayRecord`.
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

`shots.sh <dir> [level]` screenshots every game mid-round in the booted simulator.

## How the index works

A round's index is `1000 * (1 - exp(-score / refScore))`, where `refScore` is the game's reference
score for a strong round. A game's index is the mean of the best 3 of its last 10 rounds, an area's
index is the mean of its played games, and the overall index is the mean of the areas played.

## Versioning

Mokh follows [semantic versioning](https://semver.org). Releases are tagged `vMAJOR.MINOR.PATCH`
and listed under [Releases](../../releases); changes are in [CHANGELOG.md](CHANGELOG.md).

## Contributing

Issues and pull requests are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md). Security problems go
through [SECURITY.md](SECURITY.md).

## License

[GPL-3.0](LICENSE). The Mokh name and app icon are not covered by that license. The bundled Rubik font
(`Mokh/Fonts`) is under the SIL Open Font License 1.1, included beside it.
