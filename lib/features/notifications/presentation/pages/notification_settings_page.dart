import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../../../milestones/presentation/milestone_providers.dart';
import '../providers/evening_check_in_provider.dart';
import '../providers/notification_service_provider.dart';

class NotificationSettingsPage extends ConsumerWidget {
  const NotificationSettingsPage({
    super.key,
  });

  @override
  Widget build(
      BuildContext context,
      WidgetRef ref,
      ) {
    final notificationState =
    ref.watch(notificationProvider);

    final checkIn = ref.watch(eveningCheckInSettingsProvider);
    final checkInTime = TimeOfDay(
      hour: checkIn.minute ~/ 60,
      minute: checkIn.minute % 60,
    ).format(context);
    final checkInAvailable =
        notificationState.enabled && !notificationState.isLoading;
    final encouragement = ref.watch(encouragementSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionTitle(
            context,
            'Notification Settings',
          ),

          const SizedBox(height: 8),

          Card(
            child: SwitchListTile.adaptive(
              secondary: Icon(
                notificationState.enabled
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_outlined,
              ),
              title: const Text(
                'Habit Reminders',
              ),
              subtitle: Text(
                notificationState.enabled
                    ? 'Get reminded about your habits'
                    : 'Notifications are currently disabled',
              ),
              value: notificationState.enabled,
              onChanged: notificationState.isLoading
                  ? null
                  : (enabled) async {
                final success =
                await ref
                    .read(
                  notificationProvider
                      .notifier,
                )
                    .setEnabled(enabled);

                if (!context.mounted) {
                  return;
                }

                if (enabled && !success) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Notification permission was not granted.',
                      ),
                    ),
                  );
                }
              },
            ),
          ),

          const SizedBox(height: 8),

          // Evening check-in: one nudge, only if a habit is still
          // pending (Play tester request).
          Card(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  secondary: const Icon(Icons.nightlight_outlined),
                  title: const Text('Evening check-in'),
                  subtitle: Text(
                    'At $checkInTime, only if a habit with a reminder '
                    "isn't done yet",
                  ),
                  value: checkInAvailable && checkIn.enabled,
                  onChanged: checkInAvailable
                      ? (enabled) => ref
                          .read(eveningCheckInSettingsProvider.notifier)
                          .setEnabled(enabled)
                      : null,
                ),
                ListTile(
                  enabled: checkInAvailable && checkIn.enabled,
                  leading: const Icon(Icons.schedule_outlined),
                  title: const Text('Check-in time'),
                  trailing: Text(checkInTime),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: checkIn.minute ~/ 60,
                        minute: checkIn.minute % 60,
                      ),
                      helpText: 'Evening check-in time',
                    );
                    if (picked == null) return;
                    await ref
                        .read(eveningCheckInSettingsProvider.notifier)
                        .setMinute(picked.hour * 60 + picked.minute);
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Retention: celebrate milestones reached from a reminder, and
          // one nudge after a few days away.
          Card(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  secondary: const Icon(Icons.emoji_events_outlined),
                  title: const Text('Milestone alerts'),
                  subtitle: const Text(
                    "When a reminder's Done button takes a streak to 3, 7, "
                    '14, 30 days and beyond',
                  ),
                  value: checkInAvailable && encouragement.milestoneAlerts,
                  onChanged: checkInAvailable
                      ? (enabled) => ref
                          .read(encouragementSettingsProvider.notifier)
                          .setMilestoneAlerts(enabled)
                      : null,
                ),
                SwitchListTile.adaptive(
                  secondary: const Icon(Icons.waving_hand_outlined),
                  title: const Text('Comeback reminder'),
                  subtitle: const Text(
                    "One nudge if you haven't opened StreakFlow for 3 days",
                  ),
                  value: checkInAvailable && encouragement.comebackReminder,
                  onChanged: checkInAvailable
                      ? (enabled) => ref
                          .read(encouragementSettingsProvider.notifier)
                          .setComebackReminder(enabled)
                      : null,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          _buildSectionTitle(
            context,
            'Test Notification',
          ),

          const SizedBox(height: 8),

          Card(
            child: ListTile(
              enabled: notificationState.enabled &&
                  !notificationState.isLoading,
              leading: const Icon(
                Icons.notifications_active_outlined,
              ),
              title: const Text(
                'Send Test Notification',
              ),
              subtitle: Text(
                notificationState.enabled
                    ? 'Verify that notifications are working'
                    : 'Enable notifications first',
              ),
              trailing: const Icon(
                Icons.chevron_right,
              ),
              onTap: notificationState.enabled
                  ? () async {
                final success =
                await ref
                    .read(
                  notificationProvider
                      .notifier,
                )
                    .sendTestNotification();

                if (!context.mounted) {
                  return;
                }

                ScaffoldMessenger.of(context)
                    .showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Test notification sent.'
                          : 'Unable to send test notification.',
                    ),
                  ),
                );
              }
                  : null,
            ),
          ),

          const SizedBox(height: 24),

          _buildSectionTitle(
            context,
            'About Notifications',
          ),

          const SizedBox(height: 8),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Theme.of(context)
                        .colorScheme
                        .primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Notifications are used to remind '
                          'you about habits that have reminders '
                          'enabled. The evening check-in lists those '
                          "still not done that day, and doesn't "
                          'appear when everything is done. Milestone '
                          'alerts and the comeback reminder use the '
                          '"Milestones & encouragement" channel, which '
                          'you can mute in system settings.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(
      BuildContext context,
      String title,
      ) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 4,
        bottom: 4,
      ),
      child: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}