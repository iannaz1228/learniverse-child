import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routes/app_router.dart';
import '../../shared/widgets/video_background.dart';
import 'abc_challenge_provider.dart';
import 'abc_provider.dart';

class AbcHubScreen extends ConsumerWidget {
  const AbcHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learned = ref.watch(abcProgressProvider);
    final challengeMap = ref.watch(abcChallengeProvider);
    final stagesCompleted = challengeMap.length;
    final totalLetters = kAlphabet.length; // 26

    return Scaffold(
      backgroundColor: Colors.black,
      body: VideoBackground(
        videoAsset: 'assets/video/abc_bg.mp4',
        overlayOpacity: 0.45,
        cropBottomFraction: 0.08,
        volume: 1.0,
        child: SafeArea(
            child: Column(
              children: [
                // ── App bar ────────────────────────────────────────────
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
                        'ABC Adventures 🔤',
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

                const SizedBox(height: 24),

                // ── Game cards ─────────────────────────────────────────
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        // Card 1 — ABC Learn
                        _AbcGameCard(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF312E81),
                              Color(0xFF4338CA),
                              Color(0xFF6366F1),
                            ],
                          ),
                          glowColor: const Color(0xFF6366F1),
                          tag: 'ALPHABET EXPLORER',
                          title: 'ABC Learn',
                          subtitle: 'Tap each letter, learn the words!',
                          statsLabel:
                              '${learned.length} / $totalLetters letters learned',
                          decorEmoji: '🔤',
                          decorEmoji2: '📖',
                          bgDecorEmoji: '⭐',
                          onTap: () => context.push(AppRoutes.abcLearn),
                        ),

                        const SizedBox(height: 16),

                        // Card 2 — Word Match
                        _AbcGameCard(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF1E1B4B),
                              Color(0xFF312E81),
                              Color(0xFF6366F1),
                            ],
                          ),
                          glowColor: const Color(0xFF818CF8),
                          tag: 'PICTURE QUIZ',
                          title: 'Word Match',
                          subtitle: 'See the picture, pick the word!',
                          statsLabel: '26 words to match',
                          decorEmoji: '🔍',
                          decorEmoji2: '🖼️',
                          bgDecorEmoji: '🌟',
                          onTap: () => context.push(AppRoutes.wordMatch),
                        ),

                        const SizedBox(height: 16),

                        // Card 3 — Missing Letter
                        _AbcGameCard(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF1A0533),
                              Color(0xFF2D1B69),
                              Color(0xFF7C3AED),
                            ],
                          ),
                          glowColor: const Color(0xFFA78BFA),
                          tag: 'SPELLING BOOST',
                          title: 'Missing Letter',
                          subtitle: 'Find the letter hiding in the word!',
                          statsLabel: '26 words to complete',
                          decorEmoji: '🔡',
                          decorEmoji2: '❓',
                          bgDecorEmoji: '💜',
                          onTap: () => context.push(AppRoutes.missingLetter),
                        ),

                        const SizedBox(height: 16),

                        // Card 4 — ABC Adventure
                        _AbcGameCard(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF581C87),
                              Color(0xFF7C3AED),
                              Color(0xFFA78BFA),
                            ],
                          ),
                          glowColor: const Color(0xFF7C3AED),
                          tag: 'SPELLING CHALLENGE',
                          title: 'ABC Adventure',
                          subtitle: 'Spell words & earn stars!',
                          statsLabel:
                              '$stagesCompleted / $totalLetters stages cleared',
                          decorEmoji: '🏆',
                          decorEmoji2: '✨',
                          bgDecorEmoji: '💫',
                          onTap: () => context.push(AppRoutes.abcMap),
                        ),

                        const Spacer(),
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

// ── Game card ─────────────────────────────────────────────────────────────────

class _AbcGameCard extends StatefulWidget {
  const _AbcGameCard({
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
  State<_AbcGameCard> createState() => _AbcGameCardState();
}

class _AbcGameCardState extends State<_AbcGameCard>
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
      builder: (_, __) => GestureDetector(
        onTap: widget.onTap,
        child: Container(
          height: 160,
          decoration: BoxDecoration(
            gradient: widget.gradient,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: widget.glowColor
                    .withValues(alpha: 0.30 + _glow.value * 0.25),
                blurRadius: 18 + _glow.value * 14,
                spreadRadius: _glow.value * 2,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Bg decor
              Positioned(
                top: 12,
                right: 88,
                child: Text(
                  widget.bgDecorEmoji,
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white
                        .withValues(alpha: 0.22 + _glow.value * 0.12),
                  ),
                ),
              ),
              Positioned(
                bottom: 14,
                right: 64,
                child: Text(
                  widget.bgDecorEmoji,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white
                        .withValues(alpha: 0.15 + _glow.value * 0.08),
                  ),
                ),
              ),
              // Large emoji right side
              Positioned(
                right: 12,
                bottom: 0,
                child: Text(widget.decorEmoji,
                    style: const TextStyle(fontSize: 70)),
              ),
              Positioned(
                right: 58,
                top: 10,
                child: Text(widget.decorEmoji2,
                    style: const TextStyle(fontSize: 24)),
              ),
              // Content
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 110, 18),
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
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                            shadows: [
                              Shadow(color: Colors.black38, blurRadius: 4)
                            ],
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.subtitle,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.80),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Text(
                          widget.statsLabel,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 11,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.45),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            widget.ctaLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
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

