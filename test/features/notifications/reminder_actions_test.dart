import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:streak_calculator_flutter/features/habits/domain/usecases/complete_habit_usecase.dart';
import 'package:streak_calculator_flutter/features/notifications/domain/services/reminder_actions.dart';
import 'package:streak_calculator_flutter/features/notifications/domain/services/reminder_schedule.dart';

NotificationResponse _tap({String? actionId, String? payload}) =>
    NotificationResponse(
      notificationResponseType: actionId == null
          ? NotificationResponseType.selectedNotification
          : NotificationResponseType.selectedNotificationAction,
      actionId: actionId,
      payload: payload,
    );

class _FakeCompleteHabit implements CompleteHabitUseCase {
  _FakeCompleteHabit({this.error});

  final Object? error;
  final completed = <String>[];

  @override
  Future<void> call(
    String habitId, {
    DateTime? date,
    int durationMinutes = 0,
    String notes = '',
  }) async {
    if (error != null) throw error!;
    completed.add(habitId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  group('habitIdFor', () {
    test('Done tap on a habit reminder gives the habit id', () {
      final response = _tap(
        actionId: ReminderActions.doneActionId,
        payload: ReminderIds.payload('abc-123'),
      );

      expect(ReminderActions.habitIdFor(response), 'abc-123');
    });

    test('tapping the notification body completes nothing', () {
      final response = _tap(payload: ReminderIds.payload('abc-123'));

      expect(ReminderActions.habitIdFor(response), isNull);
    });

    test('other actions and the test notification are ignored', () {
      expect(
        ReminderActions.habitIdFor(
          _tap(actionId: 'other', payload: ReminderIds.payload('abc')),
        ),
        isNull,
      );
      expect(
        ReminderActions.habitIdFor(
          _tap(actionId: ReminderActions.doneActionId),
        ),
        isNull,
      );
      expect(
        ReminderActions.habitIdFor(
          _tap(actionId: ReminderActions.doneActionId, payload: 'habit:'),
        ),
        isNull,
      );
    });
  });

  group('complete', () {
    test('completes the habit', () async {
      final useCase = _FakeCompleteHabit();

      expect(await ReminderActions.complete('h1', useCase), isTrue);
      expect(useCase.completed, ['h1']);
    });

    test('a habit not due today is reported, not thrown', () async {
      final useCase = _FakeCompleteHabit(
        error: Exception('This habit is not scheduled for this date.'),
      );

      expect(await ReminderActions.complete('h1', useCase), isFalse);
    });
  });

  group('pending refresh flag', () {
    test('is taken once', () async {
      SharedPreferences.setMockInitialValues({
        ReminderActions.pendingRefreshKey: true,
      });
      final preferences = await SharedPreferences.getInstance();

      expect(await ReminderActions.takePendingRefresh(preferences), isTrue);
      expect(await ReminderActions.takePendingRefresh(preferences), isFalse);
    });

    test('is off by default', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      expect(await ReminderActions.takePendingRefresh(preferences), isFalse);
    });
  });
}
