import 'package:shared_preferences/shared_preferences.dart';

/// What to do about a newer StreakFlow version on Google Play.
enum AppUpdateAction {
  /// Nothing: no update, not allowed, too early, or the user said
  /// "No thanks" recently.
  none,

  /// Play's flexible prompt: download in the background while the app
  /// stays usable, then ask to restart.
  flexible,

  /// Play's full-screen update: only for releases marked high priority,
  /// or to resume one that was already started.
  immediate,

  /// A flexible update finished downloading earlier: offer the restart.
  completeDownloaded,
}

/// What Play reported, reduced to the fields the decision needs (keeps
/// [AppUpdatePolicy] free of the plugin's types and easy to test).
class AppUpdateStatus {
  const AppUpdateStatus({
    required this.available,
    required this.inProgress,
    required this.downloaded,
    required this.flexibleAllowed,
    required this.immediateAllowed,
    required this.priority,
    required this.stalenessDays,
  });

  /// A newer version is available for this device on Play.
  final bool available;

  /// An immediate update was started and not finished (app was closed
  /// during it).
  final bool inProgress;

  /// A flexible update is downloaded and waiting for a restart.
  final bool downloaded;

  final bool flexibleAllowed;
  final bool immediateAllowed;

  /// 0-5, set per release through the Play Developer API (0 if unset).
  final int priority;

  /// Days since this device learned about the update (null early on).
  final int? stalenessDays;
}

/// When to show Play's in-app update prompts.
///
/// - Downloaded flexible update: always offer the restart.
/// - Priority 4-5 (critical): immediate update, ignores the snooze.
/// - Priority 2-3: flexible prompt as soon as it's available.
/// - Otherwise: flexible prompt once the update is [minStalenessDays]
///   old, so a staged rollout isn't pushed on day one.
/// - "No thanks" on the flexible prompt pauses it for [snoozeDuration].
class AppUpdatePolicy {
  const AppUpdatePolicy._();

  /// When the flexible prompt may show again (ms since epoch).
  static const snoozeKey = 'app_update_snoozed_until_v1';

  static const snoozeDuration = Duration(days: 3);

  static const minStalenessDays = 2;

  /// Priority from which the flexible prompt skips the staleness wait.
  static const promptNowPriority = 2;

  /// Priority from which the update is immediate (full screen).
  static const immediatePriority = 4;

  static AppUpdateAction decide({
    required AppUpdateStatus status,
    required DateTime now,
    DateTime? snoozedUntil,
  }) {
    if (status.downloaded) return AppUpdateAction.completeDownloaded;

    if (status.inProgress && status.immediateAllowed) {
      return AppUpdateAction.immediate;
    }

    if (!status.available) return AppUpdateAction.none;

    if (status.priority >= immediatePriority && status.immediateAllowed) {
      return AppUpdateAction.immediate;
    }

    if (snoozedUntil != null && now.isBefore(snoozedUntil)) {
      return AppUpdateAction.none;
    }

    if (!status.flexibleAllowed) return AppUpdateAction.none;

    final staleEnough = (status.stalenessDays ?? 0) >= minStalenessDays;
    if (status.priority >= promptNowPriority || staleEnough) {
      return AppUpdateAction.flexible;
    }

    return AppUpdateAction.none;
  }

  static DateTime? snoozedUntil(SharedPreferences? prefs) {
    final ms = prefs?.getInt(snoozeKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// The user declined the flexible prompt at [now].
  static Future<void> snooze(SharedPreferences? prefs, DateTime now) async {
    await prefs?.setInt(
      snoozeKey,
      now.add(snoozeDuration).millisecondsSinceEpoch,
    );
  }
}
