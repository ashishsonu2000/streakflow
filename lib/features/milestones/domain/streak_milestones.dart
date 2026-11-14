import 'package:shared_preferences/shared_preferences.dart';

/// Streak lengths worth celebrating (and sharing).
abstract final class StreakMilestones {
  static const List<int> days = [
    3, 7, 14, 21, 30, 50, 100, 150, 200, 365, 500, 730, 1000,
  ];

  /// The milestone a habit's streak reached by going from [previous] to
  /// [current], or null. When one completion jumps past several (a
  /// rebuilt streak), the highest one counts.
  static int? reached(int previous, int current) {
    int? hit;
    for (final milestone in days) {
      if (previous < milestone && current >= milestone) hit = milestone;
    }
    return hit;
  }
}

/// Remembers which milestones were celebrated, so undoing and redoing a
/// completion on the same day doesn't celebrate the same milestone again.
/// A streak that breaks and reaches the milestone again on a later day is
/// celebrated again.
abstract final class MilestoneTracker {
  /// Settings → Notifications → Milestone alerts: a notification when a
  /// reminder's Done button completes a milestone (in the app, the
  /// celebration shows instead). Missing means on.
  static const String alertsKey = 'milestone_alerts_enabled';

  static bool alertsEnabledIn(SharedPreferences preferences) =>
      preferences.getBool(alertsKey) ?? true;

  static const String celebratedKey = 'milestones_celebrated_v1';

  /// Milestones reached by a completion from a reminder's Done button
  /// (background isolate), waiting to be celebrated in the app.
  static const String pendingKey = 'milestones_pending_v1';

  /// Entries kept in [celebratedKey].
  static const int _keep = 60;

  /// The milestone to celebrate for [habitId] after its streak went from
  /// [previous] to [current], or null; records it as celebrated.
  static Future<int?> record(
    SharedPreferences preferences, {
    required String habitId,
    required int previous,
    required int current,
    required DateTime now,
  }) async {
    final milestone = StreakMilestones.reached(previous, current);
    if (milestone == null) return null;

    final entry = '$habitId|$milestone|${_day(now)}';
    // The background isolate (reminder Done button) writes here too.
    await preferences.reload();
    final celebrated = preferences.getStringList(celebratedKey) ?? const [];
    if (celebrated.contains(entry)) return null;

    final updated = [...celebrated, entry];
    await preferences.setStringList(
      celebratedKey,
      updated.length > _keep ? updated.sublist(updated.length - _keep) : updated,
    );
    return milestone;
  }

  /// Queues a milestone reached in the background for the app to show.
  static Future<void> addPending(
    SharedPreferences preferences, {
    required String habitTitle,
    required int days,
  }) async {
    final pending = preferences.getStringList(pendingKey) ?? const [];
    // Titles may contain '|'; the count goes first and is split off once.
    await preferences.setStringList(pendingKey, [...pending, '$days|$habitTitle']);
  }

  /// Takes the queued background milestones (oldest first) and clears
  /// the queue.
  static Future<List<PendingMilestone>> takePending(
    SharedPreferences preferences,
  ) async {
    // Written by the background isolate: drop this isolate's cache.
    await preferences.reload();
    final pending = preferences.getStringList(pendingKey) ?? const [];
    if (pending.isEmpty) return const [];
    await preferences.remove(pendingKey);

    return [
      for (final entry in pending)
        if (PendingMilestone.tryParse(entry) case final milestone?) milestone,
    ];
  }

  static String _day(DateTime date) =>
      '${date.year}-${date.month}-${date.day}';
}

class PendingMilestone {
  const PendingMilestone({required this.habitTitle, required this.days});

  final String habitTitle;
  final int days;

  static PendingMilestone? tryParse(String entry) {
    final split = entry.indexOf('|');
    if (split <= 0) return null;
    final days = int.tryParse(entry.substring(0, split));
    if (days == null) return null;
    return PendingMilestone(
      habitTitle: entry.substring(split + 1),
      days: days,
    );
  }
}
