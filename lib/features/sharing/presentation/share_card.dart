import 'package:flutter/material.dart';

import '../domain/share_moment.dart';

/// The square card people share: the moment in big type and the app's
/// name. Drawn with fixed colours (not the theme) so the shared image
/// looks the same from light and dark mode.
class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.moment});

  final ShareMoment moment;

  static const _top = Color(0xFF1E3A8A);
  static const _bottom = Color(0xFF2563EB);
  static const _accent = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    final days = moment.days;

    return AspectRatio(
      aspectRatio: 1,
      // Square, with no rounded corners: the captured PNG must not have
      // transparent corners (chat apps flatten them to black). The
      // dialog rounds the preview outside the captured boundary.
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_top, _bottom],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          // A picture: scaled as a whole (FittedBox), so the system text
          // size must not resize its text and break the layout.
          child: MediaQuery.withNoTextScaling(
            child: FittedBox(
              child: SizedBox(
                width: 280,
                height: 280,
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                      child: Icon(moment.icon, size: 40, color: _accent),
                    ),
                    const SizedBox(height: 12),
                    if (days != null)
                      Text(
                        '$days',
                        style: const TextStyle(
                          fontSize: 56,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        (days != null ? 'DAY STREAK' : moment.headline)
                            .toUpperCase(),
                        style: const TextStyle(
                          fontSize: 13,
                          letterSpacing: 3,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      moment.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    if (days == null) ...[
                      const SizedBox(height: 4),
                      Text(
                        moment.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                    const Spacer(),
                    const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 16,
                            color: _accent,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'StreakFlow',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '  ·  Build habits that stick',
                            style:
                                TextStyle(fontSize: 12, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
