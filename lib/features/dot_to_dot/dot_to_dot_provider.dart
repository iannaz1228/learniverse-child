import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';

// ── Character definition ──────────────────────────────────────────────────────

class TraceCharDef {
  const TraceCharDef({
    required this.char,
    required this.category, // 'number' | 'upper' | 'lower'
    required this.dots,     // stroke-order, normalized 0–1
  });
  final String char;
  final String category;
  final List<Offset> dots;
}

class TraceStageResult {
  const TraceStageResult({required this.stars});
  final int stars;
  Map<String, dynamic> toMap() => {'stars': stars};
  factory TraceStageResult.fromMap(Map m) =>
      TraceStageResult(stars: (m['stars'] as int?) ?? 1);
}

int calcTraceStars(int lifts) {
  if (lifts == 0) return 3;
  if (lifts <= 2) return 2;
  return 1;
}

const kTraceStageCount = 52;

// ── Category metadata ─────────────────────────────────────────────────────────

class TraceCatDef {
  const TraceCatDef({
    required this.key,
    required this.name,
    required this.emoji,
    required this.color,
    required this.start,
    required this.end,
  });
  final String key, name, emoji;
  final Color color;
  final int start, end;
}

const kTraceCategories = <TraceCatDef>[
  TraceCatDef(key: 'upper',  name: 'Uppercase', emoji: '🔠', color: Color(0xFF10B981), start: 0,  end: 25),
  TraceCatDef(key: 'lower',  name: 'Lowercase', emoji: '🔡', color: Color(0xFFF97316), start: 26, end: 51),
];

TraceCharDef traceCharDef(int idx) => _kChars[idx];
TraceCatDef traceCatFor(int idx) =>
    kTraceCategories.firstWhere((c) => idx >= c.start && idx <= c.end);

// ── 62 character definitions ──────────────────────────────────────────────────
// Dots are in normalized 0–1 canvas space, in stroke order.

