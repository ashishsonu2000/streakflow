import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:streak_calculator_flutter/features/achievements/domain/enums/achievement_type.dart';
import 'package:streak_calculator_flutter/features/achievements/domain/models/achievement.dart';
import 'package:streak_calculator_flutter/features/milestones/domain/achievement_celebrations.dart';
import 'package:streak_calculator_flutter/features/milestones/domain/comeback_reminder.dart';
import 'package:streak_calculator_flutter/features/milestones/domain/streak_milestones.dart';
import 'package:streak_calculator_flutter/features/notifications/domain/services/notification_service.dart';
import 'package:streak_calculator_flutter/features/notifications/domain/services/reminder_schedule.dart';
import 'package:streak_calculator_flutter/features/sharing/domain/share_moment.dart';

Achievement _achievement(AchievementType type, {bool unlocked = true}) =>
    Achievement(
      type: type,
      title: type.name,
      description: 'desc ${type.name}',
      icon: Icons.star,
      unlocked: unlocked,
      progress: unlocked ? 1 : 0.5,
      category: 'test',
      currentValue: 1,
      targetValue: 1,
    );

Future<SharedPreferences> _preferences([Map<String, Object> values = const {}]) {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

void main() {
  group('StreakMilestones.reached', () {
    test('crossing a milestone', () {
      expect(StreakMilestones.reached(2, 3), 3);
      expect(StreakMilestones.reached(6, 7), 7);
      expect(StreakMilestones.reached(29, 30), 30);
      expect(StreakMilestones.reached(364, 365), 365);
    });

    test('no milestone in between or when the streak did not grow', () {
      expect(StreakMilestones.reached(3, 4), isNull);
      expect(StreakMilestones.reached(0, 2), isNull);
      expect(StreakMilestones.reached(7, 7), isNull);
      expect(StreakMilestones.reached(8, 1), isNull);
    });

    test('a jump past several milestones counts the highest', () {
      expect(StreakMilestones.reached(1, 15), 14);
    });
  });

  group('MilestoneTracker', () {
    final day = DateTime(2026, 11, 12, 9);

    test('records a milestone once per day', () async {
      final preferences = await _preferences();

      Future<int?> record(DateTime now) => MilestoneTracker.record(
            preferences,
            habitId: 'h',
            previous: 6,
            current: 7,
            now: now,
          );

      expect(await record(day), 7);
      // Undo and complete again the same day.
      expect(await record(day.add(const Duration(hours: 3))), isNull);
      // The streak broke and came back to 7 another day.
      expect(await record(day.add(const Duration(days: 9))), 7);
    });

    test('other habits are tracked separately', () async {
      final preferences = await _preferences();
      for (final id in ['a', 'b']) {
        expect(
          await MilestoneTracker.record(
            preferences,
            habitId: id,
            previous: 2,
            current: 3,
            now: day,
          ),
          3,
        );
      }
    });

    test('pending milestones round-trip, titles may contain "|"', () async {
      final preferences = await _preferences();
      await MilestoneTracker.addPending(
        preferences,
        habitTitle: 'Read | 20 pages',
        days: 7,
      );
      await MilestoneTracker.addPending(
        preferences,
        habitTitle: 'Walk',
        days: 30,
      );

      final pending = await MilestoneTracker.takePending(preferences);
      expect(pending.map((m) => (m.habitTitle, m.days)), [
        ('Read | 20 pages', 7),
        ('Walk', 30),
      ]);
      expect(await MilestoneTracker.takePending(preferences), isEmpty);
    });

    test('milestone alerts are on by default', () async {
      expect(MilestoneTracker.alertsEnabledIn(await _preferences()), isTrue);
      expect(
        MilestoneTracker.alertsEnabledIn(
          await _preferences({MilestoneTracker.alertsKey: false}),
        ),
        isFalse,
      );
    });
  });

  group('AchievementCelebrations', () {
    test('first run: nothing celebrated, current unlocks remembered', () async {
      final preferences = await _preferences();
      final result = await AchievementCelebrations.take(preferences, [
        _achievement(AchievementType.firstCompletion),
        _achievement(AchievementType.streak3, unlocked: false),
      ]);

      expect(result, isNull);
      expect(
        AchievementCelebrations.seenIn(preferences),
        {AchievementType.firstCompletion},
      );
    });

    test('a newly unlocked achievement is celebrated once', () async {
      final preferences = await _preferences({
        AchievementCelebrations.seenKey: ['firstCompletion'],
      });
      final achievements = [
        _achievement(AchievementType.firstCompletion),
        _achievement(AchievementType.streak3),
      ];

      final first = await AchievementCelebrations.take(preferences, achievements);
      expect(first?.type, AchievementType.streak3);
      expect(
        await AchievementCelebrations.take(preferences, achievements),
        isNull,
      );
    });

    test('several at once: one celebration, all remembered', () async {
      final preferences = await _preferences({
        AchievementCelebrations.seenKey: <String>[],
      });
      final result = await AchievementCelebrations.take(preferences, [
        _achievement(AchievementType.completion500),
        _achievement(AchievementType.completion1000),
      ]);

      expect(result?.type, AchievementType.completion1000);
      expect(AchievementCelebrations.seenIn(preferences), hasLength(2));
    });
  });

  group('ComebackReminder', () {
    test('three days after the last open, at 7 PM', () {
      expect(
        ComebackReminder.fireTime(DateTime(2026, 11, 12, 23, 50)),
        DateTime(2026, 11, 15, 19),
      );
      // Across a month end.
      expect(
        ComebackReminder.fireTime(DateTime(2026, 11, 29, 8)),
        DateTime(2026, 12, 2, 19),
      );
    });

    test('on by default', () async {
      expect(ComebackReminder.enabledIn(await _preferences()), isTrue);
    });

    test('its id and payload never clash with reminders or check-ins', () {
      expect(ReminderIds.comebackPayload.startsWith('habit:'), isFalse);
      expect(
        ReminderIds.comebackPayload
            .startsWith(ReminderIds.eveningPayloadPrefix),
        isFalse,
      );
      expect(
        ReminderIds.milestone('h', 7),
        isNot(ReminderIds.milestone('h', 14)),
      );
    });
  });

  group('ShareMoment', () {
    test('streak: headline, text with the habit and store link', () {
      final moment = ShareMoment.streak(habitTitle: 'Read', days: 7);

      expect(moment.headline, '7-day streak');
      expect(moment.subtitle, '7 days in a row');
      expect(moment.shareText, contains('"Read"'));
      expect(
        moment.shareText,
        endsWith(
          'https://play.google.com/store/apps/details?id=com.codesapience.streakflow'
          '&referrer=utm_source%3Dstreakflow%26utm_medium%3Dshare'
          '%26utm_campaign%3Dstreak',
        ),
      );
      expect(moment.shareSubject, 'My 7-day streak on StreakFlow');
    });

    test('achievement: title, description and store link', () {
      final moment =
          ShareMoment.achievement(_achievement(AchievementType.streak7));

      expect(moment.kind, ShareMomentKind.achievement);
      expect(moment.days, isNull);
      expect(moment.shareText, contains('"streak7"'));
      expect(moment.shareText, contains('desc streak7'));
      expect(moment.shareText, endsWith(AppLinks.shared('achievement')));
      expect(moment.shareText, contains('utm_campaign%3Dachievement'));
    });
  });
  group('clearing milestone notifications', () {
    bool isMilestone({int? id, String? channelId, String? payload}) =>
        NotificationService.isMilestoneNotification(
          ActiveNotification(id: id, channelId: channelId, payload: payload),
        );

    test('Android: milestone channel, but not the comeback reminder', () {
      expect(isMilestone(id: 42, channelId: 'milestones'), isTrue);
      expect(
        isMilestone(id: ReminderIds.comeback, channelId: 'milestones'),
        isFalse,
      );
    });

    test('habit reminders and check-ins stay', () {
      expect(isMilestone(id: 42, channelId: 'habit_reminders'), isFalse);
      expect(isMilestone(id: 42), isFalse);
    });

    test('iOS: by payload', () {
      expect(isMilestone(id: 42, payload: ReminderIds.milestonePayload), isTrue);
      expect(
        isMilestone(id: 42, payload: ReminderIds.comebackPayload),
        isFalse,
      );
    });

    test('a notification without an id is left alone', () {
      expect(isMilestone(channelId: 'milestones'), isFalse);
    });
  });
}
