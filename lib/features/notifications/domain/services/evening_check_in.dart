import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/utils/app_logger.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/domain/repositories/habit_repository.dart';
import '../../../habits/domain/services/habit_schedule_service.dart';
import 'notification_service.dart';
import 'reminder_schedule.dart';

/// The evening check-in (asked for in Play tester feedback, 24 Oct
/// 2026): one notification in the evening, only when a habit is still
/// pending that day.
///
/// A notification can't decide at fire time whether to show, so the
/// app keeps one-off check-ins scheduled for the next [days] days, each
/// listing the habits pending on that day, and redoes them whenever
/// habits change (complete, undo, edit, add, delete), when the app is
/// opened or resumed, and after a reminder's Done / +1 button. A day
/// with nothing pending gets no check-in.
///
/// Covers habits that have a reminder (the user asked to be reminded
/// about them) whose reminder time is before the check-in time.
abstract final class EveningCheckIn {
  /// Body for one habit with a daily target, also used to update a
  /// reminder after its +1 button: "Still pending today (3/8). Tap +1
  /// to log one."
  static String stepBody(int count, int target) =>
      'Still pending today ($count/$target). Tap +1 to log one.';

  /// Settings → Notifications → Evening check-in. Missing means on.
  static const String enabledKey = 'evening_check_in_enabled';

  /// Check-in time, minutes since midnight.
  static const String minuteKey = 'evening_check_in_minute';

  static const bool defaultEnabled = true;

  /// 8:00 PM.
  static const int defaultMinute = 20 * 60;

  /// Days kept scheduled ahead (today included). Rescheduled on every
  /// app open, so this only matters if the app isn't opened for a week.
  static const int days = 7;

  static bool enabledIn(SharedPreferences preferences) =>
      preferences.getBool(enabledKey) ?? defaultEnabled;

  static int minuteIn(SharedPreferences preferences) {
    final minute = preferences.getInt(minuteKey);
    if (minute == null || minute < 0 || minute >= ReminderTimes.minutesPerDay) {
      return defaultMinute;
    }
    return minute;
  }

  static Future<void> _queue = Future.value();

  /// Reschedules the check-ins from the current habits and returns how
  /// many were planned (-1 on failure). Never throws (failures are
  /// logged; the next sync retries). Calls run one after another, so the
  /// last one always wins.
  static Future<int> sync({
    required HabitRepository repository,
    required NotificationService service,
    DateTime Function()? now,
  }) {
    final run = _queue.then(
      (_) => _sync(repository: repository, service: service, now: now),
    );
    _queue = run;
    return run;
  }

  static Future<int> _sync({
    required HabitRepository repository,
    required NotificationService service,
    DateTime Function()? now,
  }) async {
    try {
      final preferences = await SharedPreferences.getInstance();

      if (!enabledIn(preferences)) {
        await service.cancelEveningCheckIns();
        return 0;
      }

      final current = now?.call() ?? DateTime.now();
      final habits = await repository.getAllForCalendar();

      final today = DateTime(current.year, current.month, current.day);
      final doneToday = <String>{};
      for (final habit in habits) {
        if (EveningCheckInPlanner.covers(habit) &&
            const HabitScheduleService().isScheduledForDate(habit, today) &&
            await repository.isCompletedToday(habit.id)) {
          doneToday.add(habit.id);
        }
      }

      final entries = EveningCheckInPlanner.plan(
        habits,
        doneToday: doneToday,
        minute: minuteIn(preferences),
        now: current,
      );

      await service.scheduleEveningCheckIns(entries);
      return entries.length;
    } catch (error, stackTrace) {
      AppLogger.always('[EveningCheckIn] Sync failed: $error\n$stackTrace');
      return -1;
    }
  }
}

/// One evening check-in to schedule.
class EveningCheckInEntry {
  const EveningCheckInEntry({
    required this.id,
    required this.at,
    required this.pending,
    this.todayCounts = const {},
  });

  final int id;

  /// When it fires (local wall-clock time).
  final DateTime at;

