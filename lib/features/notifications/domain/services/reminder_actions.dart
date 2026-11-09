import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/isar_service.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../habits/data/datasource/habit_local_datasource_impl.dart';
import '../../../habits/data/mapper/habit_mapper.dart';
import '../../../habits/data/repositories/habit_repository_impl.dart';
import '../../../habits/domain/usecases/complete_habit_usecase.dart';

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

  static const String _payloadPrefix = 'habit:';

  /// The habit id behind a Done / +1 tap, or null for any other tap
  /// (the notification body, the test notification, ...).
  static String? habitIdFor(NotificationResponse response) {
    if (response.actionId != doneActionId) return null;
    return habitIdFromPayload(response.payload);
  }

  /// Reverse of `ReminderIds.payload`.
  static String? habitIdFromPayload(String? payload) {
    if (payload == null || !payload.startsWith(_payloadPrefix)) return null;
    final id = payload.substring(_payloadPrefix.length);
    return id.isEmpty ? null : id;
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
      AppLogger.log('Reminder action: could not complete $habitId: $error');
      return false;
    }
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

/// Runs in a background isolate when Done / +1 is tapped while the app's
/// UI isn't handling it (Android always uses this path for buttons that
/// don't open the app).
@pragma('vm:entry-point')
Future<void> onReminderActionInBackground(NotificationResponse response) async {
  final habitId = ReminderActions.habitIdFor(response);
  if (habitId == null) return;

  // Plugins (path_provider, shared_preferences) in this isolate.
  DartPluginRegistrant.ensureInitialized();

  final completeHabit = CompleteHabitUseCase(
    HabitRepositoryImpl(
      HabitLocalDataSourceImpl(
        // Own instance: this isolate shares no state with the app's.
        IsarService(inspector: false),
        const HabitMapper(),
      ),
    ),
  );

  if (await ReminderActions.complete(habitId, completeHabit)) {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(ReminderActions.pendingRefreshKey, true);
  }
}
