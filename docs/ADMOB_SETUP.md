# AdMob Setup — Streak Flow

Developer guide for the Google Mobile Ads integration
(`google_mobile_ads` 9.1.0, Google Mobile Ads SDK + User Messaging Platform).

> **Golden rule:** development and closed testing use **Google test ads**.
> Never tap your own production ads, never ask testers to tap ads, and never
> generate artificial impressions or clicks. AdMob can limit or disable the
> account for invalid traffic.

---

## 0. How it fits together

```
lib/core/entitlements/entitlement_provider.dart   FREE / PREMIUM (no billing yet → FREE)
lib/core/ads/
  ad_config.dart            ADS_ENV + ad unit IDs (single source of truth)
  ad_consent_service.dart   UMP consent (Google's form; no custom dialog)
  ads_controller.dart       consent → canRequestAds → MobileAds.initialize()
  ad_providers.dart         Riverpod providers; activeAdUnitIdsProvider = the gate
  banner_ad_slot.dart       reusable inline adaptive banner
  interstitial_policy.dart  when an interstitial may appear
  interstitial_ad_service.dart
  rewarded_ad_service.dart
  full_screen_ad_gateway.dart / preloaded_ad_slot.dart   SDK adapter, preload/expiry
lib/shell/presentation/widgets/shell_tab_banner_ad.dart  banner that loads only on the visible tab
lib/features/settings/presentation/widgets/ad_privacy_options_tile.dart
lib/features/settings/presentation/pages/ads_test_page.dart  (debug builds only)
```

Current placements:

| Format        | Where                                                             |
|---------------|-------------------------------------------------------------------|
| Banner        | Last item of Dashboard, Calendar, Statistics content (free users) |
| Interstitial  | **Not placed anywhere yet** — service + policy only               |
| Rewarded      | **Not placed anywhere yet** — service only (no reward invented)   |

Ads are never requested during splash or onboarding (initialization starts in
`MainShell`), never block the UI, and every failure (offline, no fill, no
consent, SDK error) simply means "no ad".

**Banner visibility rule.** A banner exists only while it is actually on
screen: its tab is selected, no other page covers it, and the app is in the
foreground. Otherwise it is disposed and reloads when visible again. This is
required because the ad SDK cannot tell that a Flutter platform view is hidden
and keeps auto-refreshing it. That was observed on a device: before this rule,
hidden banners sent requests behind a full-screen ad. AdMob's periodic
auto-refresh of a *visible* banner is handled as a refresh, not a new ad.

---

## 1. Create an AdMob account

1. Go to <https://admob.google.com> and sign in with the Google account that
   should receive payments.
2. Complete the account + payment profile setup.

## 2. Register Streak Flow

1. AdMob → **Apps → Add app** → Android.
2. "Is the app listed on a supported app store?" — while the app is only in
   closed testing, choose **No**. You link the store listing later (step 12).
3. App name: `Streak Flow`.
4. Copy the **App ID** — it looks like `ca-app-pub-1234567890123456~1234567890`
   (note the **`~`**).
5. Repeat for iOS when you start iOS work (separate App ID).

## 3. Create ad units

AdMob → your app → **Ad units → Add ad unit**. Create three:

| Ad unit              | Format        | Dart define                      |
|----------------------|---------------|----------------------------------|
| Streak Flow Banner   | Banner        | `ADMOB_ANDROID_BANNER_ID`        |
| Streak Flow Interstitial | Interstitial | `ADMOB_ANDROID_INTERSTITIAL_ID` |
| Streak Flow Rewarded | Rewarded      | `ADMOB_ANDROID_REWARDED_ID`      |

Each **ad unit ID** looks like `ca-app-pub-1234567890123456/1234567890`
(note the **`/`**). New ad units can take up to an hour before serving.

## 4. Configure the App ID

**App ID (`~`) ≠ ad unit ID (`/`).** Putting an ad unit ID where the App ID is
expected crashes the app at launch.

| Platform | Where the App ID goes | How |
|---|---|---|
| Android | `AndroidManifest.xml` `com.google.android.gms.ads.APPLICATION_ID` | `--dart-define=ADMOB_ANDROID_APP_ID=ca-app-pub-…~…` (injected by `android/app/build.gradle.kts` as `${admobAppId}`) |
| iOS | `Info.plist` `GADApplicationIdentifier` | Edit `ios/Flutter/AdMob.xcconfig` (`ADMOB_IOS_APP_ID`) |

If no App ID is provided, Google's **sample** App ID is used, which only serves
test ads.

## 5–7. Configure Banner / Interstitial / Rewarded IDs

All values are build-time `--dart-define`s. The easiest way is a JSON file:

```bash
cp config/ads/admob.production.example.json config/ads/admob.production.json
# edit the real values in (this file is gitignored)
```

