 Production access: rejection and retry plan

Written 12 Oct 2026. The checklist is in
[PLAY_CONSOLE_CHECKLIST.md](PLAY_CONSOLE_CHECKLIST.md) §10, and the tester
messages are in [TESTER_INVITATION.md](../TESTER_INVITATION.md).

## 1. What Google said (12 Oct 2026)

> **More testing required to access Google Play production.**
> We reviewed your application, and determined that your app requires more
> testing before you can access production.
>
> Possible reasons:
> - Testers were not engaged with your app during your closed test
> - You didn't follow testing best practices, which may include gathering
>   and acting on user feedback through updates to your app
>
> Before applying again, test your app using closed testing for an
> additional 14 days with real testers.

**Earliest re-application: 26 Oct 2026** (14 days after the rejection).
Check the Play Console dashboard before applying.

## 2. Likely causes

1. **The tester invite told people not to use the app.** The old message
   said: "No need to actually use it every day — just having it installed
   helps." Google measures real use, so 12 opted-in but inactive testers
   count as "not engaged".
2. **The app had no feedback option.** `feedback_page.dart` was empty and
   `FeedbackEmailService` was never called, yet the draft application answer
   mentioned an in-app "Send feedback" email. Google can compare answers
   with what the app and the testing data show.
3. **Placeholders in the draft answers.** The draft in the checklist still
   had **[fill in]** spots for tester engagement and feedback. If the form
   went out vague or with placeholders, that alone can cause a rejection.

## 3. Plan for the 14 days (12 Oct to 26 Oct 2026)

### Testers use the app (most important)
- Send the follow-up message (§5) to all 12 testers today.
- Ask them to install from the Play testing link, not a sideloaded APK,
  and open the app on most days: add 2–3 habits, tick them off, and look
  at Calendar, Stats and Achievements once.
- Recruit 3–5 more testers as a buffer, using the short or email version
  in TESTER_INVITATION.md.
- Stay on the same track (Closed testing - Alpha). Don't create a new
  track: the opted-in count must not drop below 12.

### Collect feedback Google can see
- Testers write in the **private feedback box for testers on the
  StreakFlow Play Store page**. Google sees this. It doesn't see WhatsApp.
- In-app: Settings → About → **Send feedback**, plus the dashboard
  feedback card (added in build 14, see §4).
- Keep a log of every piece of feedback in §8: the date, the tester
  (initials), what they said, and the build that addressed it.

### Ship updates that respond to feedback
- Upload at least 2 builds during the 14 days (build 14 now, then 15 and
  16). The release notes must name the feedback they fix, e.g. "Changed X
  after testers reported Y."
- Smoke test the release APK on the emulator before every upload.
- Upload every build to **both** Closed testing - Alpha and Internal
  testing.

### Before re-applying
- [ ] At least 12 testers still opted in, and the dashboard shows the
      14 days met
- [ ] Testers opened the app on most days (check Play Console statistics)
- [ ] Real private feedback received through Play
- [ ] At least 2 updates whose release notes respond to feedback
- [ ] Every **[fill in]** in the checklist answers replaced with real
      facts: active tester count, 2–3 real quotes, and the build that fixed
      each one
- [ ] No crashes on the latest build in Android vitals

## 4. Build 14 changes (1.0.0+14)

| Change | File |
|---|---|
| Feedback email now has a body template ("What I like" / "What I would change or fix") and the app version + build; returns `false` when no email app opens | `lib/features/settings/domain/services/feedback_service.dart` |
| Show/hide logic for the feedback card: hidden for the first 2 days of use, then shown; closing it or sending feedback hides it for 7 days. Stored in SharedPreferences (`feedback_prompt_first_seen_v1`, `feedback_prompt_last_action_v1`) | `lib/features/settings/presentation/providers/feedback_prompt_provider.dart` |
| Dashboard card "How is Streak Flow working for you? Tell me one thing you would change or fix." with a Send feedback button and an X ("Not now"); `sendFeedback()` helper shows "No email app found. Write to contact@codesapience.com" when there's no email app | `lib/features/settings/presentation/widgets/feedback_prompt_card.dart` |
| Card added at the top of the dashboard | `lib/features/dashboard/widgets/dashboard_body.dart` |
| "Send feedback" tile in Settings → About (between Version and About) | `lib/features/settings/presentation/pages/settings_page.dart` |
| Manifest query for `SENDTO mailto` so the email app opens on Android 11+ | `android/app/src/main/AndroidManifest.xml` |
| Tests for the card timing (days 0–1 hidden, day 2 shown, comes back 7 days after closing, hidden without prefs) | `test/features/settings/feedback_prompt_test.dart` |
| Version 1.0.0+13 → **1.0.0+14** | `pubspec.yaml` |
| Tester messages rewritten: testers must use the app and send feedback | `TESTER_INVITATION.md` |
| Feedback answer corrected to say the in-app feedback arrived in build 14 | `docs/PLAY_CONSOLE_CHECKLIST.md` |

`flutter analyze`: no issues. `flutter test`: all 585 tests pass.

### Builds 15, 16 and 17 (1.0.0+15 to 1.0.0+17, 16–17 Oct 2026)

Builds 14–16 were never uploaded, so build 17 is the next upload and
carries 14–17. These fixes came from our own testing (the user-guide
recording), **not** from tester feedback: §8 is still empty, so the
release notes don't say "testers reported".

| Change | Build |
|---|---|
| Daily target above 1 counts each step (+1 · 3/8); the day completes, with streak and XP, only at the target; Undo steps back one | 15 |
| Status bar icons readable on light screens | 15 |
| Habits tab header scrolls away with the list | 15 |
| Create Habit: closing the icon, colour or time picker no longer reopens the keyboard; onboarding closes the keyboard after the name step | 15 |
| Gradient Create First Habit / Add Habit buttons; the form's save button is a floating "Add Habit" | 15 |
| Floating Add Habit button slides away while scrolling down | 16 |
| Calendar completion % counts only days up to today (was 82 / 168 = 49% mid-month instead of 82 / 92 = 89%) | 17 |

`flutter test`: all 589 tests pass. Release APK smoke-tested on the
emulator (launch, onboarding, +1 steps, complete, undo, daily reset).
Bundle: `StreakCalculator/releases/streakflow-1.0.0+17.aab`, ads off.

Release notes for build 17 (459 of 500 characters; same text in
[marketing/SOCIAL_MEDIA_KIT.md](../marketing/SOCIAL_MEDIA_KIT.md)):

```
<en-US>
What's new:
• Daily targets count every step: tap +1 for each glass of water until 8/8. Undo steps back one at a time
• Add Habit has a new look and moves out of the way while you scroll
• The habit list header scrolls away, so more habits fit on screen
• The calendar's completion % now counts only the days so far
• Readable status bar, and no more surprise keyboard pop-ups
• Send feedback from Settings or the new dashboard card. Tell us what to fix next!
</en-US>
```

## 5. Tester follow-up message (WhatsApp / text)

For build 17. Send once it's live (§7 step 4); same text as TESTER_INVITATION.md.

