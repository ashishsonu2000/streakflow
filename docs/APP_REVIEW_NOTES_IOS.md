# App Review Notes: iOS 1.0.0 (33), Guideline 5.6 resubmission

For App Store Connect → StreakFlow → iOS 1.0.0 → **App Review Information → Notes**.
Build 33 comes from the branch `ios/1.0.0-resubmit` (tag `ios-v1.0.0-33`) and
replaces build 21. It is build 21's code minus every piece of ad code and every
developer-only screen. The Android-only features from Android builds 26–31 are
**not** in it.

## History

1. Build 21 was rejected under 4.3(a) Design - Spam, then resubmitted on
   17 Nov 2026 after the Resolution Center discussion (`IOS_LAUNCH.md` §7).
2. **7 Dec 2026:** build 21 was rejected under **5.6 Developer Code of
   Conduct**: "pattern of unusual behavior … features that appear to have
   been intentionally hidden during the review process".

### What looked hidden in build 21

- The Google Mobile Ads SDK (AdMob), with `GADApplicationIdentifier` and
  `SKAdNetworkItems` in Info.plist, shipped while ads were switched off in
  release builds. The review notes also said "This version does not show ads".
- `InterstitialPolicy` held back interstitials for the first 3 minutes of
  every session, and rewarded-ad code was present but never used.
- The App Privacy label declared AdMob data (Advertising Data, Device ID,
  Coarse Location) that the app never collected because it showed no ads.
- Premium listed "Ad-free experience" and "no ads" although the free app
  showed no ads either.
- The developer routes `/notification-test`, `/achievement-tester` and
  `/ads-test` were registered in release builds, even though nothing linked
  to them.

### Changed in build 33

- `google_mobile_ads` removed (pubspec, lockfile, `lib/core/ads`, banners on
  Home/Calendar/Statistics, Ad Privacy Choices tile, Ads Test page and tests).
- `GADApplicationIdentifier`, `SKAdNetworkItems` and `AdMob.xcconfig`
  removed; Codemagic has no AdMob steps.
- "Ad-free experience" / "no ads" removed from the Premium feature list, the
  paywall and the Settings tile.
- Test routes are registered only in debug/profile builds (`!kReleaseMode`).
- Minimum iOS raised from 14.0 to 15.0, with a committed `ios/Podfile` that
  forces every pod to 15.0: Codemagic's Xcode 27 rejects lower targets.
  The first try, tag `ios-v1.0.0-32`, failed to archive for this reason and
  uploaded nothing.
- The in-app and website privacy policies say that the iPhone app has no ads,
  no advertising SDK and no tracking.

## Notes text (paste as is)

```
Build 33 replaces build 21 following the Guideline 5.6 rejection.

Build 21 contained the Google Mobile Ads SDK even though ads were switched off for this release, plus unused ad-scheduling code. Nothing was ever enabled remotely, but we understand it looked like hidden functionality. Build 33 removes the advertising SDK and all related code completely. The app has:
• no ads and no advertising or analytics SDK;
• no remote configuration, feature flags or server: the app makes no network calls of its own, and everything works offline;
• no features that depend on date, location, region or account;
• no hidden menus or developer screens.
Every feature below is visible to every user from the first launch.

Streak Flow is an independently developed habit tracker, built from scratch in Flutter. It is the only habit-tracking app on this developer account.

FREE FEATURES
• Habits with daily and weekly schedules and configurable targets; schedule-aware streaks.
• Current and best streaks, completion history and a calendar view.
• Statistics on completion, trends and consistency.
• XP and achievements.
• Personalised reminders (local notifications).
• Backup and restore through a file the user exports and imports.
Data is stored only on the device; no login.

SUBSCRIPTION (StreakFlow Premium)
• Auto-renewable subscriptions: monthly (streakflow_premium_monthly) and yearly (streakflow_premium_yearly).
• Where to find it: Settings tab → "StreakFlow Premium". The paywall also opens when a free user taps a Premium feature (e.g. adding a habit beyond the free limit of 20, or a locked statistics card).
• Premium unlocks unlimited habits, up to 5 reminder times per habit, productivity score, advanced insights, weekly and monthly reports, premium themes, advanced achievements and CSV export.
• The paywall shows price, billing period and auto-renewal terms, "Restore purchases", and links to Terms and Privacy. Active subscribers see "Manage subscription in App Store".
• It can be tested with a Sandbox account.

PRIVACY
The app collects no data and does not request App Tracking Transparency. The App Privacy section has been updated to "Data Not Collected".
```