```json
{
  "ADS_ENV": "production",
  "ADMOB_ANDROID_APP_ID": "ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY",
  "ADMOB_ANDROID_BANNER_ID": "ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ",
  "ADMOB_ANDROID_INTERSTITIAL_ID": "ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ",
  "ADMOB_ANDROID_REWARDED_ID": "ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ",
  "ADMOB_IOS_BANNER_ID": "",
  "ADMOB_IOS_INTERSTITIAL_ID": "",
  "ADMOB_IOS_REWARDED_ID": ""
}
```

## 8. Test ads

`ADS_ENV` decides everything:

| `ADS_ENV`           | Debug / profile build | Release build |
|---------------------|-----------------------|---------------|
| *(not set)*         | Google **test** ads   | **Ads disabled** |
| `test`              | Google test ads       | Google test ads |
| `production`        | **Test ads** (see below) | Real ads (validated) |
| `disabled`          | No ads                | No ads |

Debug/profile builds can't serve real ads by accident: `ADS_ENV=production`
falls back to Google test ads there, with a `[Ads]` log warning, unless you
also pass `--dart-define=ADS_ALLOW_PRODUCTION_IN_DEBUG=true`. Use that flag
only on a device registered as an AdMob test device.

The active environment is printed at startup (`[Ads] Initializing
(environment: test)`) and shown on **Settings → Testing → Ads Test**.

```bash
# Local development — test ads automatically
flutter run

# Closed-testing release build WITH test ads
flutter build appbundle --release --dart-define-from-file=config/ads/admob.test.json

# Closed-testing release build WITHOUT ads (today's behaviour, also the default)
flutter build appbundle --release
```

Debug-build helpers (ignored in release builds):

* **Settings → Testing → Ads Test**: status, consent, "Simulate premium",
  load/show interstitial (with or without policy), rewarded with reward
  counter, privacy options form, a banner.
* `--dart-define=DEV_ENTITLEMENT=premium` — start as a premium user.
* `--dart-define=UMP_DEBUG_GEOGRAPHY=eea` and
  `--dart-define=UMP_TEST_DEVICE_ID=<id>` — force the EEA consent flow. The
  hashed device ID is printed in logcat by the UMP SDK on first run.

If you ever need production IDs on a physical test device, register it as a
**test device** in AdMob → Settings → Test devices first.

## 9. Production IDs

```bash
flutter build appbundle --release --dart-define-from-file=config/ads/admob.production.json
```

**Fail-fast validation:**

* **Android Gradle** — with `ADS_ENV=production`, the build **fails** unless
  `ADMOB_ANDROID_APP_ID` is a real `~` App ID and all three Android ad unit IDs
  are real `/` IDs (Google test publisher `3940256099942544` is rejected).
* **Dart** — if production IDs are missing/invalid at runtime (e.g. an iOS
  build), ads are **disabled**; it never falls back to test IDs.
* A release build without `ADS_ENV` has ads disabled, so test IDs can never
  ship by accident.

### CI/CD variables

Nothing in `.gitlab-ci.yml` or GitHub Actions was changed; both keep building
as today (release = ads disabled). To produce an ad-enabled build in GitLab CI,
add these **CI/CD variables** (AdMob IDs are not secret, but mark them
protected so feature branches cannot build production):

| Variable | Example shape |
|---|---|
| `ADS_ENV` | `production` (or `test`) |
| `ADMOB_ANDROID_APP_ID` | `ca-app-pub-…~…` |
| `ADMOB_ANDROID_BANNER_ID` | `ca-app-pub-…/…` |
| `ADMOB_ANDROID_INTERSTITIAL_ID` | `ca-app-pub-…/…` |
| `ADMOB_ANDROID_REWARDED_ID` | `ca-app-pub-…/…` |
| `ADMOB_IOS_BANNER_ID` / `…_INTERSTITIAL_ID` / `…_REWARDED_ID` | iOS only |

and pass them to the build command, e.g.:

```bash
flutter build appbundle --release \
  --dart-define=ADS_ENV=$ADS_ENV \
  --dart-define=ADMOB_ANDROID_APP_ID=$ADMOB_ANDROID_APP_ID \
  --dart-define=ADMOB_ANDROID_BANNER_ID=$ADMOB_ANDROID_BANNER_ID \
  --dart-define=ADMOB_ANDROID_INTERSTITIAL_ID=$ADMOB_ANDROID_INTERSTITIAL_ID \
  --dart-define=ADMOB_ANDROID_REWARDED_ID=$ADMOB_ANDROID_REWARDED_ID
```

## 10. Consent (UMP)

