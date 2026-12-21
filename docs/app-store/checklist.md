# Mokh - App Store Connect submission checklist

Status keys: **ready** (text is in [listing.md](listing.md) or the value is fixed below),
**owner** (needs owner input, exactly what is named), **asset** (a file still has to be made).
Rules were checked against developer.apple.com on 2026-12-21; the URL is beside each one.
Re-check anything marked "not confirmed" in App Store Connect itself.

Fixed values (owner decisions): seller and copyright holder Revaluar Technology LTD, bundle ID
`com.tamzeni.mokh`, iPhone only, iOS 18+, English only, Free, MIT licence.

## 0. Account level (before the app record)

1. **owner** - Confirm in Business > Agreements that the latest Apple Developer Program License Agreement is
   accepted for the Revaluar Technology LTD account. The Paid Applications agreement, tax and banking forms are
   only needed for paid apps or purchases, so a free app does not need them.
2. **owner** - EU Digital Services Act trader status
   ([source](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements)).
   Revaluar Technology LTD is a company, so it should declare itself a **trader**. Apple shows the address
   tied to the company's D-U-N-S number automatically; the owner must give and verify by two-factor code:
   - a **phone number** (international format) for EU customers,
   - an **email address** for EU customers,
   - **documents** proving the business name and address (business or legal records), plus payment
     account details if App Store Connect does not have them yet,
   - and certify that the app complies with EU law.
   This contact block is **shown publicly** on the EU product page. Done in Business > Agreements >
   Compliance (Account Holder or Admin). Apps without verified trader status are not distributed in the EU
   ([source](https://developer.apple.com/news/upcoming-requirements/)).

## 1. Create the app record (Apps > +)

3. **ready** - Platform iOS, name (see listing.md), primary language English (U.S.), bundle ID
   `com.tamzeni.mokh`.
4. **owner** - SKU: any internal string, letters, numbers, `-`, `.`, `_`, not starting with a symbol, cannot be
   changed later ([source](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information)).
   Suggested: `mokh-ios`. Confirm or give another.

## 2. App Information

5. **ready** - Name and subtitle (listing.md). Name 2-30 characters, subtitle 30
   ([source](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information)).
   **owner** - pick one name and one subtitle from the options.
6. **ready** - Category: Games, subcategory Puzzle. No secondary category.
7. **ready** - Content rights: answer **Yes, it contains third-party content, and I have the rights**. The
   app ships the Rubik font (SIL OFL 1.1) and two MIT-licensed packages (Vortex, Pow); both licences
   allow redistribution in an app. Answering Yes with the rights box ticked is accurate and costs nothing;
   Apple requires the rights for any third-party content
   ([source](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information)).
8. **ready** - Age rating questionnaire. Recommended answers give **4+**, the lowest tier
   ([source](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions)):

   | Section | Item | Answer | Why |
   |---|---|---|---|
   | In-app controls | Parental controls | No | None in the app. |
   | In-app controls | Age assurance | No | No age check. |
   | Capabilities | Unrestricted web access | No | No web view, no network. |
   | Capabilities | User-generated content | No | Nothing is posted or shared. |
   | Capabilities | Social media | No | None. |
   | Capabilities | Messaging and chat | No | None. |
   | Capabilities | Shared location | No | Location is never read. |
   | Capabilities | Advertising | No | No ads. |
   | Mature themes | Profanity or crude humor | None | Game text is clean. |
   | Mature themes | Horror or fear themes | None | Abstract tiles, cards and shapes. |
   | Mature themes | Alcohol, tobacco or drug use or references | None | None. |
   | Mature themes | Dating and relationships | None | None. |
   | Medical or wellness | Medical or treatment information | None | No medical content or claims. |
   | Medical or wellness | Health or wellness topics | None | A puzzle game; no health or wellness content or claims ("Infrequent" here would give 9+). |
   | Sexuality or nudity | All three items | None | None. |
   | Violence | Cartoon or fantasy violence | None | Abstract shapes; Signal Boss has simple cars at a junction with no characters and no harm shown. |
   | Violence | Realistic violence, prolonged graphic violence | None | None. |
   | Violence | Guns or other weapons | None | None. |
   | Chance-based | Gambling, simulated gambling | None | No betting or casino mechanics. |
   | Chance-based | Contests | None | No contests or prizes. |
   | Chance-based | Loot boxes | None | No purchases, no random rewards. |
   | Made for Kids | - | No | Not built to the Kids category rules; the choice cannot be undone after approval. |

   Not confirmed: Apple's help page describes the questionnaire by section but does not show its exact
   wording, so the labels above may differ slightly from the form.
9. **ready** - License agreement: Apple's standard EULA (default). The MIT licence covers the source code,
   not the App Store binary's end-user terms.
10. **owner** - EU trader status for this app: inherits the account declaration (item 2); App Compliance >
    Digital Services Act can override per app. Optional Labels and Markings URL: leave empty.

## 3. Pricing and Availability

11. **ready** - Price: Free (USD 0, tier Free).
12. **ready** - Availability: all countries and regions **except China mainland** (owner decision: games there
    need a licence Mokh does not have), EU included.
13. **owner** - iPhone apps can also be offered on Apple silicon Macs and Apple Vision Pro. Decide whether to keep
    those ticked or untick both, since the app is designed and tested for iPhone portrait only.

## 4. App Privacy

14. **ready** - Privacy policy URL `https://mokh-app.pages.dev/privacy` (required for iOS apps)
    ([source](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy)).
    **owner** - confirm the page is live and says the same as the app before submitting.
15. **ready** - Data collection: **"No, we do not collect data from this app"**, Save, then Publish. Result on
    the product page: Data Not Collected. Reason: Apple counts data as collected only when it leaves the
    device; Mokh makes no network requests and keeps its history in SwiftData on the device
    ([definition](https://developer.apple.com/app-store/app-privacy-details/)). Vortex and Pow make no
    network calls either. The project's `PrivacyInfo.xcprivacy` matches (no tracking, no collected data
    types, UserDefaults reason CA92.1).

## 5. Version page (iOS App 1.2.0)

16. **asset** - Screenshots: at least one, up to 10, at **1320 x 2868** (iPhone 18 Pro Max simulator) and/or
    **1206 x 2622** (iPhone 18 Pro simulator), PNG or JPEG with no alpha. See [screenshots.md](screenshots.md).
17. Optional **asset** - App preview video (up to 3). Skip for now.
18. **ready** - Promotional text, description, keywords (listing.md).
19. **ready** - Support URL `https://mokh-app.pages.dev/support`, marketing URL `https://mokh-app.pages.dev`.
    The support page must show real contact details
    ([source](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)).
    **owner** - confirm both pages are live and the support page shows `monder@tamzeni.com`.
20. **ready** - Version 1.2.0; What's New is not shown for a first App Store version (listing.md notes it).
21. **ready** - Copyright `2026 Revaluar Technology LTD`.
22. **asset** - Build: archive and upload 1.2.0 with `testflight.sh`. **owner** - `MARKETING_VERSION` in
    `Mokh.xcodeproj/project.pbxproj` is currently `1.1.0`: it must read `1.2.0` before archiving. Apps must be
    built with Xcode 26 or later
    ([source](https://developer.apple.com/news/upcoming-requirements/)).
23. **ready** - Export compliance: verified that `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO` is set in
    both the Debug and Release configurations of the app target (project.pbxproj lines 331 and 358). With
    it, App Store Connect does not ask the encryption questions
    ([source](https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance)).
    It is accurate: the app makes no network requests and implements no encryption, so no documents are
    needed, France included.
24. **ready** - App Review information > Notes (listing.md). Sign-in required: **No**.
    **owner** - the About entry point line in the notes is a placeholder until the About screen is wired into
    the UI; fill it in (or delete the line) once the build is final.
25. **owner** - App Review contact: **first name, last name, phone number in international format (+country
    code)** and email (`monder@tamzeni.com` unless told otherwise). Required
    ([source](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)).
26. Optional **owner** - Accessibility Nutrition Labels: voluntary for now, Apple says they will become
    required later with no date given
    ([source](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels)).
    Only claim a feature after testing every common task with it (for example Dark Interface and Larger
    Text look plausible; VoiceOver needs a full pass through the games first).
27. **ready** - Version release: choose "Manually release this version" so the owner controls the launch day.
    **owner** - confirm manual vs automatic release.
28. Submit for review.

## 6. Optional: external TestFlight beta

Steps from [Invite external testers](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers):

1. **ready** - An internal testing group must exist first (TestFlight tab).
2. **owner** - Test Information: **feedback email** and **beta contact (name, phone, email)**; beta app
   description can reuse the first paragraph of the description; sign-in not required.
3. Create an external group (TestFlight > External Testing > +), add the 1.2.0 build.
4. **ready** - What to Test: use the "What's new" text in listing.md.
5. Submit for Beta App Review; the first build of a version gets a full review.
6. **owner** - Invite by email or create a public link (cap 1-10,000 testers; optional device/OS filter).
   Decide which.

## Not confirmed

- The exact wording of the age rating form (Apple's help page lists the sections, not the questions).
- Whether China mainland is blocked automatically for a game without a licence; the checklist unticks it by
  hand either way.
- iPhone Duo screenshots: not required today. Apple's spec page says they become required in **April 2027**
  for apps built with the **iOS 27.1 SDK or later**
  ([source](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)).

## Conflicts found in the repo (owner)

- **Stats screenshot**: `shots.sh --store` passes `-tab stats`, which `RootView` does not read yet, so
  `stats.png` comes out as the Play tab until that debug option exists (see screenshots.md).
- **Version**: `MARKETING_VERSION` is `1.1.0` in every target; the listing is written for `1.2.0` (item 22).
- **About screen**: `Mokh/UI/AboutView.swift` exists but nothing opens it yet, so the review notes carry a
  placeholder (item 24).
