import 'package:shared_preferences/shared_preferences.dart';

/// Decides when reminders must be rescheduled because the device's time
/// zone or clock changed.
///
/// Reminders are scheduled in the time zone the app saw at the time, and
/// are otherwise only rescheduled when a habit or the plan changes. So
/// someone who travels (or changes the zone) would keep getting
/// reminders at the old zone's time, and setting the clock back leaves
/// repeating reminders on later days than they should be.
///
/// Changing the clock forward needs nothing: overdue alarms fire and
/// repeating reminders schedule their next time from the new clock.
abstract final class ReminderClockCheck {
  /// Time zone the reminders were last checked in.
  static const String zoneKey = 'reminder_clock_zone';

  /// Wall-clock time of the last check (milliseconds since epoch).
  static const String checkedAtKey = 'reminder_clock_checked_at';

  /// A clock moved back by less than this isn't worth a reschedule
  /// (network time corrections are seconds).
  static const Duration backwardTolerance = Duration(hours: 1);

  /// Why reminders must be rescheduled, or null when they're fine.
  ///
  /// Nothing stored yet (first run of this check, e.g. right after the
  /// update) means fine: reminders were scheduled in the current zone.
  static String? reasonToReschedule({
    required String? storedZone,
    required int? storedCheckedAtMs,
    required String zone,
    required DateTime now,
  }) {
    if (storedZone != null && storedZone != zone) {
      return 'time zone changed: $storedZone -> $zone';
    }
    if (storedCheckedAtMs != null &&
        now.millisecondsSinceEpoch <
            storedCheckedAtMs - backwardTolerance.inMilliseconds) {
      return 'clock moved back';
    }
    return null;
  }

  /// Why reminders must be rescheduled given the last [record]ed check,
  /// or null when they're fine.
  static String? check(
    SharedPreferences preferences, {
    required String zone,
    required DateTime now,
  }) {
    return reasonToReschedule(
      storedZone: preferences.getString(zoneKey),
      storedCheckedAtMs: preferences.getInt(checkedAtKey),
      zone: zone,
      now: now,
    );
  }

  /// Records a check. Call after a needed reschedule succeeded, so a
  /// failed one is retried at the next check.
  static Future<void> record(
    SharedPreferences preferences, {
    required String zone,
    required DateTime now,
  }) async {
    await preferences.setString(zoneKey, zone);
    await preferences.setInt(checkedAtKey, now.millisecondsSinceEpoch);
  }
}