Implemented per <https://developers.google.com/admob/flutter/privacy>:
`requestConsentInfoUpdate` on every launch → `loadAndShowConsentFormIfRequired`
→ `canRequestAds()` gate → `MobileAds.initialize()`. When UMP reports
`PrivacyOptionsRequirementStatus.required`, **Settings → Legal & Privacy → Ad
Privacy Choices** appears and opens Google's privacy options form.

The app shows **no custom consent UI**. For the form to appear at all you must
create the messages in AdMob:

1. AdMob → **Privacy & messaging**.
2. **European regulations (GDPR)** message → create, select Streak Flow,
   add the privacy policy URL, publish.
3. **US state regulations** message → create and publish (recommended).
4. (iOS later) IDFA explainer message only if you add App Tracking
   Transparency.

Without a published message, UMP reports consent as not required and ads load
normally outside regulated regions.

## 11. app-ads.txt

`app-ads.txt` is a public text file on your developer website that tells ad
buyers your AdMob account is allowed to sell ads in Streak Flow. Without it
AdMob still serves ads, but shows a warning and some buyers bid less or not
at all, so earnings are lower.

How it's checked: AdMob reads the **developer website** from the app's
Google Play listing, then fetches `/app-ads.txt` from the root of that
domain. So it only works once the app is **public** on Play and **linked**
in AdMob (section 12). Do sections 11–13 after the production release is
live.

### Step 1: Check the developer website on Google Play

Play Console → **Grow users → Store presence → Store settings → Store
listing contact details → Website**.

- It must be a domain you control and can upload files to the root of,
  e.g. `https://codesapience.com`.
- AdMob uses the exact host: `https://codesapience.com` and
  `https://www.codesapience.com` are different. Use the one that actually
  serves your site (the other may redirect to it; redirects within the same
  domain are fine).
- A sub-folder site doesn't work: `https://ashishsonu2000.github.io/streakflow/`
  would make AdMob look at `https://ashishsonu2000.github.io/app-ads.txt`
  (the domain root), not the `streakflow` folder.

Changing the website here takes effect without a new app release.

### Step 2: Copy your line from AdMob

AdMob → **Apps → View all apps → app-ads.txt** tab → **How to set up
app-ads.txt** → copy the line. It looks like:

```
google.com, pub-XXXXXXXXXXXXXXXX, DIRECT, f08c47fec0942fa0
```

- `pub-XXXXXXXXXXXXXXXX` is your publisher ID: the 16 digits after
  `ca-app-pub-` in your AdMob app ID.
- Copy the line from AdMob rather than typing it; this repository
  intentionally contains no publisher ID.
- If the file ever lists other ad networks, keep one line per network.

### Step 3: Put the file at the root of the website

Create a plain-text file named exactly `app-ads.txt` containing that line
and upload it so it's served at:

**`https://codesapience.com/app-ads.txt`**

How, depending on the host:

| Host | Where to put it |
|---|---|
| cPanel / Hostinger / shared hosting | File Manager → `public_html/app-ads.txt` |
| WordPress | Upload to the site root by FTP or File Manager, or use a plugin such as "Ads.txt Manager" with its app-ads.txt option |
| GitHub Pages with a custom domain | Commit `app-ads.txt` to the root of the Pages repository (next to `index.html`) |
| Netlify / Vercel / Firebase Hosting | Put it in the folder that gets published (e.g. `public/`) and redeploy |

Requirements: HTTP 200 (no login, no 404 page), plain text (not an HTML page
that shows the text), at the root, not blocked by `robots.txt`.

### Step 4: Check it yourself

```
curl -i https://codesapience.com/app-ads.txt
```

Expect `HTTP/... 200`, a `text/plain` content type, and exactly your
`google.com, pub-…, DIRECT, f08c47fec0942fa0` line. Opening the URL in a
browser should show only that text.

### Step 5: Let AdMob verify it

