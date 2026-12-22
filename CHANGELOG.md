# Changelog

Versions follow [semantic versioning](https://semver.org). Every new TestFlight build gets a new version number.

## 1.4.1 - 2026-12-22

Submitted to the App Store on 2026-12-22, together with everything in 1.4.0.

- Easier to tell games apart: nine games moved to a clearer colour of their own.
- Ink Trap shows its words on a dark sheet, so yellow and orange can be read in light mode.
- Blind Bounce starts with more walls and asks for two bounces from level 2.
- Ratings for Free Fall and Blind Bounce are measured against a recalculated typical round.
- Fill Line's brackets no longer hint at the moment to release. Nail It keeps its running total clear of the tiles.
- Stats cards arrive one after another, and a game's page grows out of its tile.
- Bin Blitz: the belt reaches both edges on a landscape iPad.

## 1.4.0 - 2026-12-22

TestFlight only.

- Three difficulties for every game: Easy, Medium and Hard. Rounds still adapt, inside the band you choose.
- Points for every round, and a suggestion to move up a difficulty that you can accept or turn down.
- A visual world of its own for each of the 27 games: original backdrop, icon and colours. Rules unchanged.
- Interactive stats: drag the rating trend, focus the page on one area, open any day to see its rounds.
- Localization in 46 languages besides English, with right-to-left layouts for Arabic, Hebrew and Urdu.
- A round on an easier difficulty no longer lowers a game's saved level.
- Colour blindness: with the iOS setting Differentiate Without Color on, every colour that decides an answer carries
  its own small mark. Misfit drops its shade-only rounds, and Dot Burst decoys and Contrarian cues also differ by shape.
- VoiceOver: Contrarian now says where the plate sits when the rule asks for it.
- Pair Heist shows the second card of a pair in colour before it settles.

## 1.3.0 - 2026-12-21

The first version on the App Store.

- iPad support, in any orientation and window size: Home shows a grid of game cards per area, Stats becomes a
  two-column dashboard, game boards scale up to fill the screen, and how-to, results and the pause menu sit in a
  centred column.
- Tests: the end-to-end UI test is split into one test per area, plus a Home navigation test and an iPad smoke test.

## 1.2.0 - 2026-12-21

- Licence changed from GPL-3.0 to MIT.
- About screen: version, a plain statement of what happens to your data, privacy policy, support and
  source links, and the licence notices for Mokh, Vortex, Pow and the Rubik font.
- Privacy manifest (`PrivacyInfo.xcprivacy`): no tracking, no data collected, UserDefaults declared.
- Home screen: one horizontal carousel of games per area instead of a two-column grid.
- Stats: each game shows its level, with a level-over-time chart; accuracy is no longer a headline number.
- Stats: figures are computed once per new round instead of on every redraw, and cards scroll more cheaply.
- New app icon: a brain in six colour panels, one per training area.
- Stats redesign: a time range (7 days, 30 days, all), a six-arc rating dial with the change over the range,
  "Worth knowing" insights, a trend chart fitted to your data, area trend lines, an activity grid and a
  carousel of recently played games.
- "Index" is now called "rating" throughout.
- Every game has a new name, tagline and how-to text; screens are reworded ("Play", "Daily run", "Highlights",
  "Warm-up"), and results headlines react to the round.
- Ranks per game level, a player title and twelve badges, all worked out from your stored rounds.
- Fill Line and Signal Boss have new settings of their own (energy cells; pulses and gates). Rules unchanged.
- Accessibility: decorative motion respects Reduce Motion, area-coloured text meets contrast in light mode,
  how-to, pause and results text follows the system text size (capped at AX2).
- Pow is pinned to its tagged 1.0.6 release.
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
