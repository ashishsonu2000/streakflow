# StreakFlow iOS 1.0.0 (33): text to paste

Paste-only copy. Background and checklist: [APP_REVIEW_NOTES_IOS.md](APP_REVIEW_NOTES_IOS.md).

---

## 1. App Review Information → Notes

Delete the old 4.3(a) text first, then paste:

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

---

## 2. Resolution Center reply

App Review → the rejected 5.6 submission → Reply:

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

---

## Order

1. App Privacy → **Data Not Collected** → Publish
2. Paste the corrected Description (in APP_REVIEW_NOTES_IOS.md → "App Store description") and check the subscription text for "ads" / "ad-free"
3. Version 1.0.0 → Build: remove 21, add **33** → Save
4. Paste the Notes (section 1) → Save
5. Send the Resolution Center reply (section 2)
6. Add for Review → Submit for Review
