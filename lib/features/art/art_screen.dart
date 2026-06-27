import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routes/app_router.dart';
import '../../shared/widgets/video_background.dart';
import '../puzzle/puzzle_provider.dart';
import '../dot_to_dot/dot_to_dot_provider.dart';
import 'my_art_provider.dart';

class ArtScreen extends ConsumerWidget {
  const ArtScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final puzzleMap = ref.watch(puzzleChallengeProvider);
    final stagesCompleted = puzzleMap.length;
    final traceMap = ref.watch(traceProgressProvider);
    final traceCompleted = traceMap.length;
    final savedArt = ref.watch(myArtProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: VideoBackground(
        videoAsset: 'assets/video/art_bg.mp4',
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
                        'Art Explorers 🎨',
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
                        // Card 1 — Puzzle Adventure (active)
                        _ArtGameCard(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF7C2D12),
                              Color(0xFFC2410C),
                              Color(0xFFF97316),
                            ],
                          ),
                          glowColor: const Color(0xFFF97316),
                          tag: 'PUZZLE ADVENTURE',
                          title: 'Jigsaw Puzzle',
                          subtitle: 'Piece together the pictures!',
                          statsLabel:
                              '$stagesCompleted / $kPuzzleStageCount stages cleared',
                          decorEmoji: '🧩',
                          decorEmoji2: '🖼️',
                          bgDecorEmoji: '✨',
                          onTap: () => context.push(AppRoutes.puzzleMap),
                        ),

                        const SizedBox(height: 16),

                        // Card 2 — Dot to Dot (active)
                        _ArtGameCard(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF064E3B),
                              Color(0xFF065F46),
                              Color(0xFF10B981),
                            ],
                          ),
                          glowColor: const Color(0xFF10B981),
                          tag: 'DOT TO DOT',
                          title: 'Connect the Dots',
                          subtitle: 'Swipe through the dots to trace numbers & letters!',
                          statsLabel: '$traceCompleted / $kTraceStageCount traced',
                          decorEmoji: '✏️',
                          decorEmoji2: '🔢',
                          bgDecorEmoji: '⭐',
                          onTap: () => context.push(AppRoutes.dotMap),
                        ),

                        const SizedBox(height: 16),

                        // Card 3 — Coloring Book (active)
                        _ArtGameCard(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF4A044E),
                              Color(0xFF7E22CE),
                              Color(0xFFC026D3),
                            ],
                          ),
                          glowColor: const Color(0xFFC026D3),
                          tag: 'COLORING BOOK',
                          title: 'Color It!',
                          subtitle: 'Tap a region and fill it with color!',
                          statsLabel: '20 pictures to color!',
                          decorEmoji: '🎨',
                          decorEmoji2: '🖌️',
                          bgDecorEmoji: '✨',
                          onTap: () => context.push(AppRoutes.coloring),
                        ),

                        const SizedBox(height: 16),

                        // Card 4 — My Art Gallery
                        _ArtGameCard(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF78350F),
                              Color(0xFFB45309),
                              Color(0xFFF59E0B),
                            ],
                          ),
                          glowColor: const Color(0xFFF59E0B),
                          tag: 'MY GALLERY',
                          title: 'My Art Gallery',
                          subtitle: 'See all your saved paintings!',
                          statsLabel: savedArt.isEmpty
                              ? 'No paintings saved yet'
                              : '${savedArt.length} painting${savedArt.length == 1 ? '' : 's'} saved',
                          decorEmoji: '🖼️',
                          decorEmoji2: '⭐',
                          bgDecorEmoji: '✨',
                          ctaLabel: 'View →',
                          onTap: () => context.push(AppRoutes.myArt),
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

class _ArtGameCard extends StatefulWidget {
  const _ArtGameCard({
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
    this.isLocked = false,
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
  final bool isLocked;
  final VoidCallback onTap;

  @override
  State<_ArtGameCard> createState() => _ArtGameCardState();
}

class _ArtGameCardState extends State<_ArtGameCard>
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
        onTap: widget.isLocked ? null : widget.onTap,
        child: Opacity(
          opacity: widget.isLocked ? 0.65 : 1.0,
          child: Container(
            height: 160,
            decoration: BoxDecoration(
              gradient: widget.gradient,
              borderRadius: BorderRadius.circular(28),
              boxShadow: widget.isLocked
                  ? []
                  : [
                      BoxShadow(
                        color: widget.glowColor
                            .withValues(alpha: 0.28 + _glow.value * 0.22),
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
                      color: Colors.white.withValues(
                          alpha: widget.isLocked
                              ? 0.15
                              : 0.22 + _glow.value * 0.12),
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
                      color: Colors.white.withValues(alpha: 0.12),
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
                if (widget.isLocked)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.lock_rounded,
                          color: Colors.white70, size: 14),
                    ),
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
      ),
    );
  }
}