const _kChars = <TraceCharDef>[
  // ── Uppercase A–Z (idx 0–25) ──────────────────────────────────────────────
  TraceCharDef(char: 'A', category: 'upper', dots: [
    Offset(0.12, 0.9), Offset(0.5, 0.1), Offset(0.88, 0.9),
    Offset(0.7, 0.55), Offset(0.3, 0.55),
  ]),
  TraceCharDef(char: 'B', category: 'upper', dots: [
    Offset(0.2, 0.1), Offset(0.2, 0.9),
    Offset(0.55, 0.88), Offset(0.78, 0.72), Offset(0.55, 0.5),
    Offset(0.2, 0.5), Offset(0.6, 0.38), Offset(0.78, 0.25), Offset(0.55, 0.1),
  ]),
  TraceCharDef(char: 'C', category: 'upper', dots: [
    Offset(0.8, 0.22), Offset(0.55, 0.1), Offset(0.25, 0.2),
    Offset(0.12, 0.45), Offset(0.12, 0.65), Offset(0.28, 0.85),
    Offset(0.55, 0.9), Offset(0.8, 0.8),
  ]),
  TraceCharDef(char: 'D', category: 'upper', dots: [
    Offset(0.2, 0.1), Offset(0.2, 0.9),
    Offset(0.5, 0.88), Offset(0.78, 0.7), Offset(0.88, 0.5),
    Offset(0.78, 0.3), Offset(0.5, 0.12),
  ]),
  TraceCharDef(char: 'E', category: 'upper', dots: [
    Offset(0.78, 0.1), Offset(0.18, 0.1),
    Offset(0.18, 0.9), Offset(0.78, 0.9),
    Offset(0.18, 0.88), Offset(0.18, 0.5), Offset(0.65, 0.5),
  ]),
  TraceCharDef(char: 'F', category: 'upper', dots: [
    Offset(0.78, 0.1), Offset(0.18, 0.1),
    Offset(0.18, 0.5), Offset(0.65, 0.5),
    Offset(0.18, 0.52), Offset(0.18, 0.9),
  ]),
  TraceCharDef(char: 'G', category: 'upper', dots: [
    Offset(0.8, 0.22), Offset(0.52, 0.1), Offset(0.25, 0.2),
    Offset(0.12, 0.45), Offset(0.12, 0.65), Offset(0.28, 0.85),
    Offset(0.55, 0.9), Offset(0.8, 0.78), Offset(0.82, 0.55), Offset(0.5, 0.52),
  ]),
  TraceCharDef(char: 'H', category: 'upper', dots: [
    Offset(0.18, 0.1), Offset(0.18, 0.9),
    Offset(0.18, 0.5), Offset(0.82, 0.5),
    Offset(0.82, 0.1), Offset(0.82, 0.9),
  ]),
  TraceCharDef(char: 'I', category: 'upper', dots: [
    Offset(0.3, 0.1), Offset(0.7, 0.1), Offset(0.5, 0.12),
    Offset(0.5, 0.88), Offset(0.3, 0.9), Offset(0.7, 0.9),
  ]),
  TraceCharDef(char: 'J', category: 'upper', dots: [
    Offset(0.35, 0.1), Offset(0.72, 0.1), Offset(0.55, 0.12),
    Offset(0.55, 0.72), Offset(0.4, 0.88), Offset(0.2, 0.82),
  ]),
  TraceCharDef(char: 'K', category: 'upper', dots: [
    Offset(0.22, 0.1), Offset(0.22, 0.9),
    Offset(0.22, 0.5), Offset(0.78, 0.1),
    Offset(0.22, 0.5), Offset(0.78, 0.9),
  ]),
  TraceCharDef(char: 'L', category: 'upper', dots: [
    Offset(0.22, 0.1), Offset(0.22, 0.9), Offset(0.78, 0.9),
  ]),
  TraceCharDef(char: 'M', category: 'upper', dots: [
    Offset(0.12, 0.9), Offset(0.12, 0.1), Offset(0.5, 0.62),
    Offset(0.88, 0.1), Offset(0.88, 0.9),
  ]),
  TraceCharDef(char: 'N', category: 'upper', dots: [
    Offset(0.15, 0.9), Offset(0.15, 0.1), Offset(0.85, 0.9), Offset(0.85, 0.1),
  ]),
  TraceCharDef(char: 'O', category: 'upper', dots: [
    Offset(0.5, 0.1), Offset(0.82, 0.28), Offset(0.82, 0.72),
    Offset(0.5, 0.9), Offset(0.18, 0.72), Offset(0.18, 0.28),
  ]),
  TraceCharDef(char: 'P', category: 'upper', dots: [
    Offset(0.2, 0.9), Offset(0.2, 0.1),
    Offset(0.55, 0.12), Offset(0.78, 0.28), Offset(0.78, 0.45),
    Offset(0.55, 0.58), Offset(0.2, 0.55),
  ]),
  TraceCharDef(char: 'Q', category: 'upper', dots: [
    Offset(0.5, 0.1), Offset(0.82, 0.3), Offset(0.82, 0.7),
    Offset(0.55, 0.88), Offset(0.72, 0.95),
    Offset(0.5, 0.9), Offset(0.18, 0.7), Offset(0.18, 0.3),
  ]),
  TraceCharDef(char: 'R', category: 'upper', dots: [
    Offset(0.2, 0.9), Offset(0.2, 0.1),
    Offset(0.55, 0.12), Offset(0.78, 0.28), Offset(0.78, 0.45),
    Offset(0.55, 0.58), Offset(0.2, 0.55),
    Offset(0.55, 0.6), Offset(0.82, 0.9),
  ]),
  TraceCharDef(char: 'S', category: 'upper', dots: [
    Offset(0.78, 0.2), Offset(0.52, 0.1), Offset(0.25, 0.18),
    Offset(0.15, 0.38), Offset(0.38, 0.52), Offset(0.62, 0.52),
    Offset(0.82, 0.65), Offset(0.72, 0.85), Offset(0.45, 0.9), Offset(0.22, 0.8),
  ]),
  TraceCharDef(char: 'T', category: 'upper', dots: [
    Offset(0.12, 0.1), Offset(0.88, 0.1), Offset(0.5, 0.12), Offset(0.5, 0.9),
  ]),
  TraceCharDef(char: 'U', category: 'upper', dots: [
    Offset(0.18, 0.1), Offset(0.18, 0.72), Offset(0.32, 0.88),
    Offset(0.5, 0.92), Offset(0.68, 0.88), Offset(0.82, 0.72), Offset(0.82, 0.1),
  ]),
  TraceCharDef(char: 'V', category: 'upper', dots: [
    Offset(0.12, 0.1), Offset(0.5, 0.9), Offset(0.88, 0.1),
  ]),
  TraceCharDef(char: 'W', category: 'upper', dots: [
    Offset(0.1, 0.1), Offset(0.28, 0.9), Offset(0.5, 0.5), Offset(0.72, 0.9), Offset(0.9, 0.1),
  ]),
  TraceCharDef(char: 'X', category: 'upper', dots: [
    Offset(0.18, 0.1), Offset(0.5, 0.5), Offset(0.82, 0.9),
    Offset(0.5, 0.52), Offset(0.18, 0.9), Offset(0.82, 0.1),
  ]),
  TraceCharDef(char: 'Y', category: 'upper', dots: [
    Offset(0.15, 0.1), Offset(0.5, 0.52),
    Offset(0.85, 0.1), Offset(0.5, 0.55), Offset(0.5, 0.9),
  ]),
  TraceCharDef(char: 'Z', category: 'upper', dots: [
    Offset(0.18, 0.1), Offset(0.82, 0.1), Offset(0.18, 0.9), Offset(0.82, 0.9),
  ]),

  // ── Lowercase a–z (idx 26–51) ─────────────────────────────────────────────
  // Uses a mid-height range: cap height ~0.25, baseline ~0.82
  // Ascenders up to ~0.1, descenders down to ~0.95
  TraceCharDef(char: 'a', category: 'lower', dots: [
    Offset(0.72, 0.35), Offset(0.5, 0.25), Offset(0.28, 0.32),
    Offset(0.2, 0.52), Offset(0.28, 0.7), Offset(0.52, 0.78),
    Offset(0.72, 0.68), Offset(0.72, 0.35), Offset(0.72, 0.78),
  ]),
  TraceCharDef(char: 'b', category: 'lower', dots: [
    Offset(0.25, 0.1), Offset(0.25, 0.9),
    Offset(0.25, 0.55), Offset(0.48, 0.46), Offset(0.72, 0.55),
    Offset(0.75, 0.68), Offset(0.6, 0.78), Offset(0.35, 0.78), Offset(0.25, 0.68),
  ]),
  TraceCharDef(char: 'c', category: 'lower', dots: [
    Offset(0.72, 0.35), Offset(0.5, 0.25), Offset(0.28, 0.3),
    Offset(0.2, 0.5), Offset(0.28, 0.7), Offset(0.5, 0.78), Offset(0.72, 0.68),
  ]),
  TraceCharDef(char: 'd', category: 'lower', dots: [
    Offset(0.72, 0.1), Offset(0.72, 0.9),
    Offset(0.72, 0.55), Offset(0.5, 0.46), Offset(0.28, 0.55),
    Offset(0.2, 0.68), Offset(0.32, 0.78), Offset(0.55, 0.78), Offset(0.72, 0.68),
  ]),
  TraceCharDef(char: 'e', category: 'lower', dots: [
    Offset(0.2, 0.52), Offset(0.72, 0.52), Offset(0.75, 0.38),
    Offset(0.6, 0.25), Offset(0.35, 0.25), Offset(0.2, 0.42),
    Offset(0.2, 0.62), Offset(0.38, 0.78), Offset(0.65, 0.75),
  ]),
  TraceCharDef(char: 'f', category: 'lower', dots: [
    Offset(0.72, 0.12), Offset(0.5, 0.1), Offset(0.35, 0.18),
    Offset(0.32, 0.38), Offset(0.32, 0.9),
    Offset(0.18, 0.45), Offset(0.62, 0.45),
  ]),
  TraceCharDef(char: 'g', category: 'lower', dots: [
    Offset(0.72, 0.32), Offset(0.52, 0.22), Offset(0.28, 0.28),
    Offset(0.2, 0.48), Offset(0.3, 0.68), Offset(0.52, 0.75),
    Offset(0.72, 0.62), Offset(0.72, 0.25),
    Offset(0.72, 0.85), Offset(0.55, 0.95), Offset(0.3, 0.9),
  ]),
  TraceCharDef(char: 'h', category: 'lower', dots: [
    Offset(0.25, 0.1), Offset(0.25, 0.9),
    Offset(0.25, 0.52), Offset(0.45, 0.42), Offset(0.65, 0.42),
    Offset(0.75, 0.52), Offset(0.75, 0.9),
  ]),
  TraceCharDef(char: 'i', category: 'lower', dots: [
    Offset(0.5, 0.12), Offset(0.5, 0.28), Offset(0.5, 0.82),
  ]),
  TraceCharDef(char: 'j', category: 'lower', dots: [
    Offset(0.55, 0.12), Offset(0.55, 0.28), Offset(0.55, 0.82),
    Offset(0.42, 0.92), Offset(0.28, 0.88), Offset(0.25, 0.75),
  ]),
  TraceCharDef(char: 'k', category: 'lower', dots: [
    Offset(0.25, 0.1), Offset(0.25, 0.9),
    Offset(0.25, 0.52), Offset(0.72, 0.22),
    Offset(0.25, 0.52), Offset(0.72, 0.82),
  ]),
  TraceCharDef(char: 'l', category: 'lower', dots: [
    Offset(0.5, 0.1), Offset(0.5, 0.82), Offset(0.58, 0.9),
  ]),
  TraceCharDef(char: 'm', category: 'lower', dots: [
    Offset(0.18, 0.78), Offset(0.18, 0.32),
    Offset(0.35, 0.22), Offset(0.52, 0.32), Offset(0.52, 0.78),
    Offset(0.52, 0.32), Offset(0.68, 0.22), Offset(0.82, 0.32), Offset(0.82, 0.78),
  ]),
  TraceCharDef(char: 'n', category: 'lower', dots: [
    Offset(0.22, 0.78), Offset(0.22, 0.32),
    Offset(0.42, 0.22), Offset(0.62, 0.22),
    Offset(0.78, 0.38), Offset(0.78, 0.78),
  ]),
  TraceCharDef(char: 'o', category: 'lower', dots: [
    Offset(0.5, 0.25), Offset(0.72, 0.35), Offset(0.78, 0.52),
    Offset(0.72, 0.68), Offset(0.5, 0.78), Offset(0.28, 0.68),
    Offset(0.22, 0.52), Offset(0.28, 0.35),
  ]),
  TraceCharDef(char: 'p', category: 'lower', dots: [
    Offset(0.25, 0.32), Offset(0.25, 0.95),
    Offset(0.25, 0.55), Offset(0.45, 0.45), Offset(0.68, 0.5),
    Offset(0.75, 0.65), Offset(0.62, 0.78), Offset(0.38, 0.78), Offset(0.25, 0.68),
  ]),
  TraceCharDef(char: 'q', category: 'lower', dots: [
    Offset(0.75, 0.32), Offset(0.75, 0.95),
    Offset(0.75, 0.55), Offset(0.55, 0.45), Offset(0.32, 0.5),
    Offset(0.25, 0.65), Offset(0.38, 0.78), Offset(0.62, 0.78), Offset(0.75, 0.68),
  ]),
  TraceCharDef(char: 'r', category: 'lower', dots: [
    Offset(0.25, 0.78), Offset(0.25, 0.32),
    Offset(0.38, 0.22), Offset(0.55, 0.2), Offset(0.68, 0.28),
  ]),
  TraceCharDef(char: 's', category: 'lower', dots: [
    Offset(0.72, 0.32), Offset(0.52, 0.22), Offset(0.28, 0.3),
    Offset(0.22, 0.45), Offset(0.45, 0.52), Offset(0.68, 0.58),
    Offset(0.72, 0.72), Offset(0.5, 0.82), Offset(0.28, 0.75),
  ]),
  TraceCharDef(char: 't', category: 'lower', dots: [
    Offset(0.5, 0.12), Offset(0.5, 0.82), Offset(0.58, 0.9),
    Offset(0.25, 0.42), Offset(0.72, 0.42),
  ]),
  TraceCharDef(char: 'u', category: 'lower', dots: [
    Offset(0.22, 0.32), Offset(0.22, 0.65), Offset(0.35, 0.78),
    Offset(0.5, 0.82), Offset(0.65, 0.78), Offset(0.78, 0.65), Offset(0.78, 0.32),
  ]),
  TraceCharDef(char: 'v', category: 'lower', dots: [
    Offset(0.18, 0.32), Offset(0.5, 0.82), Offset(0.82, 0.32),
  ]),
  TraceCharDef(char: 'w', category: 'lower', dots: [
    Offset(0.1, 0.32), Offset(0.28, 0.82), Offset(0.5, 0.55),
    Offset(0.72, 0.82), Offset(0.9, 0.32),
  ]),
  TraceCharDef(char: 'x', category: 'lower', dots: [
    Offset(0.22, 0.28), Offset(0.5, 0.55), Offset(0.78, 0.82),
    Offset(0.5, 0.57), Offset(0.22, 0.82), Offset(0.78, 0.28),
  ]),
  TraceCharDef(char: 'y', category: 'lower', dots: [
    Offset(0.18, 0.32), Offset(0.5, 0.62),
    Offset(0.82, 0.32), Offset(0.5, 0.65),
    Offset(0.38, 0.88), Offset(0.25, 0.95),
  ]),
  TraceCharDef(char: 'z', category: 'lower', dots: [
    Offset(0.2, 0.25), Offset(0.8, 0.25), Offset(0.2, 0.82), Offset(0.8, 0.82),
  ]),
];

