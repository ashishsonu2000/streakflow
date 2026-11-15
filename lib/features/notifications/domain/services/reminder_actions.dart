import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/isar_service.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../habits/data/datasource/habit_local_datasource_impl.dart';
import '../../../habits/data/mapper/habit_mapper.dart';
import '../../../habits/data/repositories/habit_repository_impl.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/domain/repositories/habit_repository.dart';
import '../../../habits/domain/usecases/complete_habit_usecase.dart';
import '../../../milestones/domain/streak_milestones.dart';
import 'evening_check_in.dart';
import 'notification_service.dart';
import 'reminder_schedule.dart';

/// The "Done" button on habit reminders (asked for in Play tester
/// feedback, 24 Oct 2026).
///
/// Tapping it completes the habit for today without opening the app.
/// For a habit with a daily target (e.g. 8 glasses of water) the button
/// reads "+1" and records one step, like tapping +1 in the app.
abstract final class ReminderActions {
  /// Action id of the Done / +1 button.
  static const String doneActionId = 'habit_done';

  /// iOS notification categories (actions are attached per category).
  static const String iosDoneCategory = 'habit_reminder_done';
  static const String iosStepCategory = 'habit_reminder_step';

  static const String doneLabel = 'Done';
  static const String stepLabel = '+1';

  /// Set when the button completed a habit from the background, so the
  /// app reloads its screens when it is next shown.
  static const String pendingRefreshKey = 'reminder_action_pending_refresh';

  static const List<String> _payloadPrefixes = [
    'habit:',
    ReminderIds.eveningPayloadPrefix,
  ];

  /// The habit id behind a Done / +1 tap, or null for any other tap
  /// (the notification body, the test notification, ...).
  static String? habitIdFor(NotificationResponse response) {
    if (response.actionId != doneActionId) return null;
    return habitIdFromPayload(response.payload);
  }

  /// Reverse of `ReminderIds.payload` and `ReminderIds.eveningPayload`
  /// (null for a check-in about several habits).
  static String? habitIdFromPayload(String? payload) {
    if (payload == null) return null;
    for (final prefix in _payloadPrefixes) {
      if (payload.startsWith(prefix)) {
        final id = payload.substring(prefix.length);
        return id.isEmpty ? null : id;
      }
    }
    return null;
  }

  /// Completes [habitId] for today. Returns false (and logs) when the
  /// habit can't be completed today: deleted, not scheduled today
  /// (e.g. tapped after midnight), or already ended.
  static Future<bool> complete(
    String habitId,
    CompleteHabitUseCase completeHabit,
  ) async {
    try {
      await completeHabit(habitId);
      AppLogger.log('Reminder action: completed $habitId');
      return true;
    } catch (error) {
      AppLogger.always(
        '[ReminderAction] could not complete $habitId: $error',
      );
      return false;
    }
  }

  /// Body of the reminder to put back after a +1 ("Still pending today
  /// (3/8). Tap +1 to log one."), or null when there's nothing to put
  /// back: the daily target is reached, or the habit has no target (its
  /// Done button finishes it).
  static String? stepProgressBody(Habit habit) {
    if (habit.targetPerDay <= 1 || habit.completedToday) return null;
    final count = habit.todayCount;
    if (count >= habit.targetPerDay) return null;
    return EveningCheckIn.stepBody(count, habit.targetPerDay);
  }

  /// Whether a background tap completed a habit since the last check;
  /// clears the flag.
  static Future<bool> takePendingRefresh(
    SharedPreferences preferences,
  ) async {
    // Written by the background isolate: drop this isolate's cache.
    await preferences.reload();
    final pending = preferences.getBool(pendingRefreshKey) ?? false;
    if (pending) await preferences.remove(pendingRefreshKey);
    return pending;
  }
}

/// The background isolate's database (see onReminderActionInBackground).
IsarService? _backgroundDatabase;