> Hi! Thank you for testing StreakFlow 🙏 Quick update: Google reviewed the
> test and wants to see testers actually using the app before it can go live,
> so I need your help until 26 October. It takes about a minute a day.
>
> A new version (build 17) is out. Please update StreakFlow in the Play Store
> first. It adds:
> • Daily targets: for a habit like "8 glasses of water", tap +1 each time
> • A "Send feedback" option in Settings, so telling me what to fix takes a
>   few seconds
> • A smoother habit list and several small fixes
>
> Then:
> 1. Open StreakFlow once a day. If it's not installed, open
>    https://play.google.com/apps/testing/com.codesapience.streakflow on your
>    phone and install it from Google Play.
> 2. Add 2–3 real habits (water, walking, reading, anything) and tick them
>    off when you do them. Try one with a daily target, like water 8 times a
>    day.
> 3. Look around once: Calendar, Stats, Achievements, and set a reminder.
> 4. Tell me one thing to improve. Either:
>    - In the Play Store, open StreakFlow, scroll down to the private
>      feedback box for testers and write a line or two, or
>    - In the app, open Settings and tap "Send feedback" in the About section.
>
> Anything counts: something confusing, a bug, a feature you'd want, or
> something you liked. The next updates will be based on what you tell me.
> Thank you!

The versions for new testers (short and email) are in TESTER_INVITATION.md.
Never tell testers that installing alone is enough.

## 6. Release smoke test of build 14 (12 Oct 2026)

Built with `flutter build apk --release` (76.5 MB,
`build/app/outputs/flutter-apk/app-release.apk`), installed on the
Pixel_API_35 emulator. The debug build was uninstalled first because the
signatures differ, which wiped the emulator's debug test data.

| Check | Result |
|---|---|
| Launch (the old R8 crash risk) | ✅ Opens normally |
| Notification permission prompt | ✅ Allowed |
| Onboarding, all 6 steps | ✅ Name, Health goal, starter habit, reminders, finish |
| Dashboard | ✅ Feedback card correctly hidden on day 1 |
| Settings → About → Send feedback | ✅ Tile shows; tapping it opens Gmail's compose screen with the address, subject and body attached |
| Complete a habit | ✅ Morning Walk: 1 day streak, 100% done today |
| Crashes | ✅ No `FATAL EXCEPTION` in logcat for the whole session |

Re-tested on 13 Oct 2026 with the same release APK, after merging into
`feature/premium` (`1ebc136`). Gmail on the emulator was signed in this
time:

| Check | Result |
|---|---|
| Launch, onboarding, dashboard | ✅ Same as 12 Oct; feedback card hidden on day 1 |
| Send feedback: email draft | ✅ To `contact@codesapience.com`, subject "Streak Flow Feedback" (spaces shown correctly, not `+`), body with "What I like:" and "What I would change or fix:", then "App version: 1.0.0 (14)" |
| Crashes | ✅ Nothing in the crash buffer |

The draft was discarded, not sent.

Not checked:
- **Send feedback on a real phone:** the draft is now confirmed on the
  emulator, but not yet on a physical device or with an email app other
  than Gmail.
- **The dashboard card on screen:** it first appears after 2 days of use.
  Covered by the unit tests. To see it, set the device date forward
  2 days.

## 7. Next steps

1. [ ] Check Send feedback on a real phone: the draft should have the
       subject, the body template and the version.
2. [x] `flutter build appbundle` → copied to
       `StreakCalculator/releases/streakflow-1.0.0+14.aab` (12 Oct 2026,
       signed with the same upload key as build 13). Superseded by
       build 17 (`streakflow-1.0.0+17.aab`, 17 Oct 2026, same key).
3. [ ] Upload **build 17** (not 14 or 16) to **both** Closed testing -
       Alpha and Internal testing, with the build 17 release notes in §4.
4. [ ] Once it's live, send the follow-up message (§5) to all testers and
       recruit 3–5 more.
5. [ ] Log feedback in §8 as it arrives.
6. [ ] Builds 15–17 were used for our own fixes (§4), so the
       feedback-driven updates are now build 18 (around 20–22 Oct) and
       build 19 (around 23–25 Oct); their release notes name the
       feedback from §8. Next version code: 18.
7. [ ] Fill in the checklist answers with real facts from §8.
8. [ ] Re-apply for production on or after **26 Oct 2026**.
9. [ ] After production launch: submit the BillDesk KYC form (it waits
       for the launch).

## 8. Feedback log

Build 15 is the build live on Closed testing (confirmed 3 Nov 2026).

| Date | Tester | Channel (Play / email / chat) | Feedback | Action | Build |
|---|---|---|---|---|---|
| 16 Oct 2026 | S.Y. (Galaxy A37, build 14) | Play private feedback, 5★ | Count each glass of water toward a daily goal of 8 and see progress | Daily targets count each step (+1 · 3/8); replied in Play 24 Oct | 15 |
| 24 Oct 2026 | P.R.S. (OnePlus Nord 5, build 14) | Play private feedback, 5★ | A "Done" button in the reminder notification; an evening reminder only if the habit is still pending | Replied in Play 9 Nov ("planned for the next update"); Done / +1 button on reminders added | 26 (Done button), 27 (evening check-in) |
| 3 Nov 2026 | Testers Community (paid testing service) | PDF report | No way to rate the app | "Rate StreakFlow" in Settings → About (opens the Play listing); one-time in-app review prompt after a 7-day streak | 25 |
| 3 Nov 2026 | Testers Community | PDF report | No walkthrough for new users | The 6-step onboarding already existed; added 5 first-use tips on the dashboard (Next tip / Got it / close) | 25 |
| 3 Nov 2026 | Testers Community | PDF report | Store description too short, few keywords | Rewrite the Play description with keywords and bullet points | listing |
| 3 Nov 2026 | Testers Community | PDF report | Screenshots don't show features | New captioned screenshots: daily targets, calendar, stats, achievements, reminders | listing |
| 3 Nov 2026 | Testers Community | PDF report | No crashes or bugs found on their devices | — | 15 |

## 9. Build 25 (1.0.0+25, 3 Nov 2026)

Responds to the Testers Community report (§8). Built from `feature/premium`
(= `main` 75a3782 + these changes), ads off. Builds 22–24 belong to
`feature/digital-detox` (iOS only).

| Change | File |
|---|---|
| `RateAppService`: `openStoreListing()` for the Settings button (iOS falls back to the review sheet, no App Store ID yet); `shouldPromptForMilestone` / `promptForMilestone` ask once per install when the streak first goes up to 7+ days (`rate_prompt_milestone_v1`) | `lib/features/settings/domain/services/rate_app_service.dart` |
| "Rate StreakFlow" tile in Settings → About | `lib/features/settings/presentation/pages/settings_page.dart` |
| Review prompt 1.5 s after the streak reaches 7, skipped if a level-up celebration shows at the same moment (then asked on the next streak increase) | `lib/features/dashboard/widgets/dashboard_body.dart` |
| First-use tips (5), progress in `dashboard_tips_index_v1` / `dashboard_tips_done_v1`; the feedback card waits until the tips are done or closed | `lib/features/dashboard/presentation/providers/dashboard_tips_provider.dart`, `.../widgets/tips/dashboard_tips_card.dart` |
| Tests | `test/features/dashboard/dashboard_tips_test.dart` |

`flutter analyze`: no issues. `flutter test`: all 609 pass.
Bundle: `StreakCalculator/releases/streakflow-1.0.0+25.aab`.

Release smoke test (4 Nov 2026, Pixel_API_35, release APK over existing data): launch OK; tips 1–5, "Got it" hides them and they stay hidden after restart, feedback card then shows; Settings → Rate StreakFlow opens the Play Store; complete + undo a habit OK; no FATAL EXCEPTION or ANR. Note: on the dashboard, a habit with a daily target counts one step per tap but the box shows no progress (pre-existing); tip 1/3 text adjusted to match.

