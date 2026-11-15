import 'package:streak_calculator_flutter/core/utils/app_logger.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
// latest_all (not latest): includes legacy zone names such as
// "Asia/Calcutta", which many Android devices still report. With the
// smaller database those lookups failed and reminders fell back to UTC
// (5h30m late in India).
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../../milestones/domain/comeback_reminder.dart';
import 'evening_check_in.dart';
import 'reminder_actions.dart';
import 'reminder_schedule.dart';

class NotificationService {
  NotificationService();

  final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();

  static const String _channelId = 'habit_reminders';
  static const String _channelName = 'Habit Reminders';
  static const String _channelDescription =
      'Reminders for your habits';

  static const int _testNotificationId = 999999;

  /// The in-app "Habit Reminders" switch (Settings → Notifications).
  /// Missing means on: reminders are already opt-in per habit.
  static const String remindersEnabledKey = 'notifications_enabled';

  /// Whether the user has left habit reminders switched on in the app.
  static Future<bool> remindersSwitchedOn() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(remindersEnabledKey) ?? true;
  }

  /// iOS categories that attach the Done / +1 button.
  static final List<DarwinNotificationCategory> _darwinCategories = [
    DarwinNotificationCategory(
      ReminderActions.iosDoneCategory,
      actions: [
        DarwinNotificationAction.plain(
          ReminderActions.doneActionId,
          ReminderActions.doneLabel,
        ),
      ],
    ),
    DarwinNotificationCategory(
      ReminderActions.iosStepCategory,
      actions: [
        DarwinNotificationAction.plain(
          ReminderActions.doneActionId,
          ReminderActions.stepLabel,
        ),
      ],
    ),
  ];

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _notifications.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

  /// Whether the OS (Android or iOS) currently allows this app to post
  /// notifications.
  Future<bool> isPermissionGranted() async {
    final android = _android;
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }

    final ios = _ios;
    if (ios != null) {
      final options = await ios.checkPermissions();
      return options?.isEnabled ?? false;
    }

    return false;
  }

  /// Shows the OS permission prompt (Android 13+ / iOS). Once the user
  /// has answered, iOS never prompts again and just returns the answer.
  Future<void> _requestPlatformPermission() async {
    final android = _android;
    if (android != null) {
      final result = await android.requestNotificationsPermission();
      AppLogger.log('Android permission request result: $result');
      return;
    }

    final ios = _ios;
    if (ios != null) {
      final result = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      AppLogger.log('iOS permission request result: $result');
    }
  }

  // =========================================================
  // Initialize
  // =========================================================

  /// [onNotificationResponse] handles taps the app's UI receives
  /// (iOS buttons and taps while the app runs); Done / +1 taps that
  /// arrive without the UI go to [onReminderActionInBackground].
  Future<void> initialize({
    DidReceiveNotificationResponseCallback? onNotificationResponse,
  }) async {
    AppLogger.log('========================================');
    AppLogger.log('NOTIFICATION SERVICE INITIALIZE');
    AppLogger.log('========================================');

    // Initialize timezone database.
    tz.initializeTimeZones();

    // Use the device's actual timezone so reminders fire at the
    // time the user picked in their own local time, not IST.
    await refreshLocalTimeZone();

    AppLogger.log(
      'Timezone: ${tz.local.name}',
    );

    AppLogger.log(
      'Current TZ time: ${tz.TZDateTime.now(tz.local)}',
    );

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // Permission is requested below (and from Settings → Notifications),
    // not by the plugin during initialize().
    final darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: _darwinCategories,
    );

    final settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse:
          onReminderActionInBackground,
    );

    AppLogger.log(
      'Plugin initialized: true',
    );

    await _android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.high,
      ),
    );

    await _android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _encouragementChannelId,
        _encouragementChannelName,
        description: _encouragementChannelDescription,
      ),
    );

    AppLogger.log(
      'Notification channel created: $_channelId',
    );

    final enabled = await isPermissionGranted();

    AppLogger.log(
      'Notifications enabled BEFORE permission request: $enabled',
    );

    if (!enabled) {
      await _requestPlatformPermission();
    }

    final enabledAfter = await isPermissionGranted();

    AppLogger.log(
      'Notifications enabled AFTER permission request: '
          '$enabledAfter',
    );

    if (enabledAfter) {
      AppLogger.log(
        'NOTIFICATION PERMISSION: GRANTED',
      );
    } else {
      AppLogger.log(
        'NOTIFICATION PERMISSION: DENIED',
      );
    }

    AppLogger.log(
      '========================================',
    );
    AppLogger.log(
      'NOTIFICATION INITIALIZATION SUCCESS',
    );
    AppLogger.log(
      '========================================',
    );
  }

  // =========================================================
  // Permission
  // =========================================================

  Future<bool> requestPermission() async {
    AppLogger.log(
      '========================================',
    );
    AppLogger.log(
      'REQUEST NOTIFICATION PERMISSION',
    );
    AppLogger.log(
      '========================================',
    );

    if (_android == null && _ios == null) {
      AppLogger.log(
        'No Android/iOS notification implementation',
      );

      return false;
    }

    await _requestPlatformPermission();

    final enabled = await isPermissionGranted();

    AppLogger.log(
      'Notifications enabled: $enabled',
    );

    return enabled;
  }

  // =========================================================
  // Test Notification
  // =========================================================

  Future<void> showNow() async {
    AppLogger.log(
      '========================================',
    );
    AppLogger.log(
      'SHOW TEST NOTIFICATION',
    );
    AppLogger.log(
      '========================================',
    );

    final details = _habitNotificationDetails();

    await _notifications.show(
      _testNotificationId,
      'StreakFlow',
      'This is a test notification.',
      details,
    );

    AppLogger.log(
      'TEST NOTIFICATION SENT',
    );
  }

  // =========================================================
  // Schedule Habit Reminder
  // =========================================================

  /// Replaces a habit's reminders with [entries] (see ReminderPlanner).
  ///
  /// Existing reminders for the habit are cancelled first, so an empty
  /// [entries] list just removes them (e.g. the habit has ended).
  Future<void> scheduleHabitReminder({
    required String habitId,
    required String habitTitle,
    required List<ReminderEntry> entries,
    int targetPerDay = 1,
  }) async {
    AppLogger.log(
      '========================================',
    );
    AppLogger.log(
      'SCHEDULE HABIT REMINDER',
    );
    AppLogger.log(
      '========================================',
    );

    AppLogger.log(
      'Habit ID   : $habitId',
    );

    AppLogger.log(
      'Habit      : $habitTitle',
    );

    AppLogger.log(
      'Reminders  : ${entries.length}',
    );

    AppLogger.log(
      'Timezone   : ${tz.local.name}',
    );

    AppLogger.log(
      'TZ Now     : ${tz.TZDateTime.now(tz.local)}',
    );

    final notificationsEnabled = await isPermissionGranted();

    AppLogger.log(
      'Notifications enabled: $notificationsEnabled',
    );

    if (!notificationsEnabled) {
      AppLogger.log(
        'NOTIFICATION DISABLED -> NOT SCHEDULING',
      );

      return;
    }

    // The user switched habit reminders off in the app.
    if (!await remindersSwitchedOn()) {
      AppLogger.log(
        'REMINDERS SWITCHED OFF IN APP -> NOT SCHEDULING',
      );

      return;
    }

    // =======================================================
    // STEP 1: Cancel existing notifications for this habit
    // =======================================================

    AppLogger.log(
      'STEP 1: Cancelling existing reminder...',
    );

    await cancelHabitReminder(habitId);

    AppLogger.log(
      'STEP 1: Existing reminder cancelled.',
    );

    // =======================================================
    // STEP 2: Schedule the planned reminders
    // =======================================================

    if (entries.isEmpty) {
      AppLogger.log(
        'STEP 2: Nothing to schedule (no upcoming occurrence).',
      );

      return;
    }

    AppLogger.log(
      'STEP 2: Scheduling ${entries.length} reminder(s)...',
    );

    for (final entry in entries) {
      await _scheduleEntry(
        habitId: habitId,
        habitTitle: habitTitle,
        entry: entry,
        countsSteps: targetPerDay > 1,
      );
    }

    AppLogger.log(
      'STEP 2: Reminders scheduled successfully.',
    );

    await _printPendingNotifications();
  }

  // =========================================================
  // Single Planned Reminder
  // =========================================================

  Future<void> _scheduleEntry({
    required String habitId,
    required String habitTitle,
    required ReminderEntry entry,
    required bool countsSteps,
  }) async {
    final scheduledDate = tz.TZDateTime(
      tz.local,
      entry.at.year,
      entry.at.month,
      entry.at.day,
      entry.at.hour,
      entry.at.minute,
    );

    AppLogger.log(
      'Reminder   : id ${entry.id}, slot ${entry.slot}, '
          '$scheduledDate, repeat ${entry.repeat.name}',
    );

    await _notifications.zonedSchedule(
      entry.id,
      habitTitle,
      'Time to complete your habit.',
      scheduledDate,
      _habitNotificationDetails(withDoneAction: true, countsSteps: countsSteps),
      androidScheduleMode:
      AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: switch (entry.repeat) {
        ReminderRepeat.none => null,
        ReminderRepeat.daily => DateTimeComponents.time,
        ReminderRepeat.weekly => DateTimeComponents.dayOfWeekAndTime,
        ReminderRepeat.monthly => DateTimeComponents.dayOfMonthAndTime,
      },
      payload: ReminderIds.payload(habitId),
    );
  }

  // =========================================================
  // Evening Check-in
  // =========================================================

  /// Replaces the scheduled evening check-ins with [entries] (see
  /// EveningCheckIn). An empty list just removes them.
  Future<void> scheduleEveningCheckIns(
    List<EveningCheckInEntry> entries,
  ) async {
    await cancelEveningCheckIns();

    if (entries.isEmpty ||
        !await isPermissionGranted() ||
        !await remindersSwitchedOn()) {
      AppLogger.log(
        '[EveningCheckIn] Nothing scheduled '
        '(${entries.length} planned, reminders off or none pending)',
      );
      return;
    }

    for (final entry in entries) {
      final single = entry.single;

      await _notifications.zonedSchedule(
        entry.id,
        entry.title,
        entry.body,
        tz.TZDateTime(
          tz.local,
          entry.at.year,
          entry.at.month,
          entry.at.day,
          entry.at.hour,
          entry.at.minute,
        ),
        _habitNotificationDetails(
          withDoneAction: single != null,
          countsSteps: (single?.targetPerDay ?? 1) > 1,
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: ReminderIds.eveningPayload(single?.id),
      );
    }

    AppLogger.log(
      '[EveningCheckIn] Scheduled ${entries.length}: $entries',
    );
  }

  /// Cancels every scheduled evening check-in.
  Future<void> cancelEveningCheckIns() async {
    final pending = await _notifications.pendingNotificationRequests();
    for (final request in pending) {
      if (request.payload?.startsWith(ReminderIds.eveningPayloadPrefix) ??
          false) {
        await _notifications.cancel(request.id);
      }
    }
  }

  // =========================================================
  // Milestones & encouragement
  // =========================================================

  /// Separate channel, so people can mute these and keep reminders.
  static const String _encouragementChannelId = 'milestones';
  static const String _encouragementChannelName = 'Milestones & encouragement';
  static const String _encouragementChannelDescription =
      'Streak milestones and a nudge after a few days away';

  NotificationDetails get _encouragementDetails => const NotificationDetails(
        android: AndroidNotificationDetails(
          _encouragementChannelId,
          _encouragementChannelName,
          channelDescription: _encouragementChannelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
        ),
      );

  /// "🔥 7-day streak!" after a reminder's Done button completed a
  /// milestone (the app isn't open to celebrate it).
  Future<void> showMilestone({
    required String habitId,
    required String habitTitle,
    required int days,
  }) async {
    if (!await isPermissionGranted() || !await remindersSwitchedOn()) return;

    await _notifications.show(
      ReminderIds.milestone(habitId, days),
      '🔥 $days-day streak!',
      '$habitTitle: $days days in a row. Open StreakFlow to share it.',
      _encouragementDetails,
      payload: ReminderIds.milestonePayload,
    );
  }

  /// Reads the device's time zone and makes it `tz.local` (UTC if it
  /// can't be read). It can change while the app is running (travel, or
  /// the user changing it), so this runs again on resume, not only at
  /// startup. Returns the zone's name. Needs `tz.initializeTimeZones()`.
  Future<String> refreshLocalTimeZone() async {
    try {
      final deviceTimezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(deviceTimezone.identifier));
    } catch (error) {
      AppLogger.log(
        'Failed to resolve device timezone, falling back to UTC: $error',
      );
      tz.setLocalLocation(tz.UTC);
    }
    return tz.local.name;
  }

  /// Puts a reminder back after its +1 button (which dismisses it) when
  /// the daily target isn't reached yet, with the new count and the +1
  /// button, silently. Same [id] and [payload] as the tapped reminder.
  Future<void> showStepProgress({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) async {
    await _notifications.show(
      id,
      title,
      body,
      _habitNotificationDetails(
        withDoneAction: true,
        countsSteps: true,
        silent: true,
      ),
      payload: payload,
    );
  }

  /// Removes "🔥 N-day streak!" notifications from the shade once the app
  /// has celebrated them (they only exist to bring the user to the
  /// celebration). Never throws.
  Future<void> clearMilestoneNotifications() async {
    try {
      final active = await _notifications.getActiveNotifications();
      for (final notification in active) {
        if (isMilestoneNotification(notification)) {
          await _notifications.cancel(notification.id!);
        }
      }
    } catch (error) {
      AppLogger.log('[Notification] could not clear milestones: $error');
    }
  }

  /// Whether [notification] is a milestone alert. Android doesn't report
  /// payloads, so it's the encouragement channel minus the comeback
  /// reminder; iOS reports the payload but no channel.
  static bool isMilestoneNotification(ActiveNotification notification) {
    final id = notification.id;
    if (id == null) return false;
    if (notification.payload == ReminderIds.milestonePayload) return true;
    return notification.channelId == _encouragementChannelId &&
        id != ReminderIds.comeback;
  }

  /// Replaces the comeback reminder (see ComebackReminder) with one at
  /// [at].
  Future<void> scheduleComebackReminder(DateTime at) async {
    await cancelComebackReminder();
    if (!await isPermissionGranted() || !await remindersSwitchedOn()) return;

    await _notifications.zonedSchedule(
      ReminderIds.comeback,
      ComebackReminder.title,
      ComebackReminder.body,
      tz.TZDateTime(tz.local, at.year, at.month, at.day, at.hour, at.minute),
      _encouragementDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: ReminderIds.comebackPayload,
    );
  }

  Future<void> cancelComebackReminder() =>
      _notifications.cancel(ReminderIds.comeback);

  /// Minimal setup for scheduling from the background isolate that
  /// handles Done / +1 taps: time zone and plugin, no permission
  /// prompts (no UI there).
  Future<void> initializeInBackground() async {
    tz.initializeTimeZones();
    await refreshLocalTimeZone();

    await _notifications.initialize(
      InitializationSettings(
        android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: _darwinCategories,
        ),
      ),
      onDidReceiveBackgroundNotificationResponse:
          onReminderActionInBackground,
    );
  }

  // =========================================================
  // Notification Details
  // =========================================================

  /// [withDoneAction] adds the Done button ("+1" when [countsSteps],
  /// for habits with a daily target). The button completes the habit
  /// without opening the app and dismisses the notification.
  ///
  /// [silent]: no sound, vibration or pop-up (an update the user just
  /// caused, such as the count after a +1).
  NotificationDetails _habitNotificationDetails({
    bool withDoneAction = false,
    bool countsSteps = false,
    bool silent = false,
  }) {
    final label =
        countsSteps ? ReminderActions.stepLabel : ReminderActions.doneLabel;

    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        playSound: !silent,
        enableVibration: !silent,
        silent: silent,
        actions: withDoneAction
            ? [
                AndroidNotificationAction(
                  ReminderActions.doneActionId,
                  label,
                  cancelNotification: true,
                ),
              ]
            : null,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: !silent,
        presentBanner: !silent,
        presentList: true,
        presentSound: !silent,
        categoryIdentifier: !withDoneAction
            ? null
            : countsSteps
                ? ReminderActions.iosStepCategory
                : ReminderActions.iosDoneCategory,
      ),
    );
  }

  // =========================================================
  // Cancel Habit Reminder
  // =========================================================

  /// Cancels every reminder of a habit: the repeating reminder of each
  /// slot, plus any one-off (end-dated) reminders tagged with the
  /// habit's payload.
  Future<void> cancelHabitReminder(
      String habitId,
      ) async {
    for (var slot = 0; slot < ReminderIds.maxSlots; slot++) {
      await _notifications.cancel(
        ReminderIds.recurring(habitId, slot),
      );
    }

    final payload = ReminderIds.payload(habitId);
    final pending =
        await _notifications.pendingNotificationRequests();

    var cancelledOneOff = 0;
    for (final request in pending) {
      if (request.payload == payload) {
        await _notifications.cancel(request.id);
        cancelledOneOff++;
      }
    }

    AppLogger.log(
      'Cancelled reminders for $habitId '
      '(${ReminderIds.maxSlots} slots, $cancelledOneOff one-off)',
    );

    AppLogger.log(
      'Habit reminder cancellation completed.',
    );
  }

  // =========================================================
  // Cancel All
  // =========================================================

  Future<void> cancelAll() async {
    AppLogger.log(
      'Cancelling ALL notifications',
    );

    await _notifications.cancelAll();

    AppLogger.log(
      'All notifications cancelled.',
    );
  }

  // =========================================================
  // Debug: Pending Notifications
  // =========================================================

  Future<void> _printPendingNotifications() async {
    final pending =
    await _notifications.pendingNotificationRequests();

    AppLogger.log(
      '========================================',
    );

    AppLogger.log(
      'PENDING NOTIFICATIONS: ${pending.length}',
    );

    for (final notification in pending) {
      AppLogger.log(
        'Pending ID    : ${notification.id}',
      );

      AppLogger.log(
        'Pending title : ${notification.title}',
      );

      AppLogger.log(
        'Pending body  : ${notification.body}',
      );
    }

    AppLogger.log(
      '========================================',
    );
  }
}