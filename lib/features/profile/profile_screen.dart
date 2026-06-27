import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shared/domain/reward_models.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/widgets/avatar_with_border.dart';
import '../settings/settings_notifier.dart';
import '../../features/abc/abc_provider.dart';
import '../../features/abc/abc_challenge_provider.dart';
import '../../features/math/math_challenge_provider.dart';
import '../../features/puzzle/puzzle_provider.dart';
import '../../features/science/space_provider.dart';
import '../../features/science/animal_provider.dart';
import '../../features/math/shape_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final abcLearned = ref.watch(abcProgressProvider);
    final abcChallenge = ref.watch(abcChallengeProvider);
    final mathChallenge = ref.watch(mathChallengeProvider);
    final puzzleChallenge = ref.watch(puzzleChallengeProvider);
    final planetsFound = ref.watch(spaceProvider);
    final animalsFound = ref.watch(animalProvider);
    final shapesFound = ref.watch(shapeProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F0A1E), Color(0xFF1A1040), Color(0xFF2D1B69)],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              // ── Header ───────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white),
                      ),
                      const Text(
                        'My Progress',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Avatar + name + level ────────────────────────────────
              SliverToBoxAdapter(
                child: _HeroCard(profile: profile),
              ),

              // ── XP progress bar ──────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _XpBar(profile: profile),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // ── Stats grid ───────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('Activity'),
                      const SizedBox(height: 10),
                      _StatsGrid(children: [
                        _StatTile(
                          emoji: '🔥',
                          value: '${profile.streakCurrent}',
                          label: 'Day Streak',
                          color: const Color(0xFFF97316),
                        ),
                        _StatTile(
                          emoji: '🏆',
                          value: '${profile.streakLongest}',
                          label: 'Best Streak',
                          color: const Color(0xFFEAB308),
                        ),
                        _StatTile(
                          emoji: '⭐',
                          value: '${profile.xp}',
                          label: 'Total XP',
                          color: const Color(0xFF8B5CF6),
                        ),
                        _StatTile(
                          emoji: '🪙',
                          imagePath: 'assets/images/icons/coin-icon.png',
                          value: '${profile.coins}',
                          label: 'Coins',
                          color: const Color(0xFFF59E0B),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // ── Learning stats ───────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('Learning'),
                      const SizedBox(height: 10),
                      _StatsGrid(children: [
                        _StatTile(
                          emoji: '🔤',
                          value: '${abcLearned.length}/26',
                          label: 'Letters',
                          color: const Color(0xFF6366F1),
                        ),
                        _StatTile(
                          emoji: '✏️',
                          value: '${abcChallenge.length}/26',
                          label: 'Spellings',
                          color: const Color(0xFF06B6D4),
                        ),
                        _StatTile(
                          emoji: '🔢',
                          value: '${mathChallenge.length}/40',
                          label: 'Math Stages',
                          color: const Color(0xFF10B981),
                        ),
                        _StatTile(
                          emoji: '🧩',
                          value: '${puzzleChallenge.length}/24',
                          label: 'Puzzles',
                          color: const Color(0xFFF97316),
                        ),
                        _StatTile(
                          emoji: '🪐',
                          value: '${planetsFound.length}/10',
                          label: 'Planets',
                          color: const Color(0xFF3B82F6),
                        ),
                        _StatTile(
                          emoji: '🦁',
                          value: '${animalsFound.length}/32',
                          label: 'Animals',
                          color: const Color(0xFF22C55E),
                        ),
                        _StatTile(
                          emoji: '🔷',
                          value: '${shapesFound.length}/8',
                          label: 'Shapes',
                          color: const Color(0xFFEC4899),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // ── Badges ───────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('Badges'),
                      const SizedBox(height: 10),
                      _BadgesRow(earned: profile.badges),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.55),
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
        ),
      );
}

// ── Hero card ─────────────────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.profile});
  final ChildProfile profile;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4C1D95), Color(0xFF6D28D9), Color(0xFF7C3AED)],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7C3AED).withValues(alpha: 0.40),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            // Avatar + equipped border
            AvatarWithBorder(
              size: 72,
              avatarUrl: profile.avatarUrl,
              emoji: resolveAvatar(profile),
              nickname: profile.nickname,
              equippedBorderId: profile.equippedBorderId,
              bgColor: Colors.white.withValues(alpha: 0.15),
            ),

            const SizedBox(width: 16),

            // Name + level
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.nickname,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: Colors.amber.withValues(alpha: 0.50)),
                        ),
                        child: Text(
                          '⭐ Level ${profile.level}',
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${profile.coins} coins  •  ${profile.xp} XP',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── XP bar ────────────────────────────────────────────────────────────────────

class _XpBar extends StatelessWidget {
  const _XpBar({required this.profile});
  final ChildProfile profile;

  @override
  Widget build(BuildContext context) {
    final progress = profile.xpForNextLevel == 0
        ? 1.0
        : profile.xpIntoLevel / profile.xpForNextLevel;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Level ${profile.level}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800),
              ),
              Text(
                '${profile.xpIntoLevel} / ${profile.xpForNextLevel} XP',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.60), fontSize: 12),
              ),
              Text(
                'Level ${profile.level + 1}',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.50),
                    fontSize: 14,
                    fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: const AlwaysStoppedAnimation(Color(0xFFA78BFA)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stats grid ────────────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: children,
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.emoji,
    required this.value,
    required this.label,
    required this.color,
    this.imagePath,
  });

  final String emoji;
  final String? imagePath;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (imagePath != null)
            Image.asset(imagePath!, width: 26, height: 26, fit: BoxFit.contain)
          else
            Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.60),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Badges row ────────────────────────────────────────────────────────────────

class _BadgesRow extends StatelessWidget {
  const _BadgesRow({required this.earned});
  final List<String> earned;

  @override
  Widget build(BuildContext context) {
    if (badgeRules.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: badgeRules.map((rule) {
        final isEarned = earned.contains(rule.badge.id);
        return _BadgeTile(badge: rule.badge, isEarned: isEarned);
      }).toList(),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge, required this.isEarned});
  final Badge badge;
  final bool isEarned;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isEarned ? 1.0 : 0.35,
      child: Container(
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: isEarned
              ? Colors.amber.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isEarned
                ? Colors.amber.withValues(alpha: 0.50)
                : Colors.white.withValues(alpha: 0.10),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(badge.emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(height: 4),
            Text(
              badge.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isEarned ? Colors.amber : Colors.white54,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
