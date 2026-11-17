# App Review Notes: iOS 1.0.0 (21) resubmission

For App Store Connect → StreakFlow → iOS 1.0.0 → **App Review Information → Notes**.
Resubmitting build 21 after the Guideline 4.3(a) Resolution Center discussion
(see `IOS_LAUNCH.md` §7). Checked against the `ios-v1.0.0-21` tag.

## Notes text (paste as is)

```
Resubmitted at App Review's request following our Resolution Center discussion on Guideline 4.3(a).

Streak Flow is an independently developed habit tracker, built from scratch in Flutter. It is the only habit-tracking app on this developer account.

• Offline-first: habits and history are stored locally on the device; no account or internet connection required.
• Daily and weekly schedules with configurable targets; schedule-aware streaks, so off-days on a custom schedule don't break a streak.
• Data export and import to move full habit history to another device without a cloud account.
• Current and best streaks, completion history and calendar-based progress view.
• Statistics on completion, trends and long-term consistency.
• XP and achievements for motivation.
• Personalised reminders.

SUBSCRIPTION (StreakFlow Premium)
• Auto-renewable subscription, monthly (streakflow_premium_monthly) and yearly (streakflow_premium_yearly).
• To find it: Settings tab → "StreakFlow Premium". The paywall also opens when a free user reaches a Premium feature (e.g. adding a habit beyond the free limit of 20).
• Premium unlocks unlimited habits, up to 5 reminder times per habit, productivity score, advanced insights, weekly and monthly reports, premium themes, advanced achievements and CSV export. All core habit tracking is free.
• The paywall shows price, billing period and auto-renewal terms. "Restore purchases" and links to Terms and Privacy are on the same screen.
• Active subscribers see "Manage subscription in App Store" on that screen.

ADS AND PRIVACY
This version does not show ads. The app does not collect personal data and does not request App Tracking Transparency because it does not track users.

No login is required to review the app. The subscription can be tested with a Sandbox account.
```

## Before you click Add for Review

1. **Subscriptions attached to the version.** On the 1.0.0 version page,
   **In-App Purchases and Subscriptions** must list both
   `streakflow_premium_monthly` and `streakflow_premium_yearly`. A first
   subscription has to be submitted with an app version; without it the
   reviewer can't load prices (likely a 2.1 rejection).
2. **Subscription status** is "Ready to Submit" (or "Waiting for Review"),
   with a review screenshot and localized display name.
3. **Terms of Use (3.1.2).** The in-app Terms screen covers subscriptions,
   or the App Store description links to Apple's standard EULA.

Then paste the notes, **Save**, and **Add for Review**.

## Not in build 21 (don't claim these)

Reminder Done/+1 notification buttons and the evening check-in shipped on
Android in builds 26-27 (9 and 12 Nov 2026), after iOS build 21. Digital
Detox screen-time alerts are in iOS builds 22-24 and need the Family
Controls entitlement; keep them for a later update.
