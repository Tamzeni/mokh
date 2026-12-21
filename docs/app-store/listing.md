# Mokh - App Store listing text

Ready to paste into App Store Connect (English (U.S.), the only localization for now).
Limits are from Apple's help pages, checked 2026-12-21:
[App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information)
(name 2-30 characters, subtitle 30) and
[Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)
(promotional text 170 characters, description 4000, keywords 100 bytes, what's new 4000, review notes 4000 bytes).
The count after each field was measured on the text exactly as written below.

House rules for every field: Mokh is described as a game. No medical, health, cognitive-benefit or
intelligence claims, no comparison with or mention of any other app or product, no em dashes.

## App name (30 max)

Pick one:

| Option | Length |
|---|---|
| `Mokh` | 4 |
| `Mokh: Quick Puzzle Games` | 24 |
| `Mokh: Mind Games Offline` | 24 |

Recommended: `Mokh: Quick Puzzle Games` (the words in the name are searchable, so they are left out of
the keywords).

## Subtitle (30 max)

| Option | Length |
|---|---|
| `27 short games in six areas` | 27 |
| `Bite-size games, fully offline` | 30 |
| `Fast rounds, levels and badges` | 30 |

Recommended: `27 short games in six areas`.

## Promotional text (170 max)

```
The daily run picks three games from the areas you play least. Climb 20 levels in every game, earn ranks, titles and badges, and play it all offline with no account.
```

## Description (4000 max)

```
Mokh is a collection of 27 short, original mini-games. Each round lasts about a minute, so a game fits into a coffee break, a bus stop or the minute before a meeting.

SIX AREAS, 27 GAMES
- Speed: Same Again, Bin Blitz, Dot Burst, Tile Dash, Signal Boss
- Memory: Afterglow, Light Trail, Rewind, Pair Heist, Blind Bounce
- Attention: Dead Centre, Misfit, Hair Trigger, Shell Game, Fill Line
- Flexibility: Ink Trap, Switch Up, Rule Hunt, Contrarian
- Problem solving: Next in Line, Heavyweight, Flip Side, Missing Piece
- Math: Free Fall, Face Off, Sign Here, Nail It

Fling cards, sort shapes into bins, steer traffic through a junction, stop pouring cups right on the line, track marked dots through a shuffle, call where a hidden ball bounces out, and solve sums before they hit the floor.

LEVELS THAT FOLLOW YOU
Every game has 20 levels. Three right answers in a row move you up, a miss moves you down, and each game remembers where you left off. Levels are grouped into ranks, from Spark to Zenith.

DAILY RUN
Not sure what to play? The daily run picks three games from the areas you have played least and plays them back to back.

YOUR STATS
- A 0-1000 rating for each game, each area and overall, compared only with your own past rounds
- The change over 7 days, 30 days or all time, with a trend chart
- A level-over-time chart and top scores for every game
- An activity grid, streaks and plain-language highlights
- Player titles and 12 badges to collect

MADE FOR TOUCH
Swipes, drags and taps instead of rows of buttons. A short how-to and an optional practice round come before each game's first round, and the pause menu can show them again.

OFFLINE AND PRIVATE
- No account, no sign-in
- No ads and no purchases
- No network connection needed, and nothing is collected: your history stays on your device
- Light and dark mode, and text outside the game boards follows your system text size

Mokh is open source under the MIT licence.
```

## Keywords (100 bytes max)

```
brain,mind,memory,logic,math,focus,reflex,reaction,attention,teaser,pattern,number,speed,sequence
```

Notes: comma-separated with no spaces (spaces would spend bytes). The app name, the company name and
words already in the recommended name and subtitle are left out, as
[Apple advises](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information).
No other app or company names. Every keyword is longer than two characters.
If you pick a different name or subtitle, swap words from it out of this list and back in here.

## What's new in version 1.2.0 (4000 max)

Apple does not show this field for an app's first App Store version
([source](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)).
If 1.2.0 is Mokh's first release on the App Store, skip it there and use the text as the TestFlight
"What to Test" note instead.

```
- Daily run: three games from the areas you have played least, back to back.
- Ranks, player titles and 12 badges to earn.
- A new Play tab: one swipeable row of games per area, with your level on every card and this week's streak.
- A new Stats tab: a rating dial, 7 day, 30 day and all-time views, a trend chart, highlights, area trends and an activity grid.
- Each game now shows its level over time.
- Confetti on a new best score and a shine when your level goes up.
- A new app icon and a new typeface.
```

## Copyright

```
2026 Revaluar Technology LTD
```

(App Store Connect adds the copyright symbol itself.)

## Category

- Primary: **Games**, subcategory **Puzzle**
- Secondary: none

## URLs

| Field | Value |
|---|---|
| Support URL | `https://mokh-app.pages.dev/support` |
| Marketing URL | `https://mokh-app.pages.dev` |
| Privacy policy URL | `https://mokh-app.pages.dev/privacy` |

## App Review notes (4000 bytes max)

```
Mokh is an offline puzzle game. There is no account, no sign-in and no demo account is needed. The app makes no network requests, shows no ads, has no purchases and collects no data. Everything is stored on the device with SwiftData.

How to reach every screen:
1. Play tab (opens at launch): the Daily Run card at the top ("Start run") plays three games back to back. Below it, one horizontal row of game cards per area (Speed, Memory, Attention, Flexibility, Problem Solving, Math). Tap any card to open that game.
2. The first time a game opens, a short How to play guide appears, with an optional warm-up round. Each round lasts about 60 seconds.
3. During a round, the pause button opens Resume, Restart, How to play and Quit round.
4. When a round ends, the results screen shows the score, the level change and the rating, with Play again and Done.
5. Stats tab (bottom bar): rating, 7 day / 30 day / all-time picker, title, badges, highlights, trend, areas and activity. It fills in after the first finished round. Tap a game in the Games list for its level-over-time chart and top scores.
6. About: scroll to the bottom of the Play tab and tap "About Mokh". It shows the version, the data statement and the open-source licence notices.

The app has debug launch arguments for automated tests and screenshots (-uitest, -open, -level, -roundSeconds, -demoData). They are compiled out of release builds with #if DEBUG, so the build under review has none of them.

Contact: monder@tamzeni.com
```
