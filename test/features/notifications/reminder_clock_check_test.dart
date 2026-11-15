import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:streak_calculator_flutter/features/habits/domain/models/habit.dart';
import 'package:streak_calculator_flutter/features/notifications/domain/services/reminder_actions.dart';
import 'package:streak_calculator_flutter/features/notifications/domain/services/reminder_clock_check.dart';

void main() {
  final noon = DateTime(2026, 11, 20, 12);

  String? reason({
    String? storedZone = 'Asia/Kolkata',
    DateTime? storedAt,
    String zone = 'Asia/Kolkata',
    DateTime? now,
  }) =>
      ReminderClockCheck.reasonToReschedule(
        storedZone: storedZone,
        storedCheckedAtMs: (storedAt ?? noon).millisecondsSinceEpoch,
        zone: zone,
        now: now ?? noon,
      );

  group('ReminderClockCheck.reasonToReschedule', () {
    test('same zone, clock moving forward: nothing to do', () {
      expect(reason(now: noon.add(const Duration(days: 3))), isNull);
    });

    test('time zone changed (travel)', () {
      expect(
        reason(zone: 'Europe/London'),
        'time zone changed: Asia/Kolkata -> Europe/London',
      );
    });

    test('clock set back by more than an hour', () {
      expect(
        reason(now: noon.subtract(const Duration(days: 3))),
        'clock moved back',
      );
    });

    test('a small correction back is ignored', () {
      expect(reason(now: noon.subtract(const Duration(minutes: 5))), isNull);
    });

    test('first check after the update: nothing stored, nothing to do', () {
      expect(
        ReminderClockCheck.reasonToReschedule(
          storedZone: null,
          storedCheckedAtMs: null,
          zone: 'Europe/London',
          now: noon,
        ),
        isNull,
      );
    });
  });

  group('ReminderClockCheck check / record', () {
    test('a change is reported until it is recorded', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      expect(
        ReminderClockCheck.check(prefs, zone: 'Asia/Kolkata', now: noon),
        isNull,
      );
      await ReminderClockCheck.record(prefs, zone: 'Asia/Kolkata', now: noon);

      // Travelled: reported, and again if the reschedule failed and
      // nothing was recorded.
      for (var i = 0; i < 2; i++) {
        expect(
          ReminderClockCheck.check(prefs, zone: 'Asia/Dubai', now: noon),
          isNotNull,
        );
      }

      await ReminderClockCheck.record(prefs, zone: 'Asia/Dubai', now: noon);
      expect(
        ReminderClockCheck.check(prefs, zone: 'Asia/Dubai', now: noon),
        isNull,
      );
    });
  });

  group('ReminderActions.stepProgressBody (+1 keeps the reminder)', () {
    final now = DateTime.now();

    Habit water({int count = 3, int target = 8, bool done = false}) => Habit(
          id: 'water',
          title: 'Drink water',
          targetPerDay: target,
          progressCount: count,
          progressDate: now,
          completedToday: done,
          createdAt: DateTime(2026, 9, 1),
          updatedAt: DateTime(2026, 9, 1),
          startDate: DateTime(2026, 9, 1),
        );

    test('target not reached: the new count with +1', () {
      expect(
        ReminderActions.stepProgressBody(water(count: 3)),
        'Still pending today (3/8). Tap +1 to log one.',
      );
    });

    test('last step: nothing to put back', () {
      expect(
        ReminderActions.stepProgressBody(water(count: 8, done: true)),
        isNull,
      );
    });

    test('a habit without a daily target (Done button): nothing', () {
      expect(
        ReminderActions.stepProgressBody(water(count: 0, target: 1)),
        isNull,
      );
    });
  });
}
