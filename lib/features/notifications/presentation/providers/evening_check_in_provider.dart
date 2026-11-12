import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/storage/shared_preferences_provider.dart';
import '../../../habits/presentation/providers/habit_repository_provider.dart';
import '../../domain/services/evening_check_in.dart';
import 'notification_service_provider.dart';

/// Reschedules the evening check-ins from the current habits (see
/// EveningCheckIn). Called after every habit change, at startup and on
/// resume. Never throws.
final syncEveningCheckInsProvider = Provider<Future<void> Function()>((ref) {
  return () => EveningCheckIn.sync(
        repository: ref.read(habitRepositoryProvider),
        service: ref.read(notificationServiceProvider),
      );
});

class EveningCheckInSettings {
  const EveningCheckInSettings({
    required this.enabled,
    required this.minute,
  });

  final bool enabled;

  /// Minutes since midnight.
  final int minute;
}

/// Settings → Notifications → Evening check-in.
class EveningCheckInSettingsNotifier
    extends Notifier<EveningCheckInSettings> {
  @override
  EveningCheckInSettings build() {
    final preferences = ref.read(sharedPreferencesProvider);
    if (preferences == null) {
      return const EveningCheckInSettings(
        enabled: EveningCheckIn.defaultEnabled,
        minute: EveningCheckIn.defaultMinute,
      );
    }
    return EveningCheckInSettings(
      enabled: EveningCheckIn.enabledIn(preferences),
      minute: EveningCheckIn.minuteIn(preferences),
    );
  }

  Future<void> setEnabled(bool enabled) async {
    state = EveningCheckInSettings(enabled: enabled, minute: state.minute);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(EveningCheckIn.enabledKey, enabled);
    await ref.read(syncEveningCheckInsProvider)();
  }

  Future<void> setMinute(int minute) async {
    state = EveningCheckInSettings(enabled: state.enabled, minute: minute);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(EveningCheckIn.minuteKey, minute);
    await ref.read(syncEveningCheckInsProvider)();
  }
}

final eveningCheckInSettingsProvider = NotifierProvider<
    EveningCheckInSettingsNotifier, EveningCheckInSettings>(
  EveningCheckInSettingsNotifier.new,
);
