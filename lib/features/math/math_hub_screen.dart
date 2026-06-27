import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routes/app_router.dart';
import '../../shared/widgets/video_background.dart';
import 'math_challenge_provider.dart';
import 'math_provider.dart';
import 'shape_provider.dart';

class MathHubScreen extends ConsumerWidget {
  const MathHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completed = ref.watch(mathProgressProvider);
    final challengeMap = ref.watch(mathChallengeProvider);
    final shapesFound = ref.watch(shapeProvider);
    final stagesCompleted = challengeMap.length;
    int nextChallengeIdx = kMathStageCount;
    for (int i = 0; i < kMathStageCount; i++) {
      if (!challengeMap.containsKey(i)) {
        nextChallengeIdx = i;
        break;
      }
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: VideoBackground(
        videoAsset: 'assets/video/math_bg.mp4',
        overlayOpacity: 0.35,
        cropBottomFraction: 0.08,
        volume: 1.0,
        child: SafeArea(
          child: Column(
            children: [
              // ── App bar ──────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white),
                    ),
                    const Text(
                      'Math Magic 🐠',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        shadows: [
                          Shadow(color: Colors.black54, blurRadius: 6)
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Pick your game!',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    shadows: const [
                      Shadow(color: Colors.black45, blurRadius: 4)
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Game cards (scrollable) ───────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    children: [
                      // Card 1 — Tap & Count
                      _GameCard(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF0C4A6E),
                            Color(0xFF0369A1),
                            Color(0xFF0EA5E9),
                          ],
                        ),
                        glowColor: const Color(0xFF0EA5E9),
                        tag: 'COUNTING GAME',
                        title: 'Tap & Count',
                        subtitle: 'Tap the fish and fill the box!',
                        statsLabel:
                            '${completed.length} / 10 numbers done',
                        decorEmoji: '🐠',
                        decorEmoji2: '🐟',
                        bgDecorEmoji: '🫧',
                        onTap: () => context.push(AppRoutes.mathCount),
                      ),

                      const SizedBox(height: 14),

                      // Card 2 — Math Adventure
                      _GameCard(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF4C1D95),
                            Color(0xFF7C3AED),
                            Color(0xFF8B5CF6),
                          ],
                        ),
                        glowColor: const Color(0xFF7C3AED),
                        tag: 'CHALLENGE MAP',
                        title: 'Math Adventure',
                        subtitle: 'Solve puzzles & earn stars!',
                        statsLabel:
                            '$stagesCompleted / $kMathStageCount stages cleared',
                        decorEmoji: '⭐',
                        decorEmoji2: '🏆',
                        bgDecorEmoji: '✨',
                        ctaLabel: nextChallengeIdx < kMathStageCount
                            ? 'Continue →'
                            : 'Replay →',
                        onTap: () => context.push(AppRoutes.mathMap),
                      ),

                      const SizedBox(height: 14),

                      // Card 3 — Shape Explorer
                      _GameCard(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF831843),
                            Color(0xFFBE185D),
                            Color(0xFFEC4899),
                          ],
                        ),
                        glowColor: const Color(0xFFEC4899),
                        tag: 'SHAPES',
                        title: 'Shape Explorer',
                        subtitle: 'Tap shapes to learn fun facts!',
                        statsLabel:
                            '${shapesFound.length} / 8 shapes found',
                        decorEmoji: '🔷',
                        decorEmoji2: '⭐',
                        bgDecorEmoji: '🔶',
                        onTap: () => context.push(AppRoutes.shapeExplorer),
                      ),

                      const SizedBox(height: 14),

                      // Card 4 — Counting Tap
                      _GameCard(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF1C0A00),
                            Color(0xFF92400E),
                            Color(0xFFF59E0B),
                          ],
                        ),
                        glowColor: const Color(0xFFF59E0B),
                        tag: 'COUNTING',
                        title: 'Counting Tap',
                        subtitle: 'Tap objects and pick the right number!',
                        statsLabel: '10 rounds · 1 to 10',
                        decorEmoji: '🍎',
                        decorEmoji2: '🔢',
                        bgDecorEmoji: '🍩',
                        onTap: () => context.push(AppRoutes.countingTap),
                      ),

                      const SizedBox(height: 14),

                      // Card 5 — Pattern Game
                      _GameCard(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF042F2E),
                            Color(0xFF0F766E),
                            Color(0xFF2DD4BF),
                          ],
                        ),
                        glowColor: const Color(0xFF2DD4BF),
                        tag: 'PATTERNS',
                        title: 'Pattern Game',
                        subtitle: 'What comes next in the sequence?',
                        statsLabel: '15 patterns · AB · ABC · AAB',
                        decorEmoji: '🔁',
                        decorEmoji2: '🦁',
                        bgDecorEmoji: '🐘',
                        onTap: () => context.push(AppRoutes.patternGame),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Game selection card ────────────────────────────────────────────────────────

class _GameCard extends StatefulWidget {
  const _GameCard({
    required this.gradient,
    required this.glowColor,
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.statsLabel,
    required this.decorEmoji,
    required this.decorEmoji2,
    required this.bgDecorEmoji,
    required this.onTap,
    this.ctaLabel = 'Play Now →',
  });

  final Gradient gradient;
  final Color glowColor;
  final String tag;
  final String title;
  final String subtitle;
  final String statsLabel;
  final String decorEmoji;
  final String decorEmoji2;
  final String bgDecorEmoji;
  final String ctaLabel;
  final VoidCallback onTap;

  @override
  State<_GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<_GameCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _glow = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glow,
      builder: (_, child) => GestureDetector(
        onTap: widget.onTap,
        child: Container(
          height: 150,
          decoration: BoxDecoration(
            gradient: widget.gradient,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: widget.glowColor
                    .withValues(alpha: 0.28 + _glow.value * 0.22),
                blurRadius: 16 + _glow.value * 12,
                spreadRadius: _glow.value * 2,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                top: 12,
                right: 88,
                child: Text(
                  widget.bgDecorEmoji,
                  style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withValues(
                          alpha: 0.22 + _glow.value * 0.12)),
                ),
              ),
              Positioned(
                bottom: 14,
                right: 64,
                child: Text(
                  widget.bgDecorEmoji,
                  style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.12)),
                ),
              ),
              Positioned(
                right: 10,
                bottom: 0,
                child: Text(widget.decorEmoji,
                    style: const TextStyle(fontSize: 66)),
              ),
              Positioned(
                right: 54,
                top: 8,
                child: Text(widget.decorEmoji2,
                    style: const TextStyle(fontSize: 22)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 106, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        widget.tag,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                            shadows: [
                              Shadow(color: Colors.black38, blurRadius: 4)
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.80),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            widget.statsLabel,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.65),
                              fontSize: 10,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.45),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            widget.ctaLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
