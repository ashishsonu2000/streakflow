# App Privacy — StreakFlow (iOS)

Answers for App Store Connect → the app → **App Privacy** ("nutrition
labels").

## Current answer (from iOS 1.0.0 build 32, 7 Dec 2026)

**Do you or your third-party partners collect data from this app?** →
**No, we do not collect data from this app** → the label shows
**Data Not Collected**.

Why this is correct for build 32:

- Habits, check-ins, streaks and settings stay on the device (Isar +
  shared_preferences). No account, server, analytics or crash-reporting SDK.
- **No ads:** the Google Mobile Ads SDK was removed from the iOS app after the
  Guideline 5.6 rejection of build 21 (see `APP_REVIEW_NOTES_IOS.md`).
- Premium is an Apple subscription (StoreKit), verified on the device. Apple
  handles the purchase data, and it doesn't count as the app collecting it.
- Feedback is sent through the user's own Mail app.
- Fonts are bundled (`GoogleFonts.config.allowRuntimeFetching = false`), so
  the app doesn't download them.
- No `NSUserTrackingUsageDescription`, so the app never shows the App Tracking
  Transparency prompt.

## Why the old answer caused trouble

Until 7 Dec 2026 the label declared AdMob data (Coarse Location, Device ID,
Product Interaction, Advertising Data, Diagnostics) "because ads would be
turned on before launch". The app showed no ads, so Apple saw an app that
declared advertising data with no visible advertising. That was part of the
5.6 "features hidden during review" rejection. **Declare only what the
submitted build actually does.**

## If ads or another data-collecting SDK come back

Ship it in a normal update in which the feature is active and visible from the
first launch, no grace period. Update this label, `PrivacyInfo.xcprivacy`, the
privacy policy (app and website) and the App Review notes **in the same
submission**. For AdMob the data types were: Coarse Location, Device ID,
Product Interaction, Advertising Data, Crash/Performance/Other Diagnostic Data.
Purposes: Third-Party Advertising and Analytics. Linked to identity: No.
Used for tracking: No without ATT, Yes for Device ID, Advertising Data and
Product Interaction once ATT is added.

## Privacy Policy URL

streakflow-site `privacy-policy.html`, updated 7 Dec 2026: the iPhone app has
no ads, no advertising SDK and no tracking; the AdMob sections apply to
Android only.
