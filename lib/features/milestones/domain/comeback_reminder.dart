import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/app_logger.dart';
import '../../habits/domain/repositories/habit_repository.dart';
import '../../notifications/domain/services/notification_service.dart';

/// One encouraging notification when the app hasn't been opened for a
/// few days ("Your streaks are waiting").
///
/// Scheduled [afterDays] ahead and pushed back every time the app is
/// opened or resumed, so it only fires for someone who stopped opening
/// the app. Only for users with at least one active habit.
abstract final class ComebackReminder {
  /// Settings → Notifications → Comeback reminder. Missing means on.
  static const String enabledKey = 'comeback_reminder_enabled';

  static const bool defaultEnabled = true;

  static const int afterDays = 3;

  /// 7:00 PM: evening, when there's still time to do a habit.
  static const int hour = 19;

  static const String title = 'Your streaks are waiting';

  static const String body =
      "It's been a few days. Tick off one habit today to get back on track.";

  static bool enabledIn(SharedPreferences preferences) =>
      preferences.getBool(enabledKey) ?? defaultEnabled;

  /// When the reminder fires if the app was last opened at [now].
  static DateTime fireTime(DateTime now) =>
      DateTime(now.year, now.month, now.day + afterDays, hour);

  /// Reschedules (or removes) the reminder. Never throws.
  static Future<void> sync({
    required HabitRepository repository,
    required NotificationService service,
    DateTime Function()? now,
  }) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final habits = await repository.getAll();

      if (!enabledIn(preferences) || habits.isEmpty) {
        await service.cancelComebackReminder();
        return;
      }

      await service.scheduleComebackReminder(
        fireTime(now?.call() ?? DateTime.now()),
      );
    } catch (error) {
      AppLogger.log('[Comeback] Sync failed: $error');
    }
  }
}