// ── Provider ──────────────────────────────────────────────────────────────────

final traceProgressProvider =
    NotifierProvider<TraceProgressNotifier, Map<int, TraceStageResult>>(
        TraceProgressNotifier.new);

class TraceProgressNotifier extends Notifier<Map<int, TraceStageResult>> {
  static const _key = 'trace_progress';

  @override
  Map<int, TraceStageResult> build() {
    final stored = LocalStore.box(LocalStore.profileBox).get(_key);
    if (stored == null) return {};
    final raw = stored['results'] as Map? ?? {};
    return {
      for (final e in raw.entries)
        int.parse(e.key.toString()): TraceStageResult.fromMap(e.value as Map)
    };
  }

  void completeStage(int idx, int stars) {
    final existing = state[idx];
    final best = existing == null ? stars : math.max(stars, existing.stars);
    state = Map.from(state)..[idx] = TraceStageResult(stars: best);
    _persist();
    final xp    = stars == 3 ? 10 : stars == 2 ? 6 : 3;
    final coins = stars == 3 ? 3  : stars == 2 ? 2 : 1;
    ref.read(profileProvider.notifier).addXpAndCoins(xp, coins);
  }

  int nextStageIndex() {
    for (int i = 0; i < kTraceStageCount; i++) {
      if (!state.containsKey(i)) return i;
    }
    return kTraceStageCount;
  }

  void _persist() {
    LocalStore.box(LocalStore.profileBox).put(_key, {
      'results': {for (final e in state.entries) '${e.key}': e.value.toMap()},
    });
  }
}
