import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:streak_calculator_flutter/features/habits/domain/enums/habit_frequency.dart';
import 'package:streak_calculator_flutter/features/habits/domain/models/habit.dart';
import 'package:streak_calculator_flutter/features/notifications/domain/services/evening_check_in.dart';
import 'package:streak_calculator_flutter/features/notifications/domain/services/reminder_actions.dart';
import 'package:streak_calculator_flutter/features/notifications/domain/services/reminder_schedule.dart';

/// Thursday 1 October 2026, 10:00.
final _now = DateTime(2026, 10, 1, 10);

/// 8:00 PM.
const _evening = 20 * 60;

Habit _habit(
  String id, {
  String? title,
  bool reminder = true,
  int hour = 7,
  int targetPerDay = 1,
  HabitFrequency frequency = HabitFrequency.daily,
  List<int> weeklyDays = const [],
  DateTime? start,
  DateTime? end,
  bool archived = false,
  DateTime? progressDate,
  int progressCount = 0,
}) {
  return Habit(
    id: id,
    title: title ?? id,
    frequency: frequency,
    weeklyDays: weeklyDays,
    targetPerDay: targetPerDay,
    reminderEnabled: reminder,
    reminderHour: hour,
    reminderMinute: 0,
    archived: archived,
    createdAt: DateTime(2026, 9, 1),
    updatedAt: DateTime(2026, 9, 1),
    startDate: start ?? DateTime(2026, 9, 1),
    endDate: end,
    progressDate: progressDate,
    progressCount: progressCount,
  );
}

List<EveningCheckInEntry> _plan(
  List<Habit> habits, {
  Set<String> doneToday = const {},
  DateTime? now,
  int minute = _evening,
}) =>
    EveningCheckInPlanner.plan(
      habits,
      doneToday: doneToday,
      minute: minute,
      now: now ?? _now,
    );

List<String> _titles(EveningCheckInEntry entry) =>
    entry.pending.map((h) => h.id).toList();

