import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';

// ── Digit dot waypoints (0–9) ─────────────────────────────────────────────────

const kDigitDots = <String, List<Offset>>{
  '0': [
    Offset(0.5, 0.1), Offset(0.82, 0.28), Offset(0.82, 0.72),
    Offset(0.5, 0.9), Offset(0.18, 0.72), Offset(0.18, 0.28),
  ],
  '1': [
    Offset(0.32, 0.22), Offset(0.52, 0.1), Offset(0.52, 0.9),
  ],
  '2': [
    Offset(0.18, 0.28), Offset(0.4, 0.1), Offset(0.68, 0.1),
    Offset(0.82, 0.3), Offset(0.45, 0.65), Offset(0.15, 0.88), Offset(0.82, 0.88),
  ],
  '3': [
    Offset(0.2, 0.2), Offset(0.5, 0.1), Offset(0.8, 0.25),
    Offset(0.48, 0.5), Offset(0.8, 0.75), Offset(0.5, 0.9), Offset(0.2, 0.78),
  ],
  '4': [
    Offset(0.7, 0.1), Offset(0.18, 0.62), Offset(0.82, 0.62), Offset(0.7, 0.9),
  ],
  '5': [
    Offset(0.8, 0.1), Offset(0.18, 0.1), Offset(0.18, 0.5),
    Offset(0.52, 0.44), Offset(0.8, 0.62), Offset(0.68, 0.88), Offset(0.32, 0.9),
  ],
  '6': [
    Offset(0.72, 0.16), Offset(0.42, 0.1), Offset(0.18, 0.32),
    Offset(0.15, 0.65), Offset(0.35, 0.88), Offset(0.65, 0.88),
    Offset(0.82, 0.7), Offset(0.78, 0.5), Offset(0.5, 0.38), Offset(0.2, 0.52),
  ],
  '7': [
    Offset(0.18, 0.1), Offset(0.82, 0.1), Offset(0.58, 0.5), Offset(0.38, 0.9),
  ],
  '8': [
    Offset(0.5, 0.5), Offset(0.22, 0.32), Offset(0.38, 0.1),
    Offset(0.62, 0.1), Offset(0.78, 0.32), Offset(0.55, 0.5),
    Offset(0.78, 0.68), Offset(0.62, 0.9), Offset(0.38, 0.9), Offset(0.22, 0.68),
  ],
  '9': [
    Offset(0.82, 0.35), Offset(0.65, 0.1), Offset(0.35, 0.1),
    Offset(0.18, 0.3), Offset(0.18, 0.55), Offset(0.35, 0.72),
    Offset(0.62, 0.72), Offset(0.82, 0.55), Offset(0.82, 0.9),
  ],
};

List<String> digitsOf(int n) => n.toString().split('');

int calcNumberTraceStars(int totalLifts) {
  if (totalLifts == 0) return 3;
  if (totalLifts <= 3) return 2;
  return 1;
}

// ── Stage result ──────────────────────────────────────────────────────────────

class NumberTracingResult {
  const NumberTracingResult({required this.stars});
  final int stars;
  Map<String, dynamic> toMap() => {'stars': stars};
  factory NumberTracingResult.fromMap(Map m) =>
      NumberTracingResult(stars: (m['stars'] as int?) ?? 1);
}

// ── Provider ──────────────────────────────────────────────────────────────────

final numberTracingProvider =
    NotifierProvider<NumberTracingNotifier, Map<int, NumberTracingResult>>(
        NumberTracingNotifier.new);

class NumberTracingNotifier extends Notifier<Map<int, NumberTracingResult>> {
  static const _key = 'number_tracing';

  @override
  Map<int, NumberTracingResult> build() {
    final stored = LocalStore.box(LocalStore.profileBox).get(_key);
    if (stored == null) return {};
    final raw = stored['results'] as Map? ?? {};
    return {
      for (final e in raw.entries)
        int.parse(e.key.toString()): NumberTracingResult.fromMap(e.value as Map)
    };
  }

  void completeNumber(int number, int stars) {
    final existing = state[number];
    final best = existing == null ? stars : math.max(stars, existing.stars);
    state = Map.from(state)..[number] = NumberTracingResult(stars: best);
    _persist();
    final xp    = stars == 3 ? 8 : stars == 2 ? 5 : 2;
    final coins = stars == 3 ? 2 : 1;
    ref.read(profileProvider.notifier).addXpAndCoins(xp, coins);
  }

  void _persist() {
    LocalStore.box(LocalStore.profileBox).put(_key, {
      'results': {for (final e in state.entries) '${e.key}': e.value.toMap()},
    });
  }
}
