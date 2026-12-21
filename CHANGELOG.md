# Changelog

Versions follow [semantic versioning](https://semver.org).

## Unreleased

- Home screen: one horizontal carousel of games per area instead of a two-column grid.
- Stats: each game shows its level, with a level-over-time chart; accuracy is no longer a headline number.
- Stats: figures are computed once per new round instead of on every redraw, and cards scroll more cheaply.
- New app icon: a brain in six colour panels, one per training area.
- Stats redesign: a time range (7 days, 30 days, all), a six-arc rating dial with the change over the range,
  "Worth knowing" insights, a trend chart fitted to your data, area trend lines, an activity grid and a
  carousel of recently played games.
- "Index" is now called "rating" throughout.
- Home redesign: a "today's session" card that plays three games from your least-played areas back to back,
  the week's streak dots, and level progress on every game card.
- Typeface: Rubik (SIL OFL 1.1) across the app. Text outside the game boards follows the system text size.

## 1.1.0 - 2026-12-21

- Confetti on a new best score and a shine on the level badge when your level goes up.
- The app version is shown at the bottom of the home screen.
- Debug builds: `-demoData` fills an in-memory store with a month of made-up rounds.
- Adds two MIT-licensed Swift packages: Vortex (particles) and Pow (effects).

## 1.0.0 - 2026-12-21

First public release.

- 27 original mini-games across six areas: speed, memory, attention, flexibility, problem solving and math.
- Adaptive difficulty with a saved level (1-20) per game.
- Stats: a 0-1000 rating per game, per area and overall.
- Pause menu with resume, restart and how to play.
- Fully offline, light and dark mode, iPhone portrait.
