import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/shared_preferences_provider.dart';
import '../../habits/presentation/providers/habit_repository_provider.dart';
import '../../notifications/presentation/providers/notification_service_provider.dart';
import '../../sharing/domain/share_moment.dart';
import '../domain/comeback_reminder.dart';
import '../domain/streak_milestones.dart';

/// Moments waiting to be celebrated (see CelebrationHost).
class CelebrationQueue extends Notifier<List<ShareMoment>> {
  @override
  List<ShareMoment> build() => const [];

  void add(ShareMoment moment) => state = [...state, moment];

  /// Takes everything queued.
  List<ShareMoment> takeAll() {
    final queued = state;
    state = const [];
    return queued;
  }
}

final celebrationQueueProvider =
    NotifierProvider<CelebrationQueue, List<ShareMoment>>(CelebrationQueue.new);

/// Reschedules the comeback reminder. Never throws.
final syncComebackReminderProvider = Provider<Future<void> Function()>((ref) {
  return () => ComebackReminder.sync(
        repository: ref.read(habitRepositoryProvider),
        service: ref.read(notificationServiceProvider),
      );
});

class EncouragementSettings {
  const EncouragementSettings({
    required this.milestoneAlerts,
    required this.comebackReminder,
  });

  final bool milestoneAlerts;
  final bool comebackReminder;
}

/// Settings → Notifications → Milestone alerts / Comeback reminder.
class EncouragementSettingsNotifier extends Notifier<EncouragementSettings> {
  @override
  EncouragementSettings build() {
    final preferences = ref.read(sharedPreferencesProvider);
    return EncouragementSettings(
      milestoneAlerts:
          preferences == null || MilestoneTracker.alertsEnabledIn(preferences),
      comebackReminder:
          preferences == null || ComebackReminder.enabledIn(preferences),
    );
  }

  Future<void> setMilestoneAlerts(bool enabled) async {
    state = EncouragementSettings(
      milestoneAlerts: enabled,
      comebackReminder: state.comebackReminder,
    );
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(MilestoneTracker.alertsKey, enabled);
  }

  Future<void> setComebackReminder(bool enabled) async {
    state = EncouragementSettings(
      milestoneAlerts: state.milestoneAlerts,
      comebackReminder: enabled,
    );
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(ComebackReminder.enabledKey, enabled);
    await ref.read(syncComebackReminderProvider)();
  }
}

final encouragementSettingsProvider =
    NotifierProvider<EncouragementSettingsNotifier, EncouragementSettings>(
  EncouragementSettingsNotifier.new,
);