## Resolution Center reply (send before resubmitting)

```
Hello,

Thank you for the review and the explanation.

StreakFlow has no hidden or remotely enabled features. Build 21 included the Google Mobile Ads SDK, which we had switched off for this release, plus unused ad-scheduling code (for example a rule that delayed ads at the start of a session). Ads were never turned on remotely, and the app has no remote configuration or server. We understand, though, that this looked like functionality hidden from review, and that the App Privacy label, which declared advertising data, made it worse.

For build 33 we have:
• removed the advertising SDK and all ad-related code completely;
• removed developer-only test screens from the release build;
• removed "ad-free" from the Premium feature list, since the app shows no ads;
• updated the App Privacy label to "Data Not Collected" and the privacy policy to match.

Every feature is now available to every user from the first launch, and the full list is in the App Review notes. We're happy to provide a screen recording of the app if that would help.

Thank you,
Ashish (CodeSapience)
```

## App Store description (version 1.0.0 → Description)

Reviewed on 7 Dec 2026 against build 33. Every feature listed is in build 33,
and there's no ads or "ad-free" wording. Fixed from the previous text:
"StreakFlows" → "StreakFlow", "Backup and restore" → "Back up and restore".
Changing it needs no new build: paste and **Save**.

```
StreakFlow helps you build better habits, one day at a time.

Track daily or weekly habits with streaks that follow each habit's real schedule. A Mon/Wed/Fri workout is never "broken" on a Tuesday, so your streak shows your true consistency.

WHY STREAKFLOW
• Smart streaks: daily habits or chosen weekdays, and days off never count as missed
• Reminders: a gentle nudge at the time you choose
• Calendar history: see every completed day at a glance
• Statistics: completion rates, current and best streaks, progress over time
• Achievements, XP and levels to keep you motivated
• Quick start: pick your goals (health, fitness, productivity, learning, finance, mindfulness) and get starter habits in seconds
• Archive habits you've paused without losing their history
• Back up and restore your data to a file

PRIVATE BY DESIGN
• No account, no sign-up
• Your habits stay on your device
• Works fully offline

FREE
Everything above, with up to 20 active habits.

STREAKFLOW PREMIUM (optional)
• Unlimited habits
• Productivity score: one weekly score from your completion, consistency and streaks
• Advanced insights: best days, strongest and weakest habits, week-over-week trends
• Weekly and monthly reports you can share
• Premium color themes for light and dark mode
• Advanced achievements for long-term milestones
• CSV export for spreadsheets
• Up to 5 reminder times per habit

SUBSCRIPTION DETAILS
StreakFlow Premium is available as a monthly or yearly auto-renewable subscription. Payment is charged to your Apple Account at confirmation of purchase. The subscription renews automatically unless it is cancelled at least 24 hours before the end of the current period, and your account is charged for renewal within 24 hours before the end of the current period. You can manage or cancel your subscription anytime in Settings → your name → Subscriptions.

Privacy policy: https://streakflow.codesapience.com/privacy-policy.html
Terms of Use: https://streakflow.codesapience.com/terms.html

Small steps. Big change. Start your streak today.
```

Don't add features that build 33 lacks (reminder Done/+1 buttons, evening
check-in, milestone celebrations, Rate tile, Digital Detox) until an iOS build
that contains them is submitted.

## Before you click Add for Review

1. **App Privacy** → set it to *Data Not Collected* and publish the change
   (see `APP_PRIVACY.md`).
2. **Build:** on the 1.0.0 version page, remove build 21 and select build 33
   once it has finished processing in TestFlight.
3. **Subscriptions:** both `streakflow_premium_monthly` and
   `streakflow_premium_yearly` are still listed under In-App Purchases and
   Subscriptions on the version page.
4. **Metadata:** the App Store description, promotional text, screenshots and
   subscription descriptions must not mention ads or "ad-free". Screenshots
   must not show an ad banner.
5. Paste the notes above, **Save**, send the Resolution Center reply, then
   **Add for Review / Resubmit**.

## Don't

- Don't create a new app record or a second account.
- Don't attach the TestFlight builds 22–24 (Digital Detox) to this version.
- Don't claim the Android 26–31 features (reminder Done/+1 buttons, evening
  check-in, milestone celebrations, rate tile): they aren't in build 33.
