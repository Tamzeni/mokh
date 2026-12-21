# Mokh

Offline brain-training app for iPhone (SwiftUI, iOS 18+, portrait, no network, no dependencies).
27 original games across six areas (speed, memory, attention, flexibility, problem solving, math),
each built on a public cognitive-science paradigm, with an adaptive level and a 0-1000 index
per game, per area and overall.

## Layout

- `Mokh/Core` - `GameSession` (clock, score, 3-up/1-down level staircase), `GameInfo`, `Catalog`,
  `Stats` (index maths) and the SwiftData `PlayRecord`.
- `Mokh/UI` - home, the game host (how-to, practice, countdown, HUD, results) and stats screens.
- `Mokh/Games/<Area>/<Game>.swift` - one file per game: its `GameInfo`, a pure `Logic` struct
  and its view. `Speed/TwinCheck.swift` is the reference to copy when adding a game.
- `MokhTests` - unit tests of the session, the stats and every game's puzzle generator.
- `MokhUITests` - end to end: every game is opened, played through a short round and checked in Stats.

## Build and test

```bash
xcodebuild -project Mokh.xcodeproj -scheme Mokh -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test
```

## Debug launch arguments

- `-uitest` - 5 second rounds and an in-memory store.
- `-open <gameID>` - jump straight into a game.
- `-level <n>` - start rounds at level n (1-20).
- `-roundSeconds <n>` - round length.

`shots.sh <dir> [level]` screenshots every game mid-round in the booted simulator.

## Index

A round's index is `1000 * (1 - exp(-score / refScore))`, where `refScore` is the game's reference
score for a strong round. A game's index is the mean of the best 3 of its last 10 rounds, an area's
index is the mean of its played games, and the overall index is the mean of the areas played.
All data stays on the device.

## Requirements and signing

A recent Xcode with an iOS 18+ simulator or device. The project carries no Apple team: pick your own under
Signing & Capabilities (and change the bundle ID), or pass `DEVELOPMENT_TEAM=<your team>` to `xcodebuild`.
`testflight.sh` reads the team and App Store Connect key from `~/.appstoreconnect/mokh.env`, outside the repo.

## License

GPL-3.0, see `LICENSE`. The Mokh name and app icon are not covered by that license.