void main() {
  group('EveningCheckInPlanner', () {
    test('one check-in a day for a week, at the check-in time', () {
      final entries = _plan([_habit('water')]);

      expect(entries, hasLength(EveningCheckIn.days));
      expect(entries.first.at, DateTime(2026, 10, 1, 20));
      expect(entries.last.at, DateTime(2026, 10, 7, 20));
      expect(entries.map((e) => e.id).toSet(), hasLength(7));
      expect(entries.first.id, ReminderIds.evening(DateTime(2026, 10, 1)));
    });

    test('a habit done today drops out of tonight only', () {
      final entries = _plan(
        [_habit('water'), _habit('read')],
        doneToday: {'water'},
      );

      expect(_titles(entries[0]), ['read']);
      expect(_titles(entries[1]), ['water', 'read']);
    });

    test('nothing pending tonight: no check-in tonight', () {
      final entries = _plan([_habit('water')], doneToday: {'water'});

      expect(entries.first.at, DateTime(2026, 10, 2, 20));
      expect(entries, hasLength(EveningCheckIn.days - 1));
    });

    test('after the check-in time, today is skipped', () {
      final entries = _plan(
        [_habit('water')],
        now: DateTime(2026, 10, 1, 20, 30),
      );

      expect(entries.first.at, DateTime(2026, 10, 2, 20));
    });

    test('only habits with a reminder before the check-in time', () {
      final entries = _plan([
        _habit('morning', hour: 7),
        _habit('late', hour: 21),
        _habit('exactly', hour: 20),
        _habit('none', reminder: false),
        _habit('archived', archived: true),
      ]);

      expect(_titles(entries.first), ['morning']);
    });

    test('no habit with a reminder: nothing scheduled', () {
      expect(_plan([_habit('a', reminder: false)]), isEmpty);
      expect(_plan(const []), isEmpty);
    });

    test('follows each habit schedule (weekdays, start, end)', () {
      final entries = _plan([
        // Mondays only: 5 Oct.
        _habit(
          'monday',
          frequency: HabitFrequency.weekly,
          weeklyDays: const [DateTime.monday],
        ),
        // Starts Saturday 3 Oct.
        _habit('later', start: DateTime(2026, 10, 3)),
        // Ends Friday 2 Oct.
        _habit('ending', end: DateTime(2026, 10, 2)),
      ]);

      final byDay = {for (final e in entries) e.at.day: _titles(e)};
      expect(byDay[1], ['ending']);
      expect(byDay[2], ['ending']);
      expect(byDay[3], ['later']);
      expect(byDay[5], ['monday', 'later']);
    });

    test("today's steps toward a daily target, not other days'", () {
      final entries = _plan([
        _habit(
          'water',
          targetPerDay: 8,
          progressDate: DateTime(2026, 10, 1, 9),
          progressCount: 3,
        ),
      ]);

      expect(entries[0].todayCounts, {'water': 3});
      expect(entries[1].todayCounts, isEmpty);
    });

    test('steps from an earlier day count as 0', () {
      final entries = _plan([
        _habit(
          'water',
          targetPerDay: 8,
          progressDate: DateTime(2026, 9, 30),
          progressCount: 5,
        ),
      ]);

      expect(entries[0].todayCounts, {'water': 0});
    });
  });

  group('EveningCheckInEntry text', () {
    EveningCheckInEntry entry(List<Habit> pending,
            [Map<String, int> counts = const {}]) =>
        EveningCheckInEntry(
          id: 1,
          at: DateTime(2026, 10, 1, 20),
          pending: pending,
          todayCounts: counts,
        );

    test('one habit: its name, with a Done hint', () {
      final e = entry([_habit('w', title: 'Read')]);

      expect(e.single?.id, 'w');
      expect(e.title, 'Read');
      expect(e.body, 'Still pending today. Tap Done to tick it off.');
    });

    test('one daily-target habit: progress and a +1 hint', () {
      final e = entry(
        [_habit('w', title: 'Drink water', targetPerDay: 8)],
        {'w': 3},
      );

      expect(e.body, 'Still pending today (3/8). Tap +1 to log one.');
    });

    test('several habits: count and names', () {
      final e = entry([
        _habit('a', title: 'Walk'),
        _habit('b', title: 'Read'),
      ]);

      expect(e.single, isNull);
      expect(e.title, '2 habits still pending');
      expect(e.body, 'Walk and Read. There is still time today.');
    });

    test('more than three habits are summarised', () {
      final e = entry([
        for (final t in ['A', 'B', 'C', 'D', 'E']) _habit(t, title: t),
      ]);

      expect(e.title, '5 habits still pending');
      expect(e.body, 'A, B, C and 2 more. There is still time today.');
    });
  });

  group('payloads', () {
    NotificationResponse done(String? payload) => NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotificationAction,
          actionId: ReminderActions.doneActionId,
          payload: payload,
        );

    test("a one-habit check-in's Done completes that habit", () {
      expect(
        ReminderActions.habitIdFor(done(ReminderIds.eveningPayload('h1'))),
        'h1',
      );
    });

    test('a several-habit check-in carries no habit', () {
      expect(
        ReminderActions.habitIdFor(done(ReminderIds.eveningPayload())),
        isNull,
      );
    });

    test("check-ins don't match a habit's reminder payload", () {
      // cancelHabitReminder() matches habit payloads exactly; it must
      // never remove a check-in.
      expect(
        ReminderIds.eveningPayload('h1') == ReminderIds.payload('h1'),
        isFalse,
      );
      expect(
        ReminderIds.payload('h1')
            .startsWith(ReminderIds.eveningPayloadPrefix),
        isFalse,
      );
    });
  });

  group('settings', () {
    test('on at 8:00 PM by default', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      expect(EveningCheckIn.enabledIn(preferences), isTrue);
      expect(EveningCheckIn.minuteIn(preferences), 20 * 60);
    });

    test('stored values, invalid time falls back', () async {
      SharedPreferences.setMockInitialValues({
        EveningCheckIn.enabledKey: false,
        EveningCheckIn.minuteKey: 21 * 60 + 30,
      });
      var preferences = await SharedPreferences.getInstance();
      expect(EveningCheckIn.enabledIn(preferences), isFalse);
      expect(EveningCheckIn.minuteIn(preferences), 21 * 60 + 30);

      SharedPreferences.setMockInitialValues({
        EveningCheckIn.minuteKey: 24 * 60,
      });
      preferences = await SharedPreferences.getInstance();
      expect(EveningCheckIn.minuteIn(preferences), 20 * 60);
    });
  });
}
