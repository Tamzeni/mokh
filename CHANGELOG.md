# Changelog

Versions follow [semantic versioning](https://semver.org).

## Unreleased

- Home screen: one horizontal carousel of games per area instead of a two-column grid.
- Stats: each game shows its level, with a level-over-time chart; accuracy is no longer a headline number.
- Stats: figures are computed once per new round instead of on every redraw, and cards scroll more cheaply.
- New app icon: a brain in six colour panels, one per training area.

## 1.1.0 - 2026-12-21

- Confetti on a new best score and a shine on the level badge when your level goes up.
- The app version is shown at the bottom of the home screen.
- Debug builds: `-demoData` fills an in-memory store with a month of made-up rounds.
- Adds two MIT-licensed Swift packages: Vortex (particles) and Pow (effects).

## 1.0.0 - 2026-12-21

First public release.

- 27 original mini-games across six areas: speed, memory, attention, flexibility, problem solving and math.
- Adaptive difficulty with a saved level (1-20) per game.
- Stats: a 0-1000 index per game, per area and overall.
- Pause menu with resume, restart and how to play.
- Fully offline, light and dark mode, iPhone portrait.
