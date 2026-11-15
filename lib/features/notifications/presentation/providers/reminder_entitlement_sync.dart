import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/entitlements/entitlement_provider.dart';
import '../../../../core/storage/shared_preferences_provider.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/presentation/providers/habit_repository_provider.dart';
import '../../../milestones/presentation/milestone_providers.dart';
import '../../domain/services/reminder_clock_check.dart';
import 'evening_check_in_provider.dart';
import 'notification_service_provider.dart';
import 'notification_usecase_provider.dart';

/// Bump to reschedule every habit reminder once after an update that
/// changes how reminders are scheduled.
///
///   2: timezone fix (legacy zone names such as "Asia/Calcutta" no
///      longer fall back to UTC) + payload-tagged reminders.
///   3: reminders follow the habit's schedule (weekly habits only on
///      their weekdays, monthly on their day), and end-dated habits no
///      longer schedule one alarm per day.
///   4: the Done / +1 button (build 26). Android keeps the details a
///      repeating reminder was scheduled with, so reminders scheduled
///      by an earlier build never showed the button until the habit
///      was edited.
const reminderScheduleVersion = 4;

const _versionKey = 'reminder_schedule_version';

/// Keeps scheduled reminders in line with the app and the plan.
///
/// • Once per [reminderScheduleVersion]: reschedules every habit with a
///   reminder (scheduling cancels the habit's old reminders first), so
///   reminders scheduled by an older version are corrected.
/// • At startup and whenever the reminders-per-habit limit changes
///   (Premium purchased, restored or expired): reschedules habits with
///   extra reminder times (the only ones a plan change affects) and
///   habits with an end date (their reminders switch to one-offs near
///   the end and are removed after it; see ReminderPlanner).
///
/// Activate by reading it once (MainShell).
final reminderEntitlementSyncProvider = Provider<void>((ref) {
  ref.listen<int>(
    featureAccessProvider.select((access) => access.remindersPerHabit),
    (previous, next) {
      if (previous != next) {
        _rescheduleHabits(
          ref,
          'plan changed: $previous -> $next reminders per habit',
          needsSync,
        );
      }
    },
  );

  Future.microtask(() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final stored = prefs?.getInt(_versionKey) ?? 0;

    if (stored < reminderScheduleVersion) {
      final done = await _rescheduleHabits(
        ref,
        'one-time reschedule v$stored -> v$reminderScheduleVersion',
        hasReminder,
      );
      // Only mark as done on success, so a failure retries next launch.
      if (done) {
        await prefs?.setInt(_versionKey, reminderScheduleVersion);
      }
    } else {
      await _rescheduleHabits(ref, 'startup', needsSync);
    }
  });
});

/// Reschedules the reminders of the habits [affects] selects. Returns
/// false when it failed (the caller retries later).
Future<bool> _rescheduleHabits(
  Ref ref,
  String reason,
  bool Function(Habit) affects,
) async {
  try {
    // Every active habit, not only those scheduled today.
    final habits = await ref.read(habitRepositoryProvider).getAllForCalendar();
    final affected = habits.where(affects).toList();

    final schedule = ref.read(scheduleHabitReminderUseCaseProvider);

    for (final habit in affected) {
      await schedule(habit);
    }

    if (affected.isNotEmpty) {
      AppLogger.log(
        '[Reminders] Rescheduled ${affected.length} habit(s) ($reason)',
      );
    }
    return true;
  } catch (error) {
    AppLogger.log('[Reminders] Sync failed ($reason): $error');
    return false;
  }
}

/// Reschedules every reminder when the device's time zone changed or
/// its clock was set back (see ReminderClockCheck): habit reminders,
/// evening check-ins and the comeback reminder. Re-reads the time zone
/// first, since it can change while the app runs.
///
/// MainShell runs it at startup and on resume, before the other
/// notification syncs (so they schedule in the current zone).
final reminderClockSyncProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs == null) return;
    try {
      final zone =
          await ref.read(notificationServiceProvider).refreshLocalTimeZone();
      final now = DateTime.now();
      final reason = ReminderClockCheck.check(prefs, zone: zone, now: now);

      if (reason != null) {
        AppLogger.always('[Reminders] $reason: rescheduling');
        final done = await _rescheduleHabits(ref, reason, hasReminder);
        if (!done) return; // Retried at the next check.
        await ref.read(syncEveningCheckInsProvider)();
        await ref.read(syncComebackReminderProvider)();
      }
      await ReminderClockCheck.record(prefs, zone: zone, now: now);
    } catch (error) {
      AppLogger.log('[Reminders] Clock check failed: $error');
    }
  };
});

/// Habits with a reminder at all.
bool hasReminder(Habit habit) =>
    !habit.archived && habit.reminderEnabled;

/// Whether this habit's reminders must be refreshed at startup and on
/// plan changes: extra times depend on the plan, and end-dated habits
/// change how they are scheduled as the end date approaches.
bool needsSync(Habit habit) =>
    hasReminder(habit) &&
    (habit.additionalReminderMinutes.isNotEmpty || habit.endDate != null);