  /// Habits still pending that day, in the order shown.
  final List<Habit> pending;

  /// Today's steps toward a daily target, by habit id (only for
  /// today's check-in).
  final Map<String, int> todayCounts;

  /// The habit when the check-in is about exactly one (it then gets
  /// that habit's Done / +1 button).
  Habit? get single => pending.length == 1 ? pending.first : null;

  String get title {
    final habit = single;
    if (habit != null) return habit.title;
    return '${pending.length} habits still pending';
  }

  String get body {
    final habit = single;
    if (habit != null) {
      if (habit.targetPerDay > 1) {
        return EveningCheckIn.stepBody(
          todayCounts[habit.id] ?? 0,
          habit.targetPerDay,
        );
      }
      return 'Still pending today. Tap Done to tick it off.';
    }

    const shown = 3;
    final names = pending.map((h) => h.title).toList();
    final String list;
    if (names.length <= shown) {
      list = '${names.take(names.length - 1).join(', ')} '
          'and ${names.last}';
    } else {
      list = '${names.take(shown).join(', ')} '
          'and ${names.length - shown} more';
    }
    return '$list. There is still time today.';
  }

  @override
  String toString() =>
      'EveningCheckInEntry($id, $at, ${pending.map((h) => h.title)})';
}

/// Which evening check-ins to schedule. Pure (no plugins), so the rules
/// are unit tested directly.
abstract final class EveningCheckInPlanner {
  static const _schedule = HabitScheduleService();

  /// Whether [habit] can appear in a check-in at all: it has a valid
  /// reminder and isn't archived.
  static bool covers(Habit habit) =>
      ReminderTimes.resolve(habit, maxReminders: 1).isNotEmpty &&
      !habit.archived;

  /// Check-ins for the next [EveningCheckIn.days] days at [minute],
  /// as of [now]. [doneToday] holds the ids of habits already completed
  /// today. Days with nothing pending, and today once the time has
  /// passed, get none.
  static List<EveningCheckInEntry> plan(
    List<Habit> habits, {
    required Set<String> doneToday,
    required int minute,
    required DateTime now,
    int days = EveningCheckIn.days,
  }) {
    final covered = habits.where(covers).toList();
    if (covered.isEmpty) return const [];

    final entries = <EveningCheckInEntry>[];
    final today = DateTime(now.year, now.month, now.day);

    for (var offset = 0; offset < days; offset++) {
      // Calendar arithmetic (not Duration) so DST can't shift days.
      final day = DateTime(today.year, today.month, today.day + offset);
      final at = DateTime(
        day.year,
        day.month,
        day.day,
        minute ~/ 60,
        minute % 60,
      );
      if (!at.isAfter(now)) continue;

      final isToday = offset == 0;
      final pending = covered.where((habit) {
        // Its own reminder comes first; a check-in before it would
        // just be an early reminder.
        final reminderMinute = habit.reminderHour! * 60 + habit.reminderMinute!;
        if (reminderMinute >= minute) return false;
        if (!_schedule.isScheduledForDate(habit, day)) return false;
        return !(isToday && doneToday.contains(habit.id));
      }).toList();

      if (pending.isEmpty) continue;

      entries.add(
        EveningCheckInEntry(
          id: ReminderIds.evening(day),
          at: at,
          pending: pending,
          todayCounts: isToday
              ? {
                  for (final habit in pending)
                    if (habit.targetPerDay > 1) habit.id: _stepsOn(habit, day),
                }
              : const {},
        ),
      );
    }

    return entries;
  }

  /// Steps recorded on [day] toward the daily target. Not
  /// [Habit.todayCount]: that trusts the stored completedToday flag,
  /// which can be left over from an earlier day.
  static int _stepsOn(Habit habit, DateTime day) {
    final date = habit.progressDate;
    if (date == null ||
        date.year != day.year ||
        date.month != day.month ||
        date.day != day.day) {
      return 0;
    }
    return habit.progressCount.clamp(0, habit.targetPerDay);
  }
}