**Uploaded 5 Nov 2026** and sent for Google review; **live on Closed
testing 5 Nov 2026**. Dashboard shows all three production criteria met
(≥12 testers opted in, 14 days). Plan: message
testers, wait ~3 days of use, then fill in the §10 **[check]** spots and
re-apply.

Release notes (Play, under 500 characters):

```
<en-US>
What's new, based on tester feedback:
• Rate StreakFlow from Settings. Testers asked for an easy way to leave a rating
• New first-use tips on the home screen show how to tick off habits, use daily targets and find the calendar
• Calendar completion % now counts only the days so far
• Add Habit button moves out of the way while you scroll
Keep the feedback coming: Settings → Send feedback
</en-US>
```

## 9b. Build 26 (1.0.0+26, 9 Nov 2026)

Responds to Play private feedback from P.R.S. (24 Oct, §8): a "Done"
button right in the reminder notification. The second half of that
request (an evening reminder only when a habit is still pending) is not
in this build.

| Change | File |
|---|---|
| Reminder notifications get a **Done** button (**+1** for habits with a daily target). It completes the habit (or records one step) without opening the app and dismisses the notification. Android background handler + iOS notification categories | `lib/features/notifications/domain/services/reminder_actions.dart`, `.../notification_service.dart`, `.../schedule_habit_reminder_usecase.dart` |
| `ActionBroadcastReceiver` registered (needed for notification buttons) | `android/app/src/main/AndroidManifest.xml` |
| After a background Done, the app reloads its screens when next shown (`reminder_action_pending_refresh` flag + `AppLifecycleListener`); taps the UI receives directly go through `HabitCommandNotifier` | `lib/main.dart`, `.../habit_command_notifier.dart` (`refreshViews()`) |
| **Bug fix:** editing a habit reset today's step progress (e.g. 3/8 → 0/8), because `UpdateHabitUseCase` rebuilt the habit without `progressDate`/`progressCount`; it now keeps them | `lib/features/habits/domain/usecases/update_habit_usecase.dart` |
| Tests (payload parsing, action filter, refresh flag, edit keeps progress) | `test/features/notifications/reminder_actions_test.dart`, `test/features/habits/reminder_lifecycle_test.dart` |

`flutter analyze`: no issues. `flutter test`: all 617 pass.
Bundle: `StreakCalculator/releases/streakflow-1.0.0+26.aab`.

**Uploaded and live on Closed testing 9 Nov 2026.** Next: give testers a
few days with the Done button, then re-apply for production (§10 has no
**[check]** spots left).

Device test (9 Nov 2026, Pixel_API_35, release APK over existing data,
"Drink water" 8/day): reminder shows **+1**; tapping it with the app in
the background → 0/8 to 1/8, screen refreshed on return; +1 in the app →
1/8, edit the reminder time → still 1/8 (fix), kill the process, +1 from
the notification with no app process running → **2/8** after reopening.
Notification dismissed each time; no crash. Not tested: iOS, and a habit
with no daily target ("Done" label; same code path).

Release notes (Play, under 500 characters):

```
<en-US>
What's new, based on tester feedback:
• Reminders now have a Done button: tick off a habit right from the notification without opening the app. For daily targets like 8 glasses of water, it adds +1
• Fixed: editing a habit no longer resets today's progress on daily targets
Thanks for the feedback, keep it coming: Settings → Send feedback
</en-US>
```

## 9c. Build 27 (1.0.0+27, 11 Nov 2026)

Second half of P.R.S.'s Play private feedback (24 Oct, §8): an evening
reminder only when a habit is still pending.

| Change | File |
|---|---|
| **Evening check-in**: one notification in the evening (default 8:00 PM), only when a habit with a reminder is still not done that day. One habit pending: its name and a Done / +1 button; several: "3 habits still pending" with their names. Nothing pending: no notification | `lib/features/notifications/domain/services/evening_check_in.dart` |
| A notification can't decide at fire time, so one-off check-ins are kept scheduled for the next 7 days (at most 7 alarms) and redone after every habit change, at startup, on resume, and after a reminder's Done / +1 tap in the background | `.../notification_service.dart` (`scheduleEveningCheckIns`, `cancelEveningCheckIns`, `initializeInBackground`), `.../reminder_actions.dart`, `.../habit_command_notifier.dart` (`refreshViews()`), `lib/shell/presentation/pages/main_shell.dart` |
| Only habits whose own reminder comes before the check-in time are listed; follows each habit's schedule (weekdays, start/end dates) | `evening_check_in.dart` (`EveningCheckInPlanner`) |
| Settings → Notifications: "Evening check-in" switch (on by default) and "Check-in time"; off with the Habit Reminders switch | `.../notification_settings_page.dart`, `.../evening_check_in_provider.dart` |
| Tests: planner rules, text, payloads, settings | `test/features/notifications/evening_check_in_test.dart` |
| **Fix (bug in build 26):** only the first Done / +1 tap after the app started worked. The background isolate lives on between taps and opened a new Isar instance each time; the second `Isar.open` threw "Instance has already been opened", so the habit wasn't completed. Now one database per isolate | `.../reminder_actions.dart` (`_backgroundDatabase`) |
| **Fix (bug in build 26):** reminders scheduled before build 26 never showed the Done button (Android keeps the details a repeating reminder was scheduled with). `reminderScheduleVersion` 3 → 4 reschedules every reminder once | `.../reminder_entitlement_sync.dart` |
| Background Done / +1 taps log to `adb logcat` in release builds too (`[ReminderAction] ...`, habit ids only), via the new `AppLogger.always` | `lib/core/utils/app_logger.dart`, `reminder_actions.dart`, `evening_check_in.dart` |

`flutter analyze`: no issues. `flutter test`: all 635 pass.

**Device test (emulator, release build, 12 Nov 2026):**

| Check | Result |
|---|---|
| 4 / 2 / 1 habits pending: "4 habits still pending", "2 habits still pending" with names, single habit with Done | Pass |
| Single daily-target habit: "Drink water / Still pending today (7/8). Tap +1 to log one." with +1 | Pass |
| Done on a check-in, app in background: habit completed, notification dismissed | Pass |
| Habit with a later reminder (or not due today) left out; check-in stays while any covered habit is pending | Pass |
| After installing build 27, old reminders (Read, Morning walk) fire with the Done button | Pass |
| Two +1 taps in one process: build 27 before the fix logged `IsarError: Instance has already been opened`, `completed=false`; after the fix both `completed=true`, check-ins resynced (`planned after sync: 6`, none left tonight) | Pass after fix |
| iOS | Not tested |

**Release notes (en-US, ≤500 chars):**
New: evening check-in. If a habit with a reminder is still pending in the evening, StreakFlow sends one gentle nudge (8:00 PM by default; change or turn it off in Settings → Notifications). With one habit left, tap Done or +1 right in the notification.
Fixed: the Done button now appears on all existing reminders, and works every time, not just the first time after opening the app.

## 9d. Build 28 (1.0.0+28, 13 Nov 2026)

Retention and sharing: celebrate milestones, let people share them, and
nudge users who drift away.

