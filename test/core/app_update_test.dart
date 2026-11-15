import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:streak_calculator_flutter/core/updates/app_update_policy.dart';
import 'package:streak_calculator_flutter/core/updates/app_update_service.dart';

AppUpdateStatus _status({
  bool available = true,
  bool inProgress = false,
  bool downloaded = false,
  bool flexibleAllowed = true,
  bool immediateAllowed = true,
  int priority = 0,
  int? stalenessDays = 5,
}) =>
    AppUpdateStatus(
      available: available,
      inProgress: inProgress,
      downloaded: downloaded,
      flexibleAllowed: flexibleAllowed,
      immediateAllowed: immediateAllowed,
      priority: priority,
      stalenessDays: stalenessDays,
    );

class _FakeGateway implements AppUpdateGateway {
  _FakeGateway(this.status, {this.flexibleResult = AppUpdateFlowResult.accepted});

  AppUpdateStatus? status;
  AppUpdateFlowResult flexibleResult;
  int flexibleCalls = 0;
  int immediateCalls = 0;
  int completeCalls = 0;

  @override
  Future<AppUpdateStatus?> check() async => status;

  @override
  Future<AppUpdateFlowResult> startFlexible() async {
    flexibleCalls++;
    return flexibleResult;
  }

  @override
  Future<AppUpdateFlowResult> startImmediate() async {
    immediateCalls++;
    return AppUpdateFlowResult.accepted;
  }

  @override
  Future<void> completeFlexible() async => completeCalls++;
}

void main() {
  final now = DateTime(2026, 11, 20, 10);

  group('AppUpdatePolicy.decide', () {
    AppUpdateAction decide(AppUpdateStatus s, {DateTime? snoozedUntil}) =>
        AppUpdatePolicy.decide(status: s, now: now, snoozedUntil: snoozedUntil);

    test('no update: nothing', () {
      expect(decide(_status(available: false)), AppUpdateAction.none);
    });

    test('downloaded flexible update: offer the restart, even when snoozed',
        () {
      expect(
        decide(
          _status(available: false, downloaded: true),
          snoozedUntil: now.add(const Duration(days: 1)),
        ),
        AppUpdateAction.completeDownloaded,
      );
    });

    test('normal release waits until it is 2 days old', () {
      expect(decide(_status(stalenessDays: null)), AppUpdateAction.none);
      expect(decide(_status(stalenessDays: 1)), AppUpdateAction.none);
      expect(decide(_status(stalenessDays: 2)), AppUpdateAction.flexible);
    });

    test('priority 2-3: flexible prompt straight away', () {
      expect(
        decide(_status(priority: 2, stalenessDays: 0)),
        AppUpdateAction.flexible,
      );
    });

    test('priority 4-5: immediate, ignoring the snooze', () {
      expect(
        decide(
          _status(priority: 4, stalenessDays: 0),
          snoozedUntil: now.add(const Duration(days: 2)),
        ),
        AppUpdateAction.immediate,
      );
    });

    test('priority 4 without immediate allowed falls back to flexible', () {
      expect(
        decide(_status(priority: 4, immediateAllowed: false)),
        AppUpdateAction.flexible,
      );
    });

    test('immediate update left half done: resume it', () {
      expect(
        decide(_status(available: false, inProgress: true)),
        AppUpdateAction.immediate,
      );
    });

    test('snoozed: no flexible prompt until the snooze ends', () {
      final until = now.add(const Duration(hours: 1));
      expect(decide(_status(), snoozedUntil: until), AppUpdateAction.none);
      expect(
        AppUpdatePolicy.decide(
          status: _status(),
          now: until,
          snoozedUntil: until,
        ),
        AppUpdateAction.flexible,
      );
    });

    test('flexible not allowed: nothing', () {
      expect(
        decide(_status(flexibleAllowed: false)),
        AppUpdateAction.none,
      );
    });
  });

  group('AppUpdateCoordinator', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    AppUpdateCoordinator coordinator(_FakeGateway gateway) =>
        AppUpdateCoordinator(gateway: gateway, prefs: prefs, clock: () => now);

    test('flexible accepted and downloaded: offers the restart', () async {
      final gateway = _FakeGateway(_status());
      var ready = 0;

      final action =
          await coordinator(gateway).checkAndPrompt(onReadyToInstall: () => ready++);

      expect(action, AppUpdateAction.flexible);
      expect(gateway.flexibleCalls, 1);
      expect(ready, 1);
      expect(AppUpdatePolicy.snoozedUntil(prefs), isNull);
    });

    test('"No thanks" snoozes the prompt for 3 days', () async {
      final gateway = _FakeGateway(
        _status(),
        flexibleResult: AppUpdateFlowResult.declined,
      );
      final c = coordinator(gateway);

      await c.checkAndPrompt(onReadyToInstall: () {});
      expect(
        AppUpdatePolicy.snoozedUntil(prefs),
        now.add(AppUpdatePolicy.snoozeDuration),
      );

      // Next resume: no prompt.
      final again = await c.checkAndPrompt(onReadyToInstall: () {});
      expect(again, AppUpdateAction.none);
      expect(gateway.flexibleCalls, 1);
    });

    test('a failed flow does not snooze', () async {
      final gateway = _FakeGateway(
        _status(),
        flexibleResult: AppUpdateFlowResult.failed,
      );
      await coordinator(gateway).checkAndPrompt(onReadyToInstall: () {});
      expect(AppUpdatePolicy.snoozedUntil(prefs), isNull);
    });

    test('high priority runs the immediate flow', () async {
      final gateway = _FakeGateway(_status(priority: 5));
      await coordinator(gateway).checkAndPrompt(onReadyToInstall: () {});
      expect(gateway.immediateCalls, 1);
      expect(gateway.flexibleCalls, 0);
    });

    test('cannot check (not a Play install): nothing happens', () async {
      final gateway = _FakeGateway(null);
      var ready = 0;
      final action = await coordinator(gateway)
          .checkAndPrompt(onReadyToInstall: () => ready++);
      expect(action, AppUpdateAction.none);
      expect(ready, 0);
    });

    test('overlapping checks (startup + resume) run one flow', () async {
      final gateway = _FakeGateway(_status());
      final c = coordinator(gateway);
      await Future.wait([
        c.checkAndPrompt(onReadyToInstall: () {}),
        c.checkAndPrompt(onReadyToInstall: () {}),
      ]);
      expect(gateway.flexibleCalls, 1);
    });

    test('install completes the flexible update', () async {
      final gateway = _FakeGateway(_status(downloaded: true));
      await coordinator(gateway).install();
      expect(gateway.completeCalls, 1);
    });
  });
}
