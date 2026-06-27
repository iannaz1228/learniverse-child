import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routes/app_router.dart';
import 'quiz_provider.dart';

class QuizBannerWidget extends ConsumerWidget {
  const QuizBannerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daily = ref.watch(dailyQuizProvider);
    final weekly = ref.watch(weeklyQuizProvider);
    final dailyDone = daily.isDoneToday;
    final weeklyDone = weekly.isDoneThisWeek;

    return Column(
      children: [
        _DailyBanner(daily: daily, done: dailyDone),
        const SizedBox(height: 10),
        _WeeklyBanner(weekly: weekly, done: weeklyDone),
      ],
    );
  }
}

// ── Daily banner ──────────────────────────────────────────────────────────────

class _DailyBanner extends StatelessWidget {
  const _DailyBanner({required this.daily, required this.done});

  final DailyQuizState daily;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: done ? null : () => context.push(AppRoutes.dailyQuiz),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: done
                ? [const Color(0xFF1E3A2F), const Color(0xFF14532D)]
                : [const Color(0xFF2E1065), const Color(0xFF4C1D95)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: done
                ? const Color(0xFF34D399).withValues(alpha: 0.4)
                : const Color(0xFF818CF8).withValues(alpha: 0.5),
            width: done ? 1.5 : 1,
          ),
          boxShadow: done
              ? []
              : [
                  BoxShadow(
                    color: const Color(0xFF4C1D95).withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Row(
          children: [
            // Owl mascot
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  done ? '✅' : '🦉',
                  style: const TextStyle(fontSize: 26),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    done ? 'Daily Quiz — Done! ✓' : 'Daily Quiz',
                    style: TextStyle(
                      color: done
                          ? const Color(0xFF34D399)
                          : Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    done
                        ? 'Come back tomorrow for more!'
                        : '5 questions • 3 min • 25 XP',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (daily.streak > 0) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 3),
                    Text(
                      '${daily.streak}',
                      style: const TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (!done) ...[
              const Icon(Icons.arrow_forward_ios_rounded,
                  color: Colors.white54, size: 16),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Weekly banner ─────────────────────────────────────────────────────────────

class _WeeklyBanner extends StatelessWidget {
  const _WeeklyBanner({required this.weekly, required this.done});

  final WeeklyQuizState weekly;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: done ? null : () => context.push(AppRoutes.weeklyQuiz),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: done
                ? [const Color(0xFF1E3A2F), const Color(0xFF14532D)]
                : [const Color(0xFF0C2A1A), const Color(0xFF064E3B)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: done
                ? const Color(0xFF34D399).withValues(alpha: 0.4)
                : const Color(0xFF10B981).withValues(alpha: 0.5),
            width: done ? 1.5 : 1,
          ),
          boxShadow: done
              ? []
              : [
                  BoxShadow(
                    color: const Color(0xFF064E3B).withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  done ? '✅' : '📚',
                  style: const TextStyle(fontSize: 26),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    done ? 'Weekly Quiz — Done! ✓' : 'Weekly Quiz',
                    style: TextStyle(
                      color: done
                          ? const Color(0xFF34D399)
                          : Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    done
                        ? 'Best: ${weekly.bestScore}/12 — resets Monday'
                        : '12 questions • 8 min • 50 XP',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (done && weekly.lastScore == 12) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  '🏆 Perfect',
                  style: TextStyle(
                      color: Colors.amber,
                      fontWeight: FontWeight.w900,
                      fontSize: 12),
                ),
              ),
            ] else if (!done) ...[
              const Icon(Icons.arrow_forward_ios_rounded,
                  color: Colors.white54, size: 16),
            ],
          ],
        ),
      ),
    );
  }
}