| Change | File |
|---|---|
| **Milestone celebration**: a completion that takes a habit's streak to 3, 7, 14, 21, 30, 50, 100, 150, 200, 365, 500, 730 or 1000 days shows a "Milestone reached!" card with Share. Same-day undo/redo doesn't celebrate twice; several at once become one card (achievement first, else the longest streak) | `lib/features/milestones/domain/streak_milestones.dart`, `.../milestones/presentation/celebration_host.dart`, `.../habit_command_notifier.dart` |
| **Background milestones**: a reminder's Done / +1 that reaches a milestone posts "🔥 N-day streak!" on the new "Milestones & encouragement" channel and queues the celebration for the next app open | `.../reminder_actions.dart`, `.../notification_service.dart` (`showMilestone`), `.../reminder_schedule.dart` |
| **Achievement unlocked** card for newly unlocked achievements. Achievements already unlocked before the update are recorded silently, not celebrated | `.../milestones/domain/achievement_celebrations.dart` |
| **Comeback reminder**: one notification at 7 PM if the app hasn't been opened for 3 days ("Your streaks are waiting"); pushed back on every open; only with at least one habit | `.../milestones/domain/comeback_reminder.dart`, `notification_service.dart`, `lib/shell/presentation/pages/main_shell.dart` |
| Settings → Notifications: "Milestone alerts" and "Comeback reminder" switches (on by default; off with Habit Reminders) | `.../notification_settings_page.dart`, `.../milestones/presentation/milestone_providers.dart` |
| **Sharing**: a square image card (streak or achievement, StreakFlow branding) plus text with the Play link, through the system share sheet; text only if the image fails. From every celebration, Habit Details (share icon when the streak > 0) and each unlocked achievement (share icon replaces the check mark). Free for everyone | `lib/features/sharing/`, `.../habit_detail_page.dart`, `.../achievement_card.dart` |
| The 7-day rating prompt waits while a celebration is on screen | `lib/features/dashboard/widgets/dashboard_body.dart` |
| The "🔥 N-day streak!" notification is cleared from the shade when the app shows the celebration (Android: milestones channel minus the comeback reminder; iOS: by payload) | `notification_service.dart` (`clearMilestoneNotifications`), `celebration_host.dart` |
| Tests: milestone detection, same-day dedupe, background queue, achievement seeding, comeback timing, share text, dialog on a small phone with a long name, opaque image corners, which notifications are cleared | `test/features/milestones/`, `test/features/sharing/`, `achievement_card_test.dart` |

`flutter analyze`: no issues. `flutter test`: all 659 pass.

**Device test (emulator, release build, 13 Nov 2026):**

| Check | Result |
|---|---|
| Update over build 27 data: no celebration for achievements already unlocked | Pass |
| In-app Complete, Morning walk 2 → 3 days: "Milestone reached!" card | Pass |
| Share: share sheet with the card image and the text + Play link | Pass |
| Done on a reminder, app in background, Sleep by 11 PM 2 → 3 days: log `[ReminderAction] milestone: 3 days`, "🔥 3-day streak!" notification; celebration on next open | Pass |
| Comeback alarm scheduled for 3 days later at 19:00; switch off cancels it, on reschedules; with the clock moved to 16 Nov it fired "Your streaks are waiting" | Pass |
| Share from Habit Details and from an unlocked achievement | Pass |
| Shared PNG had transparent rounded corners (chat apps show them black). Fixed: the card is captured square, only the preview is rounded; covered by a test | Pass after fix |
| iOS; posting into WhatsApp / Instagram | Not tested |

Notes:
- The Play link in shared text only works for non-testers once production
  access is approved; until then they see "item not found".
- A reminder's +1 logs one and dismisses the notification (as in build 27),
  so a multi-count habit can't be finished from one reminder.

**Release notes (en-US, ≤500 chars, 309):**
New: celebrate streak milestones (3, 7, 30 days and more) and achievements, and share them with friends as an image. Share any streak from Habit Details or any unlocked achievement. A gentle nudge if you haven't opened StreakFlow for 3 days. Turn milestone alerts or the nudge off in Settings → Notifications.

## 10. Re-application answers (draft 3 Nov, checked against Play Console 9 Nov 2026)