/// Runs in a background isolate when Done / +1 is tapped while the app's
/// UI isn't handling it (Android always uses this path for buttons that
/// don't open the app).
@pragma('vm:entry-point')
Future<void> onReminderActionInBackground(NotificationResponse response) async {
  final habitId = ReminderActions.habitIdFor(response);
  if (habitId == null) return;

  // Release-visible (adb logcat): this isolate can't be debugged
  // otherwise. Habit ids only, no titles.
  AppLogger.always('[ReminderAction] background tap for $habitId');

  // Plugins (path_provider, shared_preferences) in this isolate.
  DartPluginRegistrant.ensureInitialized();

  final repository = HabitRepositoryImpl(
    HabitLocalDataSourceImpl(
      // Own instance: this isolate shares no state with the app's. Kept
      // for the isolate's lifetime, which spans many taps: Isar can't
      // open the same database twice in one isolate, so a fresh
      // IsarService per tap made every tap after the first fail.
      _backgroundDatabase ??= IsarService(inspector: false),
      const HabitMapper(),
    ),
  );

  final before = await repository.getById(habitId);

  final completed = await ReminderActions.complete(
    habitId,
    CompleteHabitUseCase(repository),
  );
  AppLogger.always('[ReminderAction] completed=$completed');
  if (!completed) return;

  final preferences = await SharedPreferences.getInstance();
  await preferences.setBool(ReminderActions.pendingRefreshKey, true);

  // The habit is no longer pending: drop it from tonight's check-in
  // (or the check-in itself), even if the app isn't opened today.
  final service = NotificationService();
  try {
    await service.initializeInBackground();
  } catch (error, stackTrace) {
    AppLogger.always(
      '[ReminderAction] notifications unavailable: $error\n$stackTrace',
    );
    return;
  }
  final planned =
      await EveningCheckIn.sync(repository: repository, service: service);
  AppLogger.always('[ReminderAction] check-ins planned after sync: $planned');

  await restoreStepReminder(response, habitId, repository, service);
  await _celebrateMilestone(before, repository, preferences, service);
}

/// The +1 button dismisses its notification; while the daily target
/// isn't reached, put it back with the new count so the next +1 is one
/// tap away (8 glasses of water no longer need 8 reminders).
Future<void> restoreStepReminder(
  NotificationResponse response,
  String habitId,
  HabitRepository repository,
  NotificationService service,
) async {
  final id = response.id;
  final payload = response.payload;
  if (id == null || payload == null) return;
  try {
    final habit = await repository.getById(habitId);
    if (habit == null) return;
    final body = ReminderActions.stepProgressBody(habit);
    if (body == null) return;

    await service.showStepProgress(
      id: id,
      title: habit.title,
      body: body,
      payload: payload,
    );
    AppLogger.always(
      '[ReminderAction] step reminder kept: '
      '${habit.todayCount}/${habit.targetPerDay}',
    );
  } catch (error, stackTrace) {
    AppLogger.always(
      '[ReminderAction] could not keep step reminder: $error\n$stackTrace',
    );
  }
}

/// A milestone reached from the notification: a "7-day streak!"
/// notification now, and the celebration (with Share) when the app is
/// next opened.
Future<void> _celebrateMilestone(
  Habit? before,
  HabitRepository repository,
  SharedPreferences preferences,
  NotificationService service,
) async {
  if (before == null) return;
  try {
    final after = await repository.getById(before.id);
    if (after == null) return;

    final days = await MilestoneTracker.record(
      preferences,
      habitId: after.id,
      previous: before.currentStreak,
      current: after.currentStreak,
      now: DateTime.now(),
    );
    if (days == null) return;
    AppLogger.always('[ReminderAction] milestone: $days days');

    await MilestoneTracker.addPending(
      preferences,
      habitTitle: after.title,
      days: days,
    );
    if (MilestoneTracker.alertsEnabledIn(preferences)) {
      await service.showMilestone(
        habitId: after.id,
        habitTitle: after.title,
        days: days,
      );
    }
  } catch (error, stackTrace) {
    AppLogger.always(
      '[ReminderAction] milestone failed: $error\n$stackTrace',
    );
  }
}
