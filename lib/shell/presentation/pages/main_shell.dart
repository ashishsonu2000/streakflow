import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/ads/ad_providers.dart';
import '../../../core/billing/premium_store.dart';
import '../../../core/updates/app_update_service.dart';
import '../../../features/milestones/presentation/celebration_host.dart';
import '../../../features/milestones/presentation/milestone_providers.dart';
import '../../../features/notifications/presentation/providers/evening_check_in_provider.dart';
import '../../../features/notifications/presentation/providers/reminder_entitlement_sync.dart';
import '../../../features/calendar/presentation/pages/calendar_page.dart';
import '../../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../../features/habits/presentation/pages/habits_page.dart';
import '../../../features/habits/presentation/providers/streak_refresh_provider.dart';
import '../../../features/settings/presentation/pages/settings_page.dart';
import '../../../features/statistics/presentation/pages/statistics_page.dart';

import '../provider/navigation_provider.dart';
import '../widgets/app_bottom_navigation.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({
    super.key,
  });

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();

    // Back in the foreground: re-verify Premium if the last check is
    // old, recover a purchase whose result never arrived, and bring
    // streaks up to date if the day changed.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.read(premiumStoreProvider.notifier).onAppResumed();
        ref.read(streakRefresherProvider).refreshIfNewDay();
        _syncNotifications();
        _checkForUpdate();
      },
    );

    // Ads start only once the user reaches the main app (never during
    // splash or onboarding). Fire-and-forget: consent + SDK startup
    // run in the background and never block the UI; failures simply
    // leave ads unavailable.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // Re-verify Premium with Google Play (restore on reinstall,
        // detect expiry). Never blocks; offline keeps the cached state.
        ref.read(premiumStoreProvider.notifier).initialize();

        // Stored streaks only change on complete/undo; a missed day
        // must lower them too.
        ref.read(streakRefresherProvider).refreshIfNewDay();

        // Reschedule reminders once after updates that change how they
        // are scheduled, and keep extra (Premium) reminder times in line
        // with the plan.
        ref.read(reminderEntitlementSyncProvider);

        _syncNotifications();

        ref.read(adsControllerProvider.notifier).initialize();

        // A newer version on Play: a few seconds in, so it never lands
        // on top of the first frame or a startup celebration.
        Future.delayed(_updateCheckDelay, () {
          if (mounted) _checkForUpdate();
        });
      }
    });
  }

  static const _updateCheckDelay = Duration(seconds: 4);

  /// Google Play in-app updates (see AppUpdatePolicy for when a prompt
  /// shows). Never throws; nothing happens outside Play installs.
  Future<void> _checkForUpdate() async {
    await ref.read(appUpdateCoordinatorProvider).checkAndPrompt(
          onReadyToInstall: _showRestartForUpdate,
        );
  }

  /// A flexible update finished downloading: installing it restarts the
  /// app, so the user picks the moment. Shown again on the next resume
  /// if dismissed.
  void _showRestartForUpdate() {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('A new version of StreakFlow is ready.'),
        duration: const Duration(seconds: 10),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Restart',
          onPressed: () => ref.read(appUpdateCoordinatorProvider).install(),
        ),
      ),
    );
  }

  /// At startup and on resume. In order: first follow a time-zone or
  /// clock change (everything else schedules in the current zone), then
  /// the evening check-in for habits still pending (a new day, or habits
  /// done from a reminder) and the comeback reminder (the app was
  /// opened, so push it back).
  Future<void> _syncNotifications() async {
    await ref.read(reminderClockSyncProvider)();
    if (!mounted) return;
    await ref.read(syncEveningCheckInsProvider)();
    if (!mounted) return;
    await ref.read(syncComebackReminderProvider)();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentTab = ref.watch(navigationProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // Most tabs have no AppBar, so nothing sets the status bar icon
    // color for them; without this they stay light on a light surface.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiFor(theme.brightness),
      // Streak milestones and new achievements, with Share.
      child: CelebrationHost(
        child: Scaffold(
          backgroundColor: colors.surface,
          body: IndexedStack(
            index: currentTab.index,
            children: const [
              DashboardPage(),
              HabitsPage(),
              CalendarPage(),
              StatisticsPage(),
              SettingsPage(),
            ],
          ),
          bottomNavigationBar: const AppBottomNavigation(),
        ),
      ),
    );
  }
}