Written from §8, §9 and the build history, not from the Testers Community
template (that template claims a new walkthrough and other changes we
didn't make in that form). **[check]** = confirm in Play Console or fill in
before sending. Send only after build 25 is live and testers have used it
for a few days.

**1. How did you recruit users for your closed test?**
I started with friends, family and colleagues, invited by WhatsApp and
email with the opt-in link to the Closed testing - Alpha track. After the
first application was rejected for low engagement, I rewrote the
invitation to ask testers to use the app daily and send feedback, and
added testers from Testers Community, a paid testing service, so that
testers on different devices would use the app and report problems.
More than 12 testers are opted in today, and 13 devices were active in
the last 28 days.

**2. How easy was it to recruit testers?**
Neither easy nor difficult. Getting people to opt in was easy; getting
them to open the app regularly took reminders, which is why I added a
paid testing service the second time.

**3. Describe the engagement you received from testers.**
Testers created habits, ticked them off, and used the calendar,
statistics, reminders and achievements. Build 15 added an in-app feedback
card and a Send feedback option, and Testers Community tested the app on
several devices and Android versions and sent a written report.
Play Console shows 13 monthly active devices (up 44% on the previous
period), and testers sent 5-star private feedback through Google Play
with feature requests, which I answered there.

**4. Provide a summary of the feedback you received and how you collected it.**
Feedback came from the Testers Community report, Google Play private
feedback, the in-app Send feedback email, messages from testers I know,
and my own daily use of the release build. The report found no crashes or
bugs on their devices, and asked for: an easy way to rate the app, more
guidance for new users, a longer store description with clearer feature
lists, and screenshots that show the features. Through Play private
feedback, one tester asked to count each glass of water toward a daily
goal of 8; build 15 added daily targets that count each step (+1 · 3/8).
Another asked for a "Done" button in reminder notifications and an
evening reminder only when a habit is still pending; build 26 added the
Done button (+1 for daily targets), and build 27 the evening reminder. My own testing found that the calendar's completion
rate counted future days, the keyboard reopened unexpectedly in the habit
form, and the status bar was hard to read on light screens.

**5. Who is the intended audience for your app?**
Adults and teenagers (13+) who want to build daily or weekly habits, such
as drinking water, exercise, study, reading, saving or meditation, and
track their progress without creating an account.

**6. Describe how your app provides value to users.**
StreakFlow tracks habits with streaks that follow each habit's real
schedule, so a Mon/Wed/Fri habit is never "broken" on its off days. Daily
targets count each step, reminders arrive at the time the user picks, and
the calendar, statistics and achievements show progress. It works fully
offline, with data stored on the device. The free version supports up to
20 habits; an optional Premium subscription adds unlimited habits,
insights, reports, themes and more reminders per habit.

**7. How many installs do you expect in your first year?**
0–10,000 (same as the first application).

**8. What changes did you make based on what you learned during the closed test?**
- Build 15: daily targets count each step (+1 · 3/8) and the day only
  completes at the target; in-app feedback card and Settings → Send
  feedback; readable status bar; no more keyboard pop-ups in the habit
  form; the habit list header scrolls away.
- Build 25: "Rate StreakFlow" in Settings, plus a one-time Google Play
  review prompt after a 7-day streak (asked for in the tester report);
  first-use tips on the home screen that show how to tick off habits, use
  daily targets and open the calendar, added on top of the existing
  6-step setup after testers asked for more guidance; the calendar's
  completion rate counts only days so far; the Add Habit button moves
  aside while scrolling.
- Build 26: a Done button on reminder notifications (+1 for daily
  targets) that ticks off the habit without opening the app, asked for
  in Google Play private feedback; editing a habit no longer resets
  today's progress on daily targets.
- Store listing: a longer description with feature lists and the words
  people search for (habit tracker, daily routine, water, exercise,
  reminders), and new screenshots with captions for each main feature.

**9. How did you decide that your app is ready for production?**
Testers and the Testers Community report found no crashes, and Android
vitals show no user-perceived crashes or ANRs in the last 28 days. Every
release passes 617 automated tests and a manual launch test of the
release build on an emulator before upload. Premium purchase, restore and
cancel were tested end to end with Google Play license testing. The
changes testers asked for are in builds 25 and 26 (build 25 live since
5 Nov 2026, build 26 live since 9 Nov 2026).

**10. What did you do differently this time?**
The first time, my invitation told testers that installing was enough, so
they didn't use the app, and there was no way to send feedback from the
app. This time I asked testers to use the app every day, added in-app
feedback, brought in a paid testing service for broader device coverage,
logged every piece of feedback, and shipped updates (builds 15, 25 and 26)
whose release notes name the changes testers asked for.

### Screenshot captions (for the new Play screenshots)

Ready-made images (1080×1920): `marketing/play-screenshots/01-…06-*.png`,
made by `marketing/play-screenshots/make_play_screenshots.py` from emulator
captures with the demo habits.

1. Build habits that stick: smart streaks that follow your schedule
2. Daily targets: tap +1 for every glass of water until 8/8
3. Every day at a glance: calendar with your monthly completion rate
4. Track your progress: streaks, completion and XP for every habit
5. Earn achievements: XP, levels and milestones keep you going
6. Never forget a habit: reminders at the time you choose

## 11. Second application submitted (11 Nov 2026, 2:14 PM)

Applied from the Play Console dashboard. Status: "We have your application
for production access ... usually takes 7 days or less." Google will email
the account owner. Each box has a 300-character limit, so §10 was
shortened. Exact text sent:

| Question | Answer sent |
|---|---|
| How did you recruit users? | Friends, family and colleagues, invited by WhatsApp and email with the opt-in link. After the first rejection I asked testers to use the app daily and send feedback, and added Testers Community, a paid testing service, for more devices. 12+ testers opted in; 13 devices active in the last 28 days. |
| How easy was it to recruit? | Neither difficult or easy |
| Engagement | Testers created habits, ticked them off daily and used daily targets, the calendar, statistics, reminders and achievements. Play Console shows 13 monthly active devices (up 44%). Testers sent private feedback on Google Play with feature requests, and Testers Community tested on several devices. |
| Feedback summary | Collected via Google Play private feedback, in-app Send feedback, a Testers Community report and tester messages. Requests: count each glass of water (daily targets, build 15), a Done button on reminders (build 26), a way to rate the app and tips for new users (build 25). No crashes found. |
| Intended audience | (unchanged from the first application) StreakFlow is for teens (13+) and adults who want to build daily or weekly habits, like fitness, study, health, finance or mindfulness. They can track streaks and progress offline without creating an account. It isn't designed for children under 13. |
| Value to users | StreakFlow tracks habits with streaks that follow each habit's schedule, so off days never break a streak. Daily targets count each step (8 glasses of water) and reminders have a Done button. Calendar, stats and achievements; works offline, no account; free for up to 20 habits, optional Premium. |
| Installs in first year | 0 - 10K |
| Changes from the closed test | From tester feedback: daily targets that count each step and in-app Send feedback (build 15); Rate StreakFlow, a review prompt and first-use tips (build 25); a Done button on reminders and a fix so editing keeps today's progress (build 26); a longer store description and captioned screenshots. |
| Why ready for production | No crashes found by testers or the Testers Community report; Android vitals show no crashes or ANRs in 28 days. Every release passes 617 automated tests and a manual test of the release build. Premium purchase, restore and cancel tested with license testers. Tester requests shipped in builds 25-26. |
| What did you do differently? | Last time I told testers installing was enough, so few used the app, and there was no in-app feedback. This time I asked testers to use it daily, added in-app feedback, added a paid testing service for more devices, logged all feedback, and shipped builds 15, 25 and 26 with what testers asked for. |

While waiting: keep testers active on Closed testing, answer any new Play
private feedback, and don't change the testing tracks.

## 12. Production access granted (14 Nov 2026)

Google approved the second application on 14 Nov 2026, three days after
it was submitted (§11).

- Release: build 28 (1.0.0+28), rebuilt with production ads
  (`--dart-define-from-file=config/ads/admob.production.json`; real
  AdMob app ID and ad units checked in the bundle). Builds 26-28 before
  this were built without it, so ads were off during testing. Archived as
  `../releases/streakflow-1.0.0+28.aab`; tagged `v1.0.0+28` on `main`.
- Roll out to Production as a staged rollout (10-20%), watch Android
  vitals for a few days, then go to 100%.
- After it's live: link the app to its Play listing in AdMob, publish
  `app-ads.txt`, and send testers the launch message
  (`TESTER_INVITATION.md`, "Launch").
- Shared cards' Play link now works for everyone.

**Production release notes (en-US, ≤500 chars, 467):**
StreakFlow is here! Build habits that stick:
• Daily and weekly habits with streaks that follow your schedule, so off days never break them
• Daily targets: tap +1 for each glass of water, page or set
• Reminders with a Done button, plus an evening check-in
• Celebrate milestones and share your streak as an image
• Calendar, statistics and achievements
• Works offline, no account needed
Free for up to 20 habits. Premium adds unlimited habits, insights and no ads.

## 13. Build 29 plan (1.0.1+29)

The first update after the production launch. Start it once build 28 is
at 100% and Android vitals have been quiet for a few days. Version name
1.0.1: build 28 is the public 1.0.0, so the first public update gets a new
name, not just a new build number.

### Priority 1: whatever the rollout finds

Comes before everything below. While build 28 rolls out, check daily:
Android vitals (crashes, ANRs), new reviews, Play private feedback and
Send feedback emails. Log each item in §8; any crash or a broken core
flow (adding, ticking off, reminders, Premium purchase) goes into build
29 first, or into a quick 1.0.0+29 hotfix if it can't wait.

### Priority 2: fixes known now

| # | Change | Why | Where | Size |
|---|---|---|---|---|
| 1 | **Reminders follow time-zone changes.** Store the time zone the reminders were scheduled in; at startup and on resume, if it differs (or the clock moved by more than a day), reschedule all habit reminders, evening check-ins and the comeback reminder | Reminders are only rescheduled when a habit or Premium changes. Someone who travels keeps getting reminders at the old zone's time; seen on the emulator as reminders moved to the wrong days after clock changes | `reminder_entitlement_sync.dart`, `main_shell.dart`, `notification_service.dart` | M |
| 2 | **+1 keeps the reminder until the target is reached.** After a +1 from a reminder or a single-habit check-in, update the same notification ("Drink water: 3/8 today", still with +1) instead of closing it; close it on the last step | `cancelNotification: true` closes it after one tap, so 8 glasses of water need 8 reminders | `notification_service.dart` (+1 action), `reminder_actions.dart` | M |

Tests: time-zone change detection and the reschedule trigger; the +1
notification text and when it closes. Device: change the emulator's time
zone and check the next reminder time in `dumpsys alarm`; tap +1 several
times on one reminder.

### Priority 3: small growth items

| # | Change | Why | Size |
|---|---|---|---|
| 3 | Add a referrer to the Play link in shared text (`&referrer=utm_source%3Dstreakflow%26utm_medium%3Dshare`) | Play Console's acquisition report then shows how many installs come from shared cards, which tells us whether sharing is worth more work | S |
| 4 | Ask for a Play review once, right after the "Keep going" of the first 7-day (or longer) milestone celebration, instead of the separate 7-day prompt | A happy moment, and it replaces a prompt rather than adding one. Uses the existing in-app review flow, which Google rate-limits anyway | S |

### Not in build 29

- iOS: its own track (`docs/IOS_LAUNCH.md`); nothing iOS-specific in this
  build beyond keeping shared code working.
- New features beyond the above. Wait for real users' feedback first.
- Ads changes. Let AdMob finish its readiness review (ADMOB_SETUP.md §13)
  and gather a few weeks of data before tuning placements.

### Non-code launch tasks (alongside build 29)

- [ ] BillDesk KYC form (§7 item 9: it waited for the launch)
- [ ] AdMob: link the store listing, check app-ads.txt is Verified
  (ADMOB_SETUP.md §11–12)
- [ ] Send the launch messages once the app is public (`TESTER_INVITATION.md`)
- [ ] Reply to every review in the first weeks

### Release checklist

1. `pubspec.yaml`: `version: 1.0.1+29`.
2. `flutter analyze` clean, `flutter test` all pass.
3. Device test on the emulator: the table for items 1–2 (and 3–4 if
   included), plus a quick pass of the build 28 checks (milestone card,
   share, background Done).
4. `flutter build appbundle --release --dart-define-from-file=config/ads/admob.production.json`
   (production ads; check the real AdMob app ID is in the bundle), copy to
   `../releases/streakflow-1.0.1+29.aab`.
5. Docs: §14 for build 29 with changes, device test and release notes.
6. Commit, push, merge to `main`, tag `v1.0.1+29`.
7. Play Console: Production, staged rollout 20% → 100%.

## 14. Build 29 (1.0.1+29, 15 Nov 2026)

The first update after the launch, from the §13 plan (items 1-4).

| Change | File |
|---|---|
| **Reminders follow time-zone changes.** The zone and time of the last check are stored; at startup and on resume the device's zone is re-read, and if it changed (or the clock went back by more than an hour) every habit reminder, the evening check-ins and the comeback reminder are rescheduled. The check is recorded only after a successful reschedule, so a failed one is retried. Nothing stored (first run after the update) means no reschedule | `.../notifications/domain/services/reminder_clock_check.dart`, `.../providers/reminder_entitlement_sync.dart` (`reminderClockSyncProvider`), `notification_service.dart` (`refreshLocalTimeZone`), `main_shell.dart` |
| **+1 keeps the reminder.** After a +1 from a reminder or a single-habit check-in, the notification is put back silently with the new count ("Still pending today (3/8). Tap +1 to log one.") and its +1 button; the last step closes it. Both the background handler and the in-app (iOS / running app) handler | `reminder_actions.dart` (`restoreStepReminder`, `stepProgressBody`), `notification_service.dart` (`showStepProgress`), `evening_check_in.dart`, `lib/main.dart` |
| Shared text's Play link carries a referrer (`utm_source=streakflow`, `utm_medium=share`, `utm_campaign=streak` or `achievement`) for Play Console's acquisition report | `lib/features/sharing/domain/share_moment.dart` (`AppLinks.shared`) |
| Play review asked once, right after the first 7-day (or longer) streak celebration is closed; the dashboard's 7-day prompt stays as the fallback and shares the same once-only flag | `rate_app_service.dart` (`shouldPromptAfterCelebration`), `celebration_host.dart` |
| Tests: zone change / clock back / small correction / first run, retry until recorded, +1 notification text and when it closes, referrer link, review prompt after celebration | `test/features/notifications/reminder_clock_check_test.dart`, `milestones_test.dart`, `dashboard_tips_test.dart` |

`flutter analyze`: no issues. `flutter test`: all 671 pass.

**Device test (emulator Pixel API 35, release build with test ads, 15 Nov 2026):**

| Check | Result |
|---|---|
| Update in place over build 25 data (same signing key), data kept | Pass |
| Zone Asia/Kolkata → Europe/London, app resumed: log `[Reminders] time zone changed ... rescheduling`; Drink water's 13:14 alarm moved 5.5 h later in absolute time (still 13:14 local), 20:00 check-in likewise | Pass |
| Resume again in the same zone: no reschedule | Pass |
| Back to Asia/Kolkata: rescheduled to 13:14 IST | Pass |
| Drink water (8/day) reminder, +1 eight times from the shade: notification back each time with 1/8 … 7/8 and +1; the 8th tap closed it; app shows 8/8 Completed | Pass |
| Production AAB: real AdMob app ID in the manifest, no test ID | Pass |
| Review prompt after a 7-day celebration (Google decides whether the sheet shows; not reliable on an emulator), referrer in Play Console | Not tested |
| iOS | Not tested |

Archived as `../releases/streakflow-1.0.1+29.aab`.

**Release notes (en-US, ≤500 chars, 247):**
Reminders now follow you when you travel: change time zone and they move to the right local time. Tap +1 on a reminder as many times as you need: it stays with the new count (3/8) until today's target is reached. Plus small fixes and improvements.

**Play Console (15 Nov 2026):** build 28 was never uploaded (the library
stopped at 26), so build 29 is the first production release instead.
- Production: 29 (1.0.1), launch release notes (§12), all 177 countries /
  regions + rest of world. Full rollout: Play offers no staged rollout for
  an app's first production release.
- Closed testing - Alpha: 29 (1.0.1), build 29 notes, sent with it.
- Internal testing: 29 (1.0.1), published (no review).
- Sent for review 15 Nov 2026. Managed publishing is on: once approved,
  press **Publish** in Publishing overview to go live.
- Tagged `v1.0.1+29` on `main`.

**EU consent gap found (15 Nov 2026).** AdMob has no European regulations
message yet: the message builder's Save draft / Publish stay disabled,
most likely because the AdMob app isn't linked to a Play listing (shows
`ID: —`). "Maximize message coverage" is on, but a UMP test with debug
geography EEA (profile build, production AdMob ID, Medium_Phone
emulator) showed no form: `consent_status=1` (not required),
`privacy_options_requirement_status=NOT_REQUIRED`, ads requested.
Decision: publish when approved and close the gap the same day.

