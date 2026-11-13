import 'package:shared_preferences/shared_preferences.dart';

import '../../achievements/domain/enums/achievement_type.dart';
import '../../achievements/domain/models/achievement.dart';

/// Finds achievements unlocked since they were last seen, so each one is
/// celebrated once, whether it was unlocked in the app or by a reminder's
/// Done button while the app was closed.
abstract final class AchievementCelebrations {
  static const String seenKey = 'achievements_celebrated_v1';

  /// The achievement to celebrate now, or null; marks every unlocked
  /// achievement as seen.
  ///
  /// The first time (nothing stored yet, e.g. right after this update)
  /// nothing is celebrated: achievements unlocked earlier aren't news.
  /// When several unlock at once (Premium bought after earning advanced
  /// achievements), only the last one is shown instead of a row of
  /// dialogs.
  static Future<Achievement?> take(
    SharedPreferences preferences,
    List<Achievement> achievements,
  ) async {
    final unlocked = [
      for (final achievement in achievements)
        if (achievement.unlocked) achievement,
    ];
    final stored = preferences.getStringList(seenKey);
    final seen = stored?.toSet() ?? <String>{};

    final fresh = [
      for (final achievement in unlocked)
        if (!seen.contains(achievement.type.name)) achievement,
    ];

    // With nothing stored, `fresh` is every unlocked achievement.
    if (stored == null || fresh.isNotEmpty) {
      await preferences.setStringList(
        seenKey,
        {...seen, for (final achievement in fresh) achievement.type.name}
            .toList(),
      );
    }

    if (stored == null || fresh.isEmpty) return null;
    return fresh.last;
  }

  /// Visible for tests.
  static Set<AchievementType> seenIn(SharedPreferences preferences) {
    final names = preferences.getStringList(seenKey) ?? const [];
    return {
      for (final type in AchievementType.values)
        if (names.contains(type.name)) type,
    };
  }
}
