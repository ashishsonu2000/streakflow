import 'package:flutter/material.dart';

import '../../achievements/domain/models/achievement.dart';

/// Where shared posts send people.
abstract final class AppLinks {
  static const String playStore =
      'https://play.google.com/store/apps/details?id=com.codesapience.streakflow';

  /// [playStore] for shared posts, tagged so Play Console's acquisition
  /// report (Store analysis, by UTM source/medium/campaign) shows the
  /// installs that came from shared cards. [campaign]: what was shared
  /// (`streak` or `achievement`). The referrer value is URL-encoded, as
  /// Google Play expects.
  static String shared(String campaign) =>
      '$playStore&referrer=utm_source%3Dstreakflow'
      '%26utm_medium%3Dshare%26utm_campaign%3D$campaign';
}

enum ShareMomentKind { streak, achievement }

/// Something worth sharing: a streak milestone or an achievement. Shown
/// as a card (celebration dialog, share image) and as share text.
@immutable
class ShareMoment {
  const ShareMoment._({
    required this.kind,
    required this.headline,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.shareText,
    this.days,
  });

  /// A streak of [days] on [habitTitle] (a milestone, or the current
  /// streak shared from the habit's page).
  factory ShareMoment.streak({
    required String habitTitle,
    required int days,
  }) {
    final unit = days == 1 ? 'day' : 'days';
    return ShareMoment._(
      kind: ShareMomentKind.streak,
      headline: '$days-day streak',
      title: habitTitle,
      subtitle: '$days $unit in a row',
      icon: Icons.local_fire_department_rounded,
      days: days,
      shareText: '🔥 $days-day streak on "$habitTitle"! '
          "I'm building better habits with StreakFlow.\n"
          '${AppLinks.shared('streak')}',
    );
  }

  factory ShareMoment.achievement(Achievement achievement) {
    return ShareMoment._(
      kind: ShareMomentKind.achievement,
      headline: 'Achievement unlocked',
      title: achievement.title,
      subtitle: achievement.description,
      icon: achievement.icon,
      shareText: '🏆 I unlocked "${achievement.title}" in StreakFlow: '
          '${achievement.description}\n'
          '${AppLinks.shared('achievement')}',
    );
  }

  final ShareMomentKind kind;

  /// "7-day streak", "Achievement unlocked".
  final String headline;

  /// The habit or achievement name.
  final String title;

  final String subtitle;

  final IconData icon;

  /// Streak length, for streaks.
  final int? days;

  /// Text sent with the image (and alone if the image can't be made).
  final String shareText;

  String get shareSubject => kind == ShareMomentKind.streak
      ? 'My $headline on StreakFlow'
      : 'Achievement unlocked on StreakFlow';
}