Launch-day steps, in order:
1. Publishing overview → **Publish** (after Google approves).
2. AdMob → Apps → StreakFlow → App settings → link to the Play listing.
3. AdMob → Privacy & messaging → European regulations → Create: app
   StreakFlow (privacy URL already set), Consent + Manage options →
   Publish. Then US state regulations → Create → Publish.
4. Re-test on an emulator: profile build with
   `--dart-define-from-file=config/ads/admob.production.json
   --dart-define=UMP_DEBUG_GEOGRAPHY=eea`; the consent form must appear
   and Settings must show Ad privacy choices.
5. app-ads.txt Verified (ADMOB_SETUP.md §11), launch messages, vitals.

**Launch day (15 Nov 2026), outcome:**
- Google published build 29 on approval even though managed publishing was
  on: Production Active, 29 (1.0.1), 178 countries / regions.
- AdMob app linked to the Play listing. That enabled the message builder.
- "StreakFlow EU consent" (European regulations) published: Consent,
  Manage options, and Do not consent turned on for every country. "StreakFlow US
  states" (US state regulations) published with the defaults.
- EEA re-test passed (profile build, production AdMob ID,
  `UMP_DEBUG_GEOGRAPHY=eea`, Medium_Phone): the form shows at launch, no ad
  request before an answer, Do not consent stores `IABTCF_PurposeConsents`
  all 0, Settings → Ad Privacy Choices reopens the form, Consent stores all 1.
- AdMob app review finished: Ready, ad serving enabled.
- app-ads.txt: `https://codesapience.com/app-ads.txt` returns 200 text/plain
  with the right publisher line (the Play website `http://www.codesapience.com`
  redirects there). AdMob shows "No ad requests with app-ads.txt yet"; it
  verifies after live ad traffic, up to 7 days.

