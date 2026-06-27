import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routes/app_router.dart';
import '../../shared/widgets/video_background.dart';
import 'space_provider.dart';
import 'animal_provider.dart';
import 'elements/providers/element_provider.dart';

class ScienceScreen extends ConsumerWidget {
  const ScienceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discovered = ref.watch(spaceProvider);
    final animalsDiscovered = ref.watch(animalProvider);
    final elementsDiscovered = ref.watch(elementDiscoveryProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: VideoBackground(
        videoAsset: 'assets/video/science_bg.mp4',
        overlayOpacity: 0.40,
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
                      'Science Stars 🔬',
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

              const SizedBox(height: 12),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Explore the universe!',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    shadows: const [Shadow(color: Colors.black45, blurRadius: 4)],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ── Game cards ─────────────────────────────────────────
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SingleChildScrollView(
                    child: Column(
                    children: [
                      // Card 1 — Space Explorer (active)
                      _ScienceCard(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF0A0A2E),
                            Color(0xFF1A1A5E),
                            Color(0xFF2D2D9F),
                          ],
                        ),
                        glowColor: const Color(0xFF6666FF),
                        tag: 'SPACE EXPLORER',
                        title: 'Solar System',
                        subtitle: 'Tap planets to discover the cosmos!',
                        statsLabel: discovered.isEmpty
                            ? 'Tap a planet to start!'
                            : '${discovered.length} / 10 discovered',
                        decorEmoji: '🚀',
                        decorEmoji2: '🪐',
                        bgDecorEmoji: '⭐',
                        onTap: () => context.push(AppRoutes.spaceExplorer),
                      ),

                      const SizedBox(height: 16),

                      // Card 2 — Animal Kingdom
                      _ScienceCard(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF052E16),
                            Color(0xFF14532D),
                            Color(0xFF15803D),
                          ],
                        ),
                        glowColor: const Color(0xFF4ADE80),
                        tag: 'ANIMAL KINGDOM',
                        title: 'Animal Kingdom',
                        subtitle: 'Discover animals & learn fun facts!',
                        statsLabel: animalsDiscovered.isEmpty
                            ? 'Tap an animal to start!'
                            : '${animalsDiscovered.length} / 32 discovered',
                        decorEmoji: '🦁',
                        decorEmoji2: '🐧',
                        bgDecorEmoji: '🌿',
                        onTap: () => context.push(AppRoutes.animalKingdom),
                      ),

                      const SizedBox(height: 16),

                      // Card 3 — Baby Match
                      _ScienceCard(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF451A03),
                            Color(0xFF92400E),
                            Color(0xFFF97316),
                          ],
                        ),
                        glowColor: const Color(0xFFFB923C),
                        tag: 'BABY ANIMALS',
                        title: 'Baby Match',
                        subtitle: 'Match each parent to their baby!',
                        statsLabel: '10 parent–baby pairs',
                        decorEmoji: '🍼',
                        decorEmoji2: '🐾',
                        bgDecorEmoji: '🌿',
                        onTap: () => context.push(AppRoutes.babyMatch),
                      ),

                      const SizedBox(height: 16),

                      // Card 4 — Periodic Table
                      _ScienceCard(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF0C1445),
                            Color(0xFF1A237E),
                            Color(0xFF283593),
                          ],
                        ),
                        glowColor: const Color(0xFF5C6BC0),
                        tag: 'PERIODIC TABLE',
                        title: 'Elements',
                        subtitle: 'Discover all 118 elements!',
                        statsLabel: elementsDiscovered.isEmpty
                            ? 'Tap an element to start!'
                            : '${elementsDiscovered.length} / 118 discovered',
                        decorEmoji: '⚗️',
                        decorEmoji2: '🔬',
                        bgDecorEmoji: '⚛️',
                        onTap: () => context.push(AppRoutes.periodicTable),
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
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

// ── Science card ──────────────────────────────────────────────────────────────

class _ScienceCard extends StatefulWidget {
  const _ScienceCard({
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
  final bool isLocked;
  final VoidCallback onTap;

  @override
  State<_ScienceCard> createState() => _ScienceCardState();
}

class _ScienceCardState extends State<_ScienceCard>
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
          opacity: widget.isLocked ? 0.60 : 1.0,
          child: Container(
            height: 160,
            decoration: BoxDecoration(
              gradient: widget.gradient,
              borderRadius: BorderRadius.circular(28),
              boxShadow: widget.isLocked
                  ? []
                  : [
                      BoxShadow(
                        color: widget.glowColor.withValues(
                            alpha: 0.28 + _glow.value * 0.22),
                        blurRadius: 18 + _glow.value * 14,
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
                  child: Text(widget.bgDecorEmoji,
                      style: TextStyle(
                          fontSize: 18,
                          color: Colors.white.withValues(
                              alpha: 0.22 + _glow.value * 0.12))),
                ),
                Positioned(
                  bottom: 14,
                  right: 64,
                  child: Text(widget.bgDecorEmoji,
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.12))),
                ),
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
                              widget.isLocked ? 'Soon →' : 'Play Now →',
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
