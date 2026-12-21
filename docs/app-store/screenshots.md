# Mokh - App Store screenshots

Source: [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications), checked 2026-12-21.

## Sizes required now (iPhone, portrait)

| Display class | Accepted sizes (px) | Status today | Simulator that produces it |
|---|---|---|---|
| iPhone with Dynamic Island, medium | 1206 x 2622 or 1179 x 2556 | **Required** (at least one) | **iPhone 18 Pro** -> 1206 x 2622 (also iPhone 17 Pro, iPhone 17) |
| iPhone with Dynamic Island, large | 1320 x 2868, 1290 x 2796 or 1260 x 2736 | Optional; scaled down to smaller classes when given | **iPhone 18 Pro Max** -> 1320 x 2868 (also iPhone 17 Pro Max; iPhone Air gives 1260 x 2736) |
| iPhone Duo, outer / inner | 1398 x 2034 / 2007 x 2853 | Not required yet: required from **April 2027** for apps built with the iOS 27.1 SDK or later | iPhone Duo simulator (not covered by `shots.sh`) |
| Older classes (Face ID, Home button) | various | Optional, Apple scales from the larger classes | - |

Rules: 1 to 10 screenshots per size, PNG or JPEG, **no alpha channel or transparency**.
Simulator pixel sizes were read from the installed device profiles (`main-screen-width/height`).

Recommendation: capture one set on **iPhone 18 Pro Max** (1320 x 2868) and one on **iPhone 18 Pro**
(1206 x 2622), the same screens in the same order. If App Store Connect accepts the large set for the
medium class on your account, the second set is optional; uploading both removes the doubt.

Not confirmed: Apple's page marks the medium class required and also lists a fallback for it, so it is
unclear whether a large set alone satisfies it. Uploading both sets avoids the question.

## Screens, in upload order

Captions are ideas for text placed above each screenshot in a framed version; plain captures are fine too.

| # | File from `shots.sh --store` | Screen | Caption idea |
|---|---|---|---|
| 1 | `home.png` | Play tab with the daily run card and the area rows | 27 quick games, six areas |
| 2 | `ricochet.png` | Blind Bounce mid-round | Call where the ball comes out |
| 3 | `crossroads.png` | Signal Boss mid-round | Keep the junction moving |
| 4 | `pourOver.png` | Fill Line mid-round | Stop every cup on the line |
| 5 | `sumDrop.png` | Free Fall mid-round | Beat the sums to the floor |
| 6 | `inkClash.png` | Ink Trap mid-round | Ink or word? Pick fast |
| 7 | `gridRecall.png` | Afterglow mid-round | Tap back the lit tiles |
| 8 | `stats.png` | Stats tab with the rating dial and trend | Your rating, your levels, your badges |

Keep caption text free of health, memory-improvement or intelligence claims, and of other products' names.

## How to capture

The script needs a **Debug** build of Mokh installed on the simulator, because `-demoData`, `-open`,
`-level`, `-roundSeconds` and `-tab` exist only in Debug builds. Install it by running the `Mokh` scheme
once on that simulator from Xcode.

```sh
# Large set (1320 x 2868)
SIM="iPhone 18 Pro Max" ./shots.sh --store ~/Desktop/mokh-shots/large
# Medium set (1206 x 2622)
SIM="iPhone 18 Pro" ./shots.sh --store ~/Desktop/mokh-shots/medium
# Other games or level: list game IDs (from Mokh/Core/Catalog.swift) and set LEVEL / WAIT
LEVEL=9 WAIT=8 SIM="iPhone 18 Pro" ./shots.sh --store ~/Desktop/mokh-shots/medium tapRush pairVault
```

What it does: boots the simulator if needed, sets the status bar to 9:41, Wi-Fi and full signal, full
charged battery, launches the app with `-demoData` (an in-memory month of made-up rounds, nothing written to
the simulator's real store), captures Home, Stats and each listed game mid-round, flattens every PNG to
remove alpha, checks that alpha is gone (fails if not) and warns if a size is not an accepted iPhone size.
It clears the status bar override when it exits. With no `--store`, the script keeps its old behaviour
(`./shots.sh <dir> [level] [seconds]`, every game mid-round).

Before uploading, look at each file: the game shots are taken a few seconds into a live round, so an
unlucky frame (a transition or a wrong-answer flash) is possible; rerun with a different `WAIT`.

**Known gap:** the Stats shot relies on a debug-only `-tab stats` launch argument that the app does not
have yet (the tab bar has no selection binding). Until it is added to `RootView`, `stats.png` shows the
Play tab; capture Stats by hand instead (tap Stats, then
`xcrun simctl io "iPhone 18 Pro" screenshot stats-raw.png` and flatten it as the script does).