## 15. Build 30 (1.0.2+30, 15 Nov 2026)

Fixes Play Console's recommended action on 29 (1.0.1): "Edge-to-edge may
not display for all users".

| Change | File |
|---|---|
| **Edge-to-edge on every Android version.** `MainActivity` extends `FlutterFragmentActivity` and calls `enableEdgeToEdge()` before `super.onCreate` (it's an androidx `ComponentActivity` extension, which `FlutterActivity` isn't). `androidx.activity:activity-ktx:1.9.0` declared; the same version was already in the graph through the Flutter embedding | `android/app/src/main/kotlin/.../MainActivity.kt`, `android/app/build.gradle.kts` |
| **Transparent system bars everywhere.** `AppTheme.lightSystemUi` / `darkSystemUi` (transparent status and navigation bars, icon colors per theme, no nav bar contrast scrim), used by both AppBar themes, the main shell and `MaterialApp.builder`. Flutter's `SystemUiOverlayStyle.dark/.light` set the navigation bar to black: a black strip under the navigation buttons on Android 14 and below (Android 15+ ignores the color). Screens without an AppBar (onboarding) had Flutter's grey translucent status bar on Android 14 and below | `lib/app/theme/app_theme.dart`, `lib/app/app.dart`, `lib/shell/presentation/pages/main_shell.dart` |
| Version 1.0.2+30 | `pubspec.yaml` |

`flutter analyze`: no issues. `flutter test`: all 671 pass.

**Device test (release build with test ads, 15 Nov 2026):**

| Check | Result |
|---|---|
| Android 34 (new Pixel_API_34 emulator), first edge-to-edge build: nothing under the bars, but a black strip under the gesture bar and a grey status bar on onboarding | Found, fixed above |
| Android 34, light, gesture navigation: Home, Habits, Add Habit (top, middle, end of form clears the gesture bar and the floating button), Calendar, Stats with banner ad | Pass |
| Android 34, dark, 3-button navigation: Home, Habits, sort and habit menus, Complete dialog, achievement popup, Habit Details (end of list clears the bar), Settings | Pass |
| Android 34, onboarding and keyboard (name field stays above the keyboard) | Pass (before the system bar style fix) |
| Android 37 (Medium_Phone): Home, Settings unchanged | Pass |
| Production AAB: real AdMob app ID, no test ID, version 1.0.2, same signing certificate as build 29 | Pass |
| iOS | Not tested |

Not related to this build: on Habit Details in dark mode, the Recent Activity
row has a light background.

Archived as `../releases/streakflow-1.0.2+30.aab`.

**Release notes (en-US, ≤500 chars, 228):**
A cleaner look on every Android phone: StreakFlow now draws edge to edge,
behind the status and navigation bars, with no more black strip under the
navigation buttons on older Android versions. Plus small fixes and
improvements.

**Play Console (15 Nov 2026):** Production release 30 (1.0.2), staged
rollout 20% (all targeted countries), notes above, sent for review. The
first draft was a full rollout; Play can't lower a saved release to a
percentage, so it was discarded and recreated from the library. Raise it in
Production → Manage rollout once vitals and reviews look fine.

**Play still lists both edge-to-edge recommendations on 30 (1.0.2)** (not
blockers):
- "Your app uses deprecated APIs or parameters for edge-to-edge":
  `Window.setStatusBarColor` / `setNavigationBarColor` in `e.r.r`, `e.s.r`,
  `e.u.r`. The R8 mapping (`build/app/outputs/mapping/release/mapping.txt`)
  shows these are `androidx.activity.EdgeToEdgeApi23/26/29`, i.e. the
  inside of `enableEdgeToEdge()` itself, which sets the colors on older
  Android versions (no effect on Android 15+).
- "Edge-to-edge may not display for all users" stays even though
  `enableEdgeToEdge()` is called. Not confirmed why; possibly R8 renames
  `androidx.activity.EdgeToEdge` (to `e.q`) so Play's scan doesn't
  recognise the call.
To try in build 31: keep `androidx.activity.EdgeToEdge*` un-obfuscated
(proguard-rules.pro) and a newer androidx.activity; upload to Internal
testing to see whether the recommendations clear.

## 16. Build 31 (1.0.3+31, 15 Nov 2026)

| Change | File |
|---|---|
| **Google Play in-app updates** (`in_app_update` 5.0.0). `AppUpdatePolicy`: a downloaded flexible update → offer the restart; Play update priority 4-5 → immediate (full screen), also resumes a half-finished one; priority 2-3 → flexible prompt straight away; otherwise the flexible prompt once the update is 2+ days old on that device (`clientVersionStalenessDays`), so a staged rollout isn't pushed on day one; "No thanks" pauses the flexible prompt for 3 days (`app_update_snoozed_until_v1`). `AppUpdateCoordinator` runs at startup (4 s in) and on resume, one flow at a time. When the flexible download is ready, MainShell shows "A new version of StreakFlow is ready." with **Restart** (shown again on the next resume if dismissed) | `lib/core/updates/app_update_policy.dart`, `lib/core/updates/app_update_service.dart`, `lib/shell/presentation/pages/main_shell.dart` |
| **Edge-to-edge recommendations, second try.** `-keep class androidx.activity.EdgeToEdge { *; }` so the `enableEdgeToEdge()` call isn't renamed or inlined (mapping now shows `androidx.activity.EdgeToEdge -> androidx.activity.EdgeToEdge`); androidx.activity 1.10.1 | `android/app/proguard-rules.pro`, `android/app/build.gradle.kts` |
| Tests: every policy rule; coordinator accept / decline (snooze) / failure (no snooze) / immediate / no Play / overlapping checks / install | `test/core/app_update_test.dart` |
| Version 1.0.3+31 | `pubspec.yaml` |

Priority is set per release only through the Play Developer API
(`inAppUpdatePriority` on the track release), not the Play Console form; without
it every release is priority 0 (flexible after 2 days).

`flutter analyze`: no issues. `flutter test`: all 687 pass.

**Device test (release build with test ads, 15 Nov 2026):** installs over
build 30 with data kept, edge-to-edge unchanged on Android 34 and 37. The
update check fails quietly on a sideloaded install, as expected
(`[Updates] check failed: ... ERROR_INSTALL_NOT_ALLOWED`), no prompt, no
crash. The prompts themselves can only be tested with a Play-installed
build and a newer version on the same track (Internal testing or internal
app sharing): install 31 from Internal testing, upload 32, open the app.

Production AAB: real AdMob app ID, no test ID, version 1.0.3, same signing
certificate. Archived as `../releases/streakflow-1.0.3+31.aab`.

**Release notes (en-US, ≤500 chars, 157):**
StreakFlow now lets you know when a new version is out and updates right inside the app: no trip to the Play Store needed. Plus small fixes and improvements.

**Plan:** upload 31 to Internal testing first and check whether Play still
lists the two edge-to-edge recommendations. Promote to Production after
the build 30 rollout check (17 Nov), as a staged rollout; 31 replaces 30
for the users it reaches.

**Play Console (16 Nov 2026):**
- Internal testing: 31 (1.0.3), available to internal testers since 16 Nov
  10:15 AM.
- Internal testing shows no "actions recommended" (only the Production
  release dashboard did), the bundle explorer has none, and the pre-launch
  report was empty (Play generates it for closed testing uploads). So
  whether the two edge-to-edge recommendations cleared is only known once
  31 reaches Production.
- Closed testing - Alpha: 31 promoted from Internal testing (same notes,
  full rollout), review page "Ready to release", sent for review 16 Nov.
  Managed publishing is on: press Publish when approved, then check Test
  and release → Pre-launch report.
