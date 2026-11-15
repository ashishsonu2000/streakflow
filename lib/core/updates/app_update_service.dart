import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../storage/shared_preferences_provider.dart';
import 'app_update_policy.dart';

/// Result of showing one of Play's update flows.
enum AppUpdateFlowResult { accepted, declined, failed }

/// Google Play's in-app update API (behind an interface for tests).
abstract class AppUpdateGateway {
  /// Null when updates can't be checked (not Android, not installed
  /// from Play, offline...).
  Future<AppUpdateStatus?> check();

  /// Flexible flow; [AppUpdateFlowResult.accepted] once downloaded.
  Future<AppUpdateFlowResult> startFlexible();

  /// Immediate (full-screen) flow.
  Future<AppUpdateFlowResult> startImmediate();

  /// Installs a downloaded flexible update (restarts the app).
  Future<void> completeFlexible();
}

class PlayAppUpdateGateway implements AppUpdateGateway {
  const PlayAppUpdateGateway();

  @override
  Future<AppUpdateStatus?> check() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      final info = await InAppUpdate.checkForUpdate();
      return AppUpdateStatus(
        available:
            info.updateAvailability == UpdateAvailability.updateAvailable,
        inProgress: info.updateAvailability ==
            UpdateAvailability.developerTriggeredUpdateInProgress,
        downloaded: info.installStatus == InstallStatus.downloaded,
        flexibleAllowed: info.flexibleUpdateAllowed,
        immediateAllowed: info.immediateUpdateAllowed,
        priority: info.updatePriority,
        stalenessDays: info.clientVersionStalenessDays,
      );
    } catch (e) {
      // Sideloaded / debug builds, no Play Store, offline: no prompt.
      debugPrint('[Updates] check failed: $e');
      return null;
    }
  }

  @override
  Future<AppUpdateFlowResult> startFlexible() =>
      _run(InAppUpdate.startFlexibleUpdate);

  @override
  Future<AppUpdateFlowResult> startImmediate() =>
      _run(InAppUpdate.performImmediateUpdate);

  Future<AppUpdateFlowResult> _run(
    Future<AppUpdateResult> Function() flow,
  ) async {
    try {
      switch (await flow()) {
        case AppUpdateResult.success:
          return AppUpdateFlowResult.accepted;
        case AppUpdateResult.userDeniedUpdate:
          return AppUpdateFlowResult.declined;
        case AppUpdateResult.inAppUpdateFailed:
          return AppUpdateFlowResult.failed;
      }
    } catch (e) {
      debugPrint('[Updates] flow failed: $e');
      return AppUpdateFlowResult.failed;
    }
  }

  @override
  Future<void> completeFlexible() async {
    try {
      await InAppUpdate.completeFlexibleUpdate();
    } catch (e) {
      debugPrint('[Updates] complete failed: $e');
    }
  }
}

/// Checks Play for a newer version at startup and on resume, and runs
/// the prompt [AppUpdatePolicy] picks.
class AppUpdateCoordinator {
  AppUpdateCoordinator({
    required AppUpdateGateway gateway,
    required SharedPreferences? prefs,
    DateTime Function()? clock,
  })  : _gateway = gateway,
        _prefs = prefs,
        _clock = clock ?? DateTime.now;

  final AppUpdateGateway _gateway;
  final SharedPreferences? _prefs;
  final DateTime Function() _clock;

  bool _busy = false;

  /// Checks and, if due, shows a prompt. [onReadyToInstall] is called
  /// when a flexible update is downloaded (now or earlier) so the UI can
  /// offer a restart. Returns the action taken.
  Future<AppUpdateAction> checkAndPrompt({
    required void Function() onReadyToInstall,
  }) async {
    // Startup and resume can overlap; one flow at a time.
    if (_busy) return AppUpdateAction.none;
    _busy = true;
    try {
      final status = await _gateway.check();
      if (status == null) return AppUpdateAction.none;

      final action = AppUpdatePolicy.decide(
        status: status,
        now: _clock(),
        snoozedUntil: AppUpdatePolicy.snoozedUntil(_prefs),
      );

      switch (action) {
        case AppUpdateAction.none:
          break;
        case AppUpdateAction.completeDownloaded:
          onReadyToInstall();
        case AppUpdateAction.immediate:
          await _gateway.startImmediate();
        case AppUpdateAction.flexible:
          final result = await _gateway.startFlexible();
          if (result == AppUpdateFlowResult.accepted) {
            onReadyToInstall();
          } else if (result == AppUpdateFlowResult.declined) {
            await AppUpdatePolicy.snooze(_prefs, _clock());
          }
      }
      return action;
    } finally {
      _busy = false;
    }
  }

  Future<void> install() => _gateway.completeFlexible();
}

final appUpdateGatewayProvider = Provider<AppUpdateGateway>(
  (ref) => const PlayAppUpdateGateway(),
);

final appUpdateCoordinatorProvider = Provider<AppUpdateCoordinator>(
  (ref) => AppUpdateCoordinator(
    gateway: ref.watch(appUpdateGatewayProvider),
    prefs: ref.watch(sharedPreferencesProvider),
  ),
);
