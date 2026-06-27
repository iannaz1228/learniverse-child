import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../domain/reward_models.dart';

class LevelBar extends StatelessWidget {
  const LevelBar({super.key, required this.profile});

  final ChildProfile profile;

  @override
  Widget build(BuildContext context) {
    final progress = profile.xpForNextLevel == 0
        ? 1.0
        : profile.xpIntoLevel / profile.xpForNextLevel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Level ${profile.level} · ${profile.xpIntoLevel}/${profile.xpForNextLevel} XP',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white70),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: Colors.white30,
            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.sun),
          ),
        ),
      ],
    );
  }
}