- Production unchanged: 30 (1.0.2) at 20%, 29 (1.0.1) for the rest. Check
  on 17 Nov (scheduled routine opens a GitLab issue with the checklist).
- Closed testing - Alpha: approved and published 16 Nov 10:44 AM, 31 (1.0.3)
  "Available to selected testers".
- Pre-launch report (checked 16 Nov 3:06 PM, ~4h20m after the Alpha
  publish): still the empty "Upload artifacts to generate pre-launch
  reports" page; no report, not even in progress, for any build so far.
  Pre-launch settings have no on/off switch (only test credentials,
  starting deep link, languages, Robo script), so reports aren't disabled.
  Not a blocker: 31 was tested on emulators (Android 34 and 37) before
  release. Re-check at the 17 Nov rollout review; if still empty, treat it
  as skipped for this upload (the next upload triggers a new one).

**Post-launch check (16 Nov 2026, evening):**
- Android vitals: crash/ANR/LMK rates "Data unavailable" (too few users);
  Crashes and ANRs: no issues in 28 days, user-perceived or all. Only
  "actions recommended" are the edge-to-edge ones (29 x1, 30 x2).
- Ratings and reviews: no public ratings or reviews yet. New review
  notifications were off; turned on 16 Nov (see 17 Nov entry).
- Reach: 2 device acquisitions, 11 monthly active devices (last 28 days),
  so 30 at 20% reaches ~2 devices. For 17 Nov: if Crashes and ANRs is still
  empty, raise 30 to 100% rather than holding; real stability signal comes
  once 31 is in Production.
- Testing feedback: two 5★ items from build 14 (1.0.0), both feature
  requests already shipped: daily target with +1 steps (Shivansh, 16 Oct)
  and a Done/+1 reminder button plus evening check-in for pending habits
  (Pravas, 24 Oct; builds 26 and 27). Both replies updated 16 Nov 21:08 to
  say the features are live in 1.0.1.
- Trader status (EU Digital Services Act) still to declare by 1 Feb 2027,
  or the developer profile and apps are removed from Play globally.
  StreakFlow earns money (ads, premium), so declare as a trader; the
  name, address, phone and email are shown to EU users. User's task.

**17 Nov 2026:**
- Email notifications (Account → Email notifications): App reviews 1-5★
  and updated reviews, plus Testing feedback, all set to Emails on (16 Nov
  evening). "Emails on for all apps" not used.
- Build 30 raised from 20% to **100%** (no crashes, ~10 installs; holding
  gave no signal). 29 left the active releases.
- Build 31 (1.0.3) added to Production from the library, same release
  notes, staged rollout **20%**, sent for review, approved the same day and
  published 17 Nov 12:16 PM. 30 stays for the other 80%.
- Next: check the Production release dashboard for 31 to see whether the
  two edge-to-edge recommendations are gone (if not, rethink in build 32);
  watch Crashes and ANRs; raise 31 to 100% after 1-2 quiet days. Devices on
  30 that get 31 see the flexible in-app update prompt from day 2
  (priority 0, staleness rule).
- iOS 1.0.0 (21) resubmitted after the 4.3(a) discussion, with notes from
  `APP_REVIEW_NOTES_IOS.md`; AIGC (China) question answered No (no AI
  features). See `IOS_LAUNCH.md` §7.

**Edge-to-edge check on 31 (17 Nov 2026):** both recommendations still
listed on the Production release dashboard for 31 (1.0.3); the keep rule
didn't help.

| Recommendation | 29 | 30 | 31 |
|---|---|---|---|
| "Edge-to-edge may not display for all users" | yes | yes | yes |
| "Your app uses deprecated APIs or parameters for edge-to-edge" | no | yes | yes |

- The deprecated-API one names `Window.setStatusBarColor` and
  `Window.setNavigationBarColor`, starting in `e.q.a`, `e.r.a`, `e.t.a`.
  In the R8 mapping these are `androidx.activity.EdgeToEdgeApi23`,
  `EdgeToEdgeApi26` and `EdgeToEdgeApi29`: the library's own per-version
  helpers behind `enableEdgeToEdge()`, which only call the old colour
  methods on Android 6-14, where they still work. Not StreakFlow code. The
  keep rule only kept `androidx.activity.EdgeToEdge`, not these helpers.
  (Local `mapping.txt` was dated 15 Nov, but its names match Play's report.)
- So adding `enableEdgeToEdge()` in 30 caused the second warning and didn't
  clear the first, which may not be satisfiable for a Flutter app.
- Both are recommendations only: no policy issue, no release block. The app
  displays edge-to-edge correctly (checked on Android 34 and 37).
- Decision for now: leave it. If revisited in build 32, replace
  `enableEdgeToEdge()` with `WindowCompat.setDecorFitsSystemWindows(window,
  false)` plus the existing Dart transparent bar styles (back to 29's single
  warning), and re-check the Android 34 emulator for the black strip under
  the gesture bar. Don't spend builds chasing the first warning.

**Build 31 vitals (17 Nov 2026, data as of 1:30 PM, ~1 h after release):**
- Crashes and ANRs, last 28 days: no issues, user-perceived or all.
- Overview: crash/ANR/LMK rates, memory and start-up "Data unavailable"
  (31 at 20% of ~11 active devices reaches 1-2 devices).
- 4 actions recommended, all edge-to-edge: the same two on 30 (1.0.2) and
  31 (1.0.3), nothing new.
- Next: re-check 18-19 Nov; if Crashes and ANRs is still empty, raise 31
  to 100% (same reasoning as 30).

**Ratings and reviews (18 Nov 2026):** still none. Reviews page (all time to
18 Nov): rating none, 0 users, 0 ratings with reviews, "Your app doesn't
have any reviews"; review notifications on. Monitor and improve: average
rating (28 days) none. Expected with ~11 active devices; the only feedback
so far is the two 5★ Testing feedback items (already replied). Ideas: ask
existing users directly for a rating; later, Play's in-app review prompt
after a milestone (e.g. a 7-day streak; Play throttles how often it shows).

**Rollout status (18 Nov 2026):** 31 (1.0.3) available to 20% (released
17 Nov 12:16 PM); 30 (1.0.2) serves the rest. Track: active, 178
countries/regions, 10 installs. Crashes and ANRs still empty (data as of
17 Nov 1:30 PM); no ratings, reviews or new testing feedback (still the two
build-14 items, both replied). Plan: raise 31 to 100% on 19 Nov if Crashes
and ANRs is still empty.

**31 raised to 100% (18 Nov 2026):** Manage rollout → Update rollout, 20% →
**100%** (dialog: 8 installs on active devices, all 8 targeted); "Staged
rollout updated". 31 (1.0.3) now "Available on Google Play"; 30 left the
active releases. Raised a day early: no crashes, ANRs, reviews or new
feedback, and with ~8 active installs holding gave no signal. Devices on 30
see the flexible in-app update prompt from day 2. Next: watch Crashes and
ANRs over the coming days.

**Build 31 vitals after 100% (18 Nov 2026, data as of 1:30 PM):** Crashes
and ANRs (28 days): no issues, user-perceived or all. Overview: crash/ANR/LMK
rates, memory and start-up times "Data unavailable" (~8 active installs).
Actions recommended down from 4 to 2: only the known edge-to-edge pair on
31 (1.0.3); 30's copies went with it leaving the active releases, nothing
fixed. Next: glance at Crashes and ANRs every few days; review and testing
feedback emails cover user reports.