After the app is linked (section 12): AdMob → **Apps → View all apps →
app-ads.txt** tab → **Check for updates**. Verification can take up to
24 hours, sometimes a few days. The status should end up as **Verified**.
If it says "Not found", re-check steps 1, 3 and 4 (most often the Play
website and the file's domain don't match, or the file isn't at the root).

Checklist:

- [ ] Production release live and public on Google Play
- [ ] App linked to its Play listing in AdMob (section 12)
- [ ] Play Console website = the domain that will host the file
- [ ] Line copied from AdMob → app-ads.txt tab
- [ ] `https://<website>/app-ads.txt` returns 200, plain text, that line
- [ ] AdMob → app-ads.txt → Check for updates → **Verified**

## Production configuration status

The repository contains no real IDs; they live in the gitignored
`config/ads/admob.production.json`.

| Value | Where | State (14 Nov 2026) |
|---|---|---|
| `ADMOB_ANDROID_APP_ID` (`~`) | Gradle → AndroidManifest | Real ID in `admob.production.json`; checked in the build 28 bundle |
| `ADMOB_ANDROID_BANNER_ID` / `_INTERSTITIAL_ID` / `_REWARDED_ID` (`/`) | dart-define | Real IDs in `admob.production.json` |
| `ADMOB_IOS_APP_ID` (`~`) | `ios/Flutter/AdMob.xcconfig` | Placeholder: Google sample app ID |
| `ADMOB_IOS_*_ID` (`/`) | dart-define | Empty (iOS not released) |
| app-ads.txt | developer website | Live at `https://codesapience.com/app-ads.txt` (HTTP 200, `text/plain`, correct publisher line; checked 14 Nov 2026). Still to do: confirm the Play website is `https://codesapience.com`, then AdMob verification after linking (section 11, steps 1 and 5) |
| Play store linking | AdMob | To do after launch (section 12) |

Release builds must use
`flutter build appbundle --release --dart-define-from-file=config/ads/admob.production.json`;
without it, release builds have ads disabled.

## 12. Google Play app linking

Only possible once Streak Flow is public on Google Play (production, live
for everyone; a closed test isn't enough).

AdMob → **Apps → View all apps → Streak Flow → App settings → App store
details → Add** → search `com.codesapience.streakflow` (or "StreakFlow") →
select the Google Play result → **Add**.

If search doesn't find it yet, the listing may take a few hours after the
release goes live; try again later.

## 13. AdMob app readiness

After linking, AdMob reviews the app ("app readiness"); until it's
approved, ads serve in limited numbers. Check AdMob → **Apps → View all
apps → Status**:

- **Ready**: ads serve normally.
- **Getting ready / Requires review**: wait; usually a few days.
- **Limited ad serving**: open the app for the reason (unlinked store,
  policy issue, invalid traffic check). A missing app-ads.txt is a warning,
  not a blocker, but fix it anyway (section 11).

Don't tap your own ads in the production app to test them; use a device
registered as an AdMob test device, or debug builds (test ads).

## 14. Troubleshooting

| Symptom | Likely cause |
|---|---|
| App crashes at launch: "Missing application ID" / "invalid application ID" | App ID missing, or an ad unit ID (`/`) was used instead of the App ID (`~`) |
| Gradle: `ADS_ENV=production but AdMob configuration is invalid` | Working as intended — fill in real IDs |
| No banner in a release build | `ADS_ENV` not set (ads disabled by default in release) |
| No banner, logcat `[Ads] … code 3` (no fill) | Normal for new ad units / new apps; wait, or use test ads |
| No ads at all in EEA | Consent not given, or no GDPR message published in AdMob |
| Ad privacy choices tile missing | Not required for this user/region (expected) |
| Premium user still sees ads | Should not happen: check `entitlementProvider` state on the Ads Test page |

All ad logs are prefixed `[Ads]` and printed only in debug builds
(`AppLogger`). No personal data or advertising IDs are logged.

## 15. Common mistakes

* Testing with production ad units (invalid traffic). Use test ads.
* Asking testers or friends to click ads.
* Swapping App ID and ad unit ID.
* Releasing without updating the **Privacy Policy** (the in-app policy and
  `codesapience.com` policy must disclose AdMob / advertising data).
* Forgetting the Play Console **Ads**, **Advertising ID** and **Data safety**
  declarations (the SDK adds the `AD_ID` permission).
* Showing interstitials after habit completion, on navigation, or at launch.
* Granting a rewarded benefit before `onUserEarnedReward`.

## 16. Disable ads temporarily

* Build without `ADS_ENV` (release) or with `--dart-define=ADS_ENV=disabled`.
  The SDK is still linked but never initialized and never requests ads.
* Remote/kill-switch control is not implemented; it would require a remote
  config service.

---

## Adding a placement later

**Interstitial** (only at a natural break, e.g. after closing a review screen):

```dart
final ads = ref.read(interstitialAdServiceProvider);
ads.recordMeaningfulAction();   // e.g. user finished reviewing statistics
unawaited(ads.preload());       // well before the break
// …at the break:
await ads.showIfEligible();     // obeys InterstitialPolicy; never throws
```

Default policy (`InterstitialPolicy`): 3 min launch grace, 5 min cooldown,
6 meaningful actions, max 2 per session, never for premium.

**Rewarded** (user taps an explicit "Watch an ad to …" button):

```dart
final rewarded = ref.read(rewardedAdServiceProvider);
final result = await rewarded.show(onReward: (_) => grantBenefit());
if (result == RewardedAdResult.skippedPremium) grantBenefit(); // premium: no ad
```

**Premium** — when billing is added, only `EntitlementNotifier.build()` (and a
verified purchase listener) changes; ads react automatically.
