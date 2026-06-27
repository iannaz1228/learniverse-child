import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routes/app_router.dart';
import 'number_tracing_provider.dart';

// ── Selection screen ──────────────────────────────────────────────────────────

class NumberTracingScreen extends ConsumerWidget {
  const NumberTracingScreen({super.key});

  static const Color _accent = Color(0xFF0EA5E9);
  static const Color _accentDark = Color(0xFF0369A1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(numberTracingProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0C2340), Color(0xFF0369A1), Color(0xFF0EA5E9)],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ─────────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white),
                    ),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Number Tracing 🔢',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'Trace numbers 0 – 100!',
                            style:
                                TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    // Progress badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${progress.length}/101',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // ── Number grid (0–100 grouped by tens) ───────────────────────
              Expanded(
                child: ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  itemCount: 12, // 11 groups (0-9, 10-19, …, 100)
                  itemBuilder: (ctx, groupIdx) {
                    final start = groupIdx * 10;
                    final end =
                        groupIdx == 10 ? 100 : (start + 9).clamp(0, 100);
                    final label =
                        groupIdx == 10 ? '100' : '$start – $end';

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Group header
                        Padding(
                          padding: const EdgeInsets.fromLTRB(0, 14, 0, 8),
                          child: Row(
                            children: [
                              Text(
                                label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                    height: 1,
                                    color:
                                        Colors.white.withValues(alpha: 0.2)),
                              ),
                            ],
                          ),
                        ),
                        // Grid of numbers in this group
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: groupIdx == 10 ? 1 : 5,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: groupIdx == 10 ? 4.0 : 1.1,
                          children: [
                            for (int n = start; n <= end; n++)
                              _NumberTile(
                                number: n,
                                result: progress[n],
                                accent: _accent,
                                accentDark: _accentDark,
                                onTap: () => context.push(
                                    AppRoutes.numberTracingPlay,
                                    extra: n),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumberTile extends StatelessWidget {
  const _NumberTile({
    required this.number,
    required this.result,
    required this.accent,
    required this.accentDark,
    required this.onTap,
  });

  final int number;
  final NumberTracingResult? result;
  final Color accent, accentDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = result != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: done
              ? accent.withValues(alpha: 0.82)
              : Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: done
                ? Colors.white.withValues(alpha: 0.35)
                : Colors.white.withValues(alpha: 0.15),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (done)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  3,
                  (i) => Icon(
                    i < result!.stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: i < result!.stars
                        ? const Color(0xFFFBBF24)
                        : Colors.white.withValues(alpha: 0.25),
                    size: 8,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
