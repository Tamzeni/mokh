# Mokh - App Store listing text

Ready to paste into App Store Connect (English (U.S.); the listing itself is not translated yet).
Limits are from Apple's help pages, checked 2026-12-21:
[App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information)
(name 2-30 characters, subtitle 30) and
[Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)
(promotional text 170 characters, description 4000, keywords 100 bytes, what's new 4000, review notes 4000 bytes).
The count after each field was measured on the text exactly as written below.

House rules for every field: Mokh is described as a game. No medical, health, cognitive-benefit or
intelligence claims, no comparison with or mention of any other app or product, no em dashes.

## App name (30 max)

`Mokh: Mind Games Offline` (24, chosen by the owner 2026-12-21 and in use since 1.3.0).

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

Fling cards, sort shapes into bins, route signals through a circuit, stop charging cells right between the brackets, track marked dots through a shuffle, call where a hidden ball bounces out, and solve sums before they hit the floor.

LEVELS THAT FOLLOW YOU
Every game has 20 levels. Three right answers in a row move you up, a miss moves you down, and each game remembers where you left off. Levels are grouped into ranks, from Spark to Zenith.

THREE DIFFICULTIES
Easy, Medium and Hard apply to every game. Each round earns points, and Mokh suggests the next difficulty when you are ready for it. You decide.

DAILY RUN
Not sure what to play? The daily run picks three games from the areas you have played least and plays them back to back.

YOUR STATS
- A 0-1000 rating for each game, each area and overall, compared only with your own past rounds
- The change over 7 days, 30 days or all time, with a trend chart you can drag
- Focus on one area, or open any day to see its rounds
- A level-over-time chart and top scores for every game
- An activity grid, streaks and plain-language highlights
- Player titles and 12 badges to collect

MADE FOR TOUCH
Swipes, drags and taps instead of rows of buttons. A short how-to and an optional practice round come before each game's first round, and the pause menu can show them again.

OFFLINE AND PRIVATE
- No account, no sign-in
- No ads and no purchases
- No network connection needed, and nothing is collected: your history stays on your device
- 47 languages
- Light and dark mode, marks on colours for colour-blind players, and text outside the game boards follows your system text size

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

## What's new in version 1.4.1 (4000 max)

Covers 1.4.0 as well, which was on TestFlight only.

```
- Three difficulties for every game: Easy, Medium and Hard, with points toward the next one.
- A look of its own for each of the 27 games.
- Stats you can touch: drag the trend, focus on one area, open any day.
- 47 languages, right-to-left ones included.
- Marks on colours when Differentiate Without Color is on.
- Ink Trap is easier to read, Blind Bounce is harder from the start, and similar games no longer share a colour.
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
