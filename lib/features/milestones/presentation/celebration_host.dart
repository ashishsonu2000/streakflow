import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/shared_preferences_provider.dart';
import '../../../core/utils/app_logger.dart';
import '../../achievements/domain/models/achievement.dart';
import '../../achievements/presentation/providers/achievements_provider.dart';
import '../../notifications/presentation/providers/notification_service_provider.dart';
import '../../settings/domain/services/rate_app_service.dart';
import '../../sharing/domain/share_moment.dart';
import '../../sharing/presentation/share_moment_dialog.dart';
import '../domain/achievement_celebrations.dart';
import '../domain/streak_milestones.dart';
import 'milestone_providers.dart';

/// Shows celebrations (with a Share button) for streak milestones and
/// newly unlocked achievements, from anywhere in the main app:
/// completions in the app, Done taps the app handled, and milestones
/// reached by a reminder's Done button while the app was closed.
///
/// One completion can bring several (a 7-day streak is also the
/// "7-day streak" achievement): moments arriving together are shown as
/// one dialog, preferring the achievement.
class CelebrationHost extends ConsumerStatefulWidget {
  const CelebrationHost({super.key, required this.child});

  final Widget child;

  /// Whether a celebration is on screen or about to be (other prompts,
  /// such as the rating request, wait for another time).
  static bool get busy => _busy;
  static bool _busy = false;

  @override
  ConsumerState<CelebrationHost> createState() => _CelebrationHostState();
}

class _CelebrationHostState extends ConsumerState<CelebrationHost> {
  late final AppLifecycleListener _lifecycle;

  /// Lets moments from one completion arrive (statistics and
  /// achievements update a moment after the habit).
  static const _gather = Duration(milliseconds: 900);

  @override
  void initState() {
    super.initState();

    _lifecycle = AppLifecycleListener(onResume: _takeBackgroundMilestones);

    ref.listenManual<List<ShareMoment>>(
      celebrationQueueProvider,
      (_, queued) {
        if (queued.isNotEmpty) _showNext();
      },
    );

    ref.listenManual<AsyncValue<List<Achievement>>>(
      achievementProvider,
      (_, next) {
        final achievements = next.valueOrNull;
        if (next.isLoading || achievements == null) return;
        _checkAchievements(achievements);
      },
      fireImmediately: true,
    );

    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _takeBackgroundMilestones(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _checkAchievements(List<Achievement> achievements) async {
    final preferences = ref.read(sharedPreferencesProvider);
    if (preferences == null) return;

    final unlocked =
        await AchievementCelebrations.take(preferences, achievements);
    if (unlocked != null && mounted) {
      ref
          .read(celebrationQueueProvider.notifier)
          .add(ShareMoment.achievement(unlocked));
    }
  }

  Future<void> _takeBackgroundMilestones() async {
    final preferences = ref.read(sharedPreferencesProvider);
    if (preferences == null) return;

    final pending = await MilestoneTracker.takePending(preferences);
    if (!mounted) return;
    for (final milestone in pending) {
      ref.read(celebrationQueueProvider.notifier).add(
            ShareMoment.streak(
              habitTitle: milestone.habitTitle,
              days: milestone.days,
            ),
          );
    }
  }

  Future<void> _showNext() async {
    if (CelebrationHost._busy) return;
    CelebrationHost._busy = true;

    try {
      await Future<void>.delayed(_gather);
      if (!mounted) return;

      final moments = ref.read(celebrationQueueProvider.notifier).takeAll();
      final moment = _pick(moments);
      if (moment == null) return;

      AppLogger.log('[Celebration] ${moment.headline}: ${moment.title}');
      final shown = showShareMomentDialog(context, moment, celebrate: true);
      // The "🔥 N-day streak!" notification has done its job.
      ref.read(notificationServiceProvider).clearMilestoneNotifications();
      await shown;
      _maybeAskForReview(moment);
    } finally {
      CelebrationHost._busy = false;
    }

    // Anything that arrived while the dialog was open.
    if (mounted && ref.read(celebrationQueueProvider).isNotEmpty) {
      _showNext();
    }
  }

  /// After the first 7-day (or longer) milestone card is closed, ask
  /// once for a Play review (RateAppService; Google decides whether the
  /// sheet actually shows).
  void _maybeAskForReview(ShareMoment moment) {
    final days = moment.days;
    if (moment.kind != ShareMomentKind.streak || days == null) return;
    final prefs = ref.read(sharedPreferencesProvider);
    if (!RateAppService.shouldPromptAfterCelebration(
      prefs: prefs,
      days: days,
    )) {
      return;
    }
    // A moment after the dialog has gone.
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted && prefs != null) {
        RateAppService().promptForMilestone(prefs);
      }
    });
  }

  /// The achievement if there is one (rarer), else the longest streak.
  static ShareMoment? _pick(List<ShareMoment> moments) {
    if (moments.isEmpty) return null;
    for (final moment in moments) {
      if (moment.kind == ShareMomentKind.achievement) return moment;
    }
    return moments.reduce(
      (a, b) => (b.days ?? 0) > (a.days ?? 0) ? b : a,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
