import 'package:streak_calculator_flutter/core/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/ui/animations/celebration_screen.dart';
import '../../../core/ui/buttons/gradient_button.dart';
import '../../../core/ui/design/app_breakpoints.dart';
import '../../../core/ui/design/app_spacing.dart';
import '../../../core/ui/feedback/feedback_service.dart';
import '../../../core/ui/layouts/responsive_dashboard.dart';

import '../../../core/ui/analytics/analytics_grid.dart';

import '../../../shell/domain/enums/shell_tab.dart';
import '../../../shell/presentation/provider/navigation_provider.dart';
import '../../../shell/presentation/widgets/shell_tab_banner_ad.dart';

import '../../calendar/presentation/providers/calendar_provider.dart';
import '../../habits/presentation/providers/habit_command_provider.dart';
import '../../../core/storage/shared_preferences_provider.dart';
import '../../milestones/presentation/celebration_host.dart';
import '../../settings/domain/services/rate_app_service.dart';
import '../../settings/presentation/widgets/feedback_prompt_card.dart';
import '../presentation/providers/dashboard_tips_provider.dart';
import '../presentation/widgets/tips/dashboard_tips_card.dart';

import '../domain/models/dashboard_view_model.dart';
import '../presentation/providers/dashboard_provider.dart';
import '../presentation/providers/streak_risk_provider.dart';

import '../presentation/widgets/activity/recent_activity.dart';
import '../presentation/widgets/calendar/mini_calendar.dart';
import '../presentation/widgets/hero/hero_card.dart';
import '../presentation/widgets/recovery/streak_recovery_card.dart';
import '../presentation/widgets/today/today_habits_section.dart';
import '../presentation/widgets/weekly/dashboard_weekly_progress_card.dart';
import 'insights/dashboard_insights.dart';

class DashboardBody extends ConsumerStatefulWidget {
  const DashboardBody({
    super.key,
    required this.dashboard,
  });

  final DashboardViewModel dashboard;

  @override
  ConsumerState<DashboardBody> createState() =>
      _DashboardBodyState();
}

