import 'package:streak_calculator_flutter/core/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/storage/shared_preferences_provider.dart';
import 'features/habits/presentation/providers/habit_command_provider.dart';
import 'features/habits/presentation/providers/habit_repository_provider.dart';
import 'features/notifications/domain/services/reminder_actions.dart';
import 'features/notifications/presentation/providers/notification_service_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inter ships in assets/google_fonts/: never fetch fonts from Google at
  // runtime (works offline, and the app makes no font requests).
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/google_fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['google_fonts'], license);
  });

  AppLogger.log('========================================');
  AppLogger.log('APP START');
  AppLogger.log('========================================');

  // SharedPreferences backs the Premium entitlement cache. If it cannot
  // be loaded the app still starts (the user is treated as Free).
  SharedPreferences? preferences;
  try {
    preferences = await SharedPreferences.getInstance();
  } catch (error) {
    AppLogger.log('SharedPreferences unavailable: $error');
  }

  // Create a single ProviderContainer for the entire application.
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
    ],
  );

  await _watchReminderActions(container, preferences);

  try {
    // ------------------------------------------------------------
    // Notification Service
    // ------------------------------------------------------------

    final notificationService =
    container.read(notificationServiceProvider);

    AppLogger.log('NotificationService obtained');

    await notificationService.initialize(
      onNotificationResponse: (response) =>
          _onNotificationResponse(container, response),
    );

    AppLogger.log('NotificationService.initialize() completed');

    // ------------------------------------------------------------
    // Notification Provider
    // ------------------------------------------------------------

    final notificationProviderNotifier =
    container.read(notificationProvider.notifier);

    AppLogger.log('NotificationProvider obtained');

    await notificationProviderNotifier.initialize();

    AppLogger.log('NotificationProvider.initialize() completed');

    AppLogger.log('========================================');
    AppLogger.log('NOTIFICATION STARTUP COMPLETED');
    AppLogger.log('========================================');

    // ------------------------------------------------------------
    // Start Flutter application
    // ------------------------------------------------------------

    runApp(
      UncontrolledProviderScope(
        container: container,
        child: const StreakCalculatorApp(),
      ),
    );
  } catch (error, stackTrace) {
    AppLogger.log('========================================');
    AppLogger.log('STARTUP ERROR');
    AppLogger.log('$error');
    AppLogger.log('$stackTrace');
    AppLogger.log('========================================');

    // Still start the application if notification initialization
    // fails. The app should not become unusable just because
    // notifications could not initialize.
    runApp(
      UncontrolledProviderScope(
        container: container,
        child: const StreakCalculatorApp(),
      ),
    );
  }
}
/// A reminder's Done / +1 button tapped while the app's UI handles it
/// (iOS, or the app is running): complete through the app so its
/// screens update at once.
Future<void> _onNotificationResponse(
  ProviderContainer container,
  NotificationResponse response,
) async {
  final habitId = ReminderActions.habitIdFor(response);
  if (habitId == null) return;

  await container
      .read(habitCommandNotifierProvider.notifier)
      .completeHabit(habitId);

  // +1 below the daily target: put the reminder back with the new count.
  await restoreStepReminder(
    response,
    habitId,
    container.read(habitRepositoryProvider),
    container.read(notificationServiceProvider),
  );
}

/// Done / +1 taps handled in the background write straight to the
/// database and leave a flag; reload the screens when the app is shown
/// again.
Future<void> _watchReminderActions(
  ProviderContainer container,
  SharedPreferences? preferences,
) async {
  if (preferences == null) return;

  // A cold start loads fresh data anyway: just clear any old flag.
  await ReminderActions.takePendingRefresh(preferences);

  // Registers itself with the binding and lives as long as the app.
  AppLifecycleListener(
    onResume: () async {
      if (await ReminderActions.takePendingRefresh(preferences)) {
        AppLogger.log('Reminder action completed a habit: refreshing');
        container.read(habitCommandNotifierProvider.notifier).refreshViews();
      }
    },
  );
}