class _DashboardBodyState
    extends ConsumerState<DashboardBody> {
  int? _previousLevel;
  int? _previousStreak;

  @override
  void initState() {
    super.initState();
    _previousStreak = widget.dashboard.hero.currentStreak;
  }

  @override
  void didUpdateWidget(
      covariant DashboardBody oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    final newLevel =
        widget.dashboard.hero.level;

    final leveledUp = _previousLevel != null &&
        newLevel > _previousLevel!;

    if (leveledUp) {
      _triggerLevelUp(newLevel);
    }

    _previousLevel = newLevel;

    // Ask for a rating once, on reaching a 7-day streak, but not on
    // top of a level-up celebration.
    final newStreak = widget.dashboard.hero.currentStreak;
    final previousStreak = _previousStreak;
    _previousStreak = newStreak;

    final prefs = ref.read(sharedPreferencesProvider);
    if (!leveledUp &&
        previousStreak != null &&
        prefs != null &&
        RateAppService.shouldPromptForMilestone(
          prefs: prefs,
          previousStreak: previousStreak,
          streak: newStreak,
        )) {
      Future.delayed(const Duration(milliseconds: 1500), () {
        // Not on top of a milestone celebration: the prompt stays
        // unused and comes back when the streak next goes up.
        if (mounted && !CelebrationHost.busy) {
          RateAppService().promptForMilestone(prefs);
        }
      });
    }
  }

  // ===============================================================
  // LEVEL UP
  // ===============================================================

  void _triggerLevelUp(int level) {
    FeedbackService.playLevelUpSound();
    FeedbackService.heavyImpact();
    FeedbackService.celebrate();

    if (!mounted) {
      return;
    }

    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor:
        Colors.black.withValues(alpha: 0.55),
        pageBuilder: (_, __, ___) {
          return CelebrationScreen(
            level: level,
          );
        },
      ),
    );
  }

  // ===============================================================
  // COMPLETE / UNDO HABIT
  // ===============================================================

  Future<void> _toggleHabit(
      String habitId,
      bool completed,
      ) async {
    try {
      final commandNotifier = ref.read(
        habitCommandNotifierProvider.notifier,
      );

      if (completed) {
        await commandNotifier.uncompleteHabit(
          habitId,
        );
      } else {
        await commandNotifier.completeHabit(
          habitId,
        );
      }

      ref.invalidate(
        dashboardProvider,
      );

      ref.invalidate(
        calendarProvider,
      );
    } catch (error, stack) {
      AppLogger.log(
        'Failed to toggle habit: $error',
      );

      debugPrintStack(
        stackTrace: stack,
      );

      if (!mounted) {
        return;
      }

      final colors =
          Theme.of(context).colorScheme;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Unable to update habit',
          ),
          behavior:
          SnackBarBehavior.floating,
          backgroundColor:
          colors.inverseSurface,
          action: SnackBarAction(
            label: 'OK',
            textColor:
            colors.onInverseSurface,
            onPressed: () {},
          ),
        ),
      );
    }
  }

  // ===============================================================
  // BUILD
  // ===============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final dashboard = widget.dashboard;

    final riskyHabit = ref.watch(
      streakRiskProvider,
    );

    // =============================================================
    // EMPTY DASHBOARD
    // =============================================================

    if (dashboard.sections.todayHabits.isEmpty) {
      return ColoredBox(
        color: colors.surface,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment:
              MainAxisAlignment.center,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color:
                    colors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons
                        .local_fire_department_rounded,
                    size: 48,
                    color: colors.primary,
                  ),
                ),

                const SizedBox(height: 24),

                Text(
                  'Welcome to Streak Flow',
                  style: theme
                      .textTheme
                      .headlineSmall
                      ?.copyWith(
                    color:
                    colors.onSurface,
                    fontWeight:
                    FontWeight.w800,
                  ),
                  textAlign:
                  TextAlign.center,
                ),

                const SizedBox(height: 12),

                Text(
                  'Create your first habit to begin your streak journey.',
                  style: theme
                      .textTheme
                      .bodyMedium
                      ?.copyWith(
                    color:
                    colors.onSurfaceVariant,
                  ),
                  textAlign:
                  TextAlign.center,
                ),

                const SizedBox(height: 32),

                SizedBox(
                  width: double.infinity,
                  child: GradientButton(
                    onPressed: () {
                      ref
                          .read(
                        navigationProvider
                            .notifier,
                      )
                          .goHabits();
                    },
                    icon: Icons.add,
                    label: 'Create First Habit',
                    height: 54,
                    borderRadius: 27,
                    colors: GradientButton.brandColors,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // =============================================================
    // DASHBOARD
    // =============================================================

    return ColoredBox(
      color: colors.surface,
      child: SingleChildScrollView(
        physics:
        const ClampingScrollPhysics(),

        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pagePadding,
          8,
          AppSpacing.pagePadding,
          32,
        ),

        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth:
              AppBreakpoints.largeDesktop,
            ),

            child: Column(
              children: [
                // One prompt at a time: tips first, then feedback.
                if (ref.watch(dashboardTipsProvider) != null)
                  const DashboardTipsCard()
                else
                  const FeedbackPromptCard(),

                ResponsiveDashboard(
                  // ===================================================
                  // HEADER
                  //
                  // HeroCard already contains:
                  // Good Morning / Good Evening
                  // user name
                  // level
                  //
                  // So hide the duplicate DashboardHeader.
                  // ===================================================

                  header:
                  const SizedBox.shrink(),

                  // ===================================================
                  // HERO
                  // ===================================================

                  hero: HeroCard(
                    hero: dashboard.hero,
                    user: dashboard.user,
                  ),

                  // ===================================================
                  // STREAK RECOVERY
                  // ===================================================

                  recovery: riskyHabit == null
                      ? const SizedBox.shrink()
                      : StreakRecoveryCard(
                    habit: riskyHabit,
                  ),

                  // ===================================================
                  // ANALYTICS
                  // ===================================================

                  analytics: AnalyticsGrid(
                    analytics:
                    dashboard.analyticsCards,
                  ),

                  // ===================================================
                  // TODAY'S HABITS
                  // ===================================================

                  habits: TodayHabitsSection(
                    habits: dashboard
                        .sections
                        .todayHabits,

                    onHabitTap: (habit) {
                      context.pushNamed(
                        'habit-detail',
                        pathParameters: {
                          'id': habit.id,
                        },
                      );
                    },

                    onHabitToggle:
                        (habit) async {
                      await _toggleHabit(
                        habit.id,
                        habit.completed,
                      );
                    },
                  ),

                  // ===================================================
                  // CALENDAR
                  // ===================================================

                  calendar: MiniCalendar(
                    calendar:
                    dashboard.calendar,

                    onTap: (date) async {
                      await ref
                          .read(
                        calendarProvider
                            .notifier,
                      )
                          .openDate(date);

                      ref
                          .read(
                        navigationProvider
                            .notifier,
                      )
                          .goCalendar();
                    },
                  ),

                  // ===================================================
                  // WEEKLY PROGRESS
                  // ===================================================

                  weekly:
                  DashboardWeeklyProgressCard(
                    weekly: dashboard
                        .sections
                        .weeklyProgress,
                  ),

                  // ===================================================
                  // RECENT ACTIVITY
                  // ===================================================

                  activity: RecentActivity(
                    activities: dashboard
                        .sections
                        .activities,
                  ),

                  // ===================================================
                  // INSIGHTS
                  // ===================================================

                  insights: DashboardInsights(
                    insights: dashboard
                        .sections
                        .insights,
                  ),
                ),

                // ===================================================
                // AD (free users only; after all content)
                // ===================================================

                // Dashboard content ends only 32px above the
                // navigation bar, so keep clear space below the ad.
                const ShellTabBannerAd(
                  tab: ShellTab.home,
                  padding: EdgeInsets.only(
                    top: 16,
                    bottom: 80,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}