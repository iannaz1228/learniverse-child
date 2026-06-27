import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';

// ── Letter definition ─────────────────────────────────────────────────────────
//
// Each letter is a list of Offset waypoints (normalized 0–1 within a square
// canvas) that form the letter outline when connected in order.  Kids tap the
// numbered dots in sequence; a ghost letter is rendered in the background.

class LetterTracingDef {
  const LetterTracingDef({
    required this.letter,
    required this.word,
    required this.wordEmoji,
    required this.waypoints,
    this.closeShape = false,
  });
  final String letter;
  final String word;
  final String wordEmoji;
  final List<Offset> waypoints;
  final bool closeShape;
}

// ── 26 letter waypoints ───────────────────────────────────────────────────────
// Coordinate system: (0,0) top-left, (1,1) bottom-right of the canvas.
// Letters are designed to span roughly x:[0.12,0.88], y:[0.08,0.92].

const kLetterDefs = <LetterTracingDef>[
  LetterTracingDef(
    letter: 'A', word: 'Apple', wordEmoji: '🍎',
    waypoints: [
      Offset(0.15,0.90), Offset(0.28,0.60), Offset(0.38,0.32),
      Offset(0.50,0.08), Offset(0.62,0.32), Offset(0.72,0.60),
      Offset(0.85,0.90), Offset(0.68,0.55), Offset(0.32,0.55),
    ],
  ),
  LetterTracingDef(
    letter: 'B', word: 'Ball', wordEmoji: '⚽',
    waypoints: [
      Offset(0.22,0.10), Offset(0.22,0.90), Offset(0.55,0.90),
      Offset(0.68,0.78), Offset(0.68,0.62), Offset(0.55,0.50),
      Offset(0.22,0.50), Offset(0.55,0.50), Offset(0.70,0.36),
      Offset(0.70,0.22), Offset(0.55,0.10), Offset(0.22,0.10),
    ],
  ),
  LetterTracingDef(
    letter: 'C', word: 'Cat', wordEmoji: '🐱',
    waypoints: [
      Offset(0.80,0.22), Offset(0.60,0.08), Offset(0.35,0.12),
      Offset(0.18,0.28), Offset(0.10,0.50), Offset(0.18,0.72),
      Offset(0.35,0.88), Offset(0.60,0.92), Offset(0.80,0.78),
    ],
  ),
  LetterTracingDef(
    letter: 'D', word: 'Dog', wordEmoji: '🐶',
    waypoints: [
      Offset(0.22,0.10), Offset(0.22,0.90), Offset(0.55,0.90),
      Offset(0.75,0.72), Offset(0.82,0.50), Offset(0.75,0.28),
      Offset(0.55,0.10), Offset(0.22,0.10),
    ],
    closeShape: false,
  ),
  LetterTracingDef(
    letter: 'E', word: 'Elephant', wordEmoji: '🐘',
    waypoints: [
      Offset(0.78,0.10), Offset(0.22,0.10), Offset(0.22,0.90),
      Offset(0.78,0.90), Offset(0.22,0.90), Offset(0.22,0.50),
      Offset(0.68,0.50),
    ],
  ),
  LetterTracingDef(
    letter: 'F', word: 'Fish', wordEmoji: '🐟',
    waypoints: [
      Offset(0.22,0.90), Offset(0.22,0.10), Offset(0.78,0.10),
      Offset(0.22,0.10), Offset(0.22,0.50), Offset(0.68,0.50),
    ],
  ),
  LetterTracingDef(
    letter: 'G', word: 'Grapes', wordEmoji: '🍇',
    waypoints: [
      Offset(0.80,0.22), Offset(0.60,0.08), Offset(0.35,0.12),
      Offset(0.18,0.28), Offset(0.10,0.50), Offset(0.18,0.72),
      Offset(0.35,0.88), Offset(0.60,0.92), Offset(0.82,0.78),
      Offset(0.82,0.50), Offset(0.55,0.50),
    ],
  ),
  LetterTracingDef(
    letter: 'H', word: 'Hat', wordEmoji: '🎩',
    waypoints: [
      Offset(0.20,0.10), Offset(0.20,0.90), Offset(0.20,0.50),
      Offset(0.80,0.50), Offset(0.80,0.10), Offset(0.80,0.90),
    ],
  ),
  LetterTracingDef(
    letter: 'I', word: 'Igloo', wordEmoji: '🧊',
    waypoints: [
      Offset(0.30,0.10), Offset(0.70,0.10), Offset(0.50,0.10),
      Offset(0.50,0.90), Offset(0.30,0.90), Offset(0.70,0.90),
    ],
  ),
  LetterTracingDef(
    letter: 'J', word: 'Juice', wordEmoji: '🧃',
    waypoints: [
      Offset(0.30,0.10), Offset(0.70,0.10), Offset(0.65,0.10),
      Offset(0.65,0.72), Offset(0.55,0.88), Offset(0.35,0.90),
      Offset(0.22,0.75),
    ],
  ),
  LetterTracingDef(
    letter: 'K', word: 'Kite', wordEmoji: '🪁',
    waypoints: [
      Offset(0.22,0.10), Offset(0.22,0.90), Offset(0.22,0.50),
      Offset(0.75,0.10), Offset(0.22,0.50), Offset(0.75,0.90),
    ],
  ),
  LetterTracingDef(
    letter: 'L', word: 'Lion', wordEmoji: '🦁',
    waypoints: [
      Offset(0.25,0.10), Offset(0.25,0.90), Offset(0.78,0.90),
    ],
  ),
  LetterTracingDef(
    letter: 'M', word: 'Monkey', wordEmoji: '🐵',
    waypoints: [
      Offset(0.10,0.90), Offset(0.10,0.10), Offset(0.50,0.62),
      Offset(0.90,0.10), Offset(0.90,0.90),
    ],
  ),
  LetterTracingDef(
    letter: 'N', word: 'Notebook', wordEmoji: '📓',
    waypoints: [
      Offset(0.15,0.90), Offset(0.15,0.10), Offset(0.85,0.90),
      Offset(0.85,0.10),
    ],
  ),
  LetterTracingDef(
    letter: 'O', word: 'Octopus', wordEmoji: '🐙',
    waypoints: [
      Offset(0.50,0.08), Offset(0.78,0.18), Offset(0.92,0.42),
      Offset(0.92,0.62), Offset(0.78,0.82), Offset(0.50,0.92),
      Offset(0.22,0.82), Offset(0.08,0.62), Offset(0.08,0.42),
      Offset(0.22,0.18), Offset(0.50,0.08),
    ],
    closeShape: false,
  ),
  LetterTracingDef(
    letter: 'P', word: 'Pizza', wordEmoji: '🍕',
    waypoints: [
      Offset(0.22,0.90), Offset(0.22,0.10), Offset(0.58,0.10),
      Offset(0.72,0.22), Offset(0.72,0.42), Offset(0.58,0.52),
      Offset(0.22,0.52),
    ],
  ),
  LetterTracingDef(
    letter: 'Q', word: 'Queen', wordEmoji: '👑',
    waypoints: [
      Offset(0.50,0.08), Offset(0.78,0.18), Offset(0.92,0.42),
      Offset(0.92,0.62), Offset(0.78,0.82), Offset(0.50,0.92),
      Offset(0.22,0.82), Offset(0.08,0.62), Offset(0.08,0.42),
      Offset(0.22,0.18), Offset(0.50,0.08), Offset(0.60,0.68),
      Offset(0.82,0.92),
    ],
    closeShape: false,
  ),
  LetterTracingDef(
    letter: 'R', word: 'Rooster', wordEmoji: '🐓',
    waypoints: [
      Offset(0.22,0.90), Offset(0.22,0.10), Offset(0.58,0.10),
      Offset(0.72,0.22), Offset(0.72,0.42), Offset(0.58,0.52),
      Offset(0.22,0.52), Offset(0.55,0.52), Offset(0.80,0.90),
    ],
  ),
  LetterTracingDef(
    letter: 'S', word: 'Snake', wordEmoji: '🐍',
    waypoints: [
      Offset(0.78,0.18), Offset(0.58,0.08), Offset(0.28,0.12),
      Offset(0.18,0.28), Offset(0.22,0.45), Offset(0.50,0.50),
      Offset(0.78,0.58), Offset(0.82,0.72), Offset(0.72,0.88),
      Offset(0.45,0.92), Offset(0.25,0.82),
    ],
  ),
  LetterTracingDef(
    letter: 'T', word: 'Tree', wordEmoji: '🌲',
    waypoints: [
      Offset(0.15,0.10), Offset(0.85,0.10), Offset(0.50,0.10),
      Offset(0.50,0.90),
    ],
  ),
  LetterTracingDef(
    letter: 'U', word: 'Umbrella', wordEmoji: '☂️',
    waypoints: [
      Offset(0.15,0.10), Offset(0.15,0.72), Offset(0.22,0.88),
      Offset(0.50,0.92), Offset(0.78,0.88), Offset(0.85,0.72),
      Offset(0.85,0.10),
    ],
  ),
  LetterTracingDef(
    letter: 'V', word: 'Vase', wordEmoji: '🏺',
    waypoints: [
      Offset(0.12,0.10), Offset(0.50,0.90), Offset(0.88,0.10),
    ],
  ),
  LetterTracingDef(
    letter: 'W', word: 'Water', wordEmoji: '💧',
    waypoints: [
      Offset(0.08,0.10), Offset(0.22,0.90), Offset(0.50,0.48),
      Offset(0.78,0.90), Offset(0.92,0.10),
    ],
  ),
  LetterTracingDef(
    letter: 'X', word: 'Xray', wordEmoji: '🩻',
    waypoints: [
      Offset(0.15,0.10), Offset(0.85,0.90), Offset(0.50,0.50),
      Offset(0.85,0.10), Offset(0.15,0.90),
    ],
  ),
  LetterTracingDef(
    letter: 'Y', word: 'Yak', wordEmoji: '🐃',
    waypoints: [
      Offset(0.15,0.10), Offset(0.50,0.52), Offset(0.85,0.10),
      Offset(0.50,0.52), Offset(0.50,0.90),
    ],
  ),
  LetterTracingDef(
    letter: 'Z', word: 'Zebra', wordEmoji: '🦓',
    waypoints: [
      Offset(0.15,0.10), Offset(0.85,0.10), Offset(0.15,0.90),
      Offset(0.85,0.90),
    ],
  ),
];

LetterTracingDef letterDef(String letter) =>
    kLetterDefs.firstWhere((d) => d.letter == letter);

int calcTracingStars(int mistakes) {
  if (mistakes == 0) return 3;
  if (mistakes <= 3) return 2;
  return 1;
}

// ── Stage result ──────────────────────────────────────────────────────────────

class LetterTracingResult {
  const LetterTracingResult({required this.stars});
  final int stars;
  Map<String, dynamic> toMap() => {'stars': stars};
  factory LetterTracingResult.fromMap(Map m) =>
      LetterTracingResult(stars: (m['stars'] as int?) ?? 1);
}

// ── Provider ──────────────────────────────────────────────────────────────────

final letterTracingProvider =
    NotifierProvider<LetterTracingNotifier, Map<String, LetterTracingResult>>(
        LetterTracingNotifier.new);

class LetterTracingNotifier
    extends Notifier<Map<String, LetterTracingResult>> {
  static const _key = 'letter_tracing';

  @override
  Map<String, LetterTracingResult> build() {
    final stored = LocalStore.box(LocalStore.profileBox).get(_key);
    if (stored == null) return {};
    final raw = stored['results'] as Map? ?? {};
    return {
      for (final e in raw.entries)
        e.key.toString(): LetterTracingResult.fromMap(e.value as Map)
    };
  }

  void completeLetter(String letter, int stars) {
    final existing = state[letter];
    final best = existing == null ? stars : math.max(stars, existing.stars);
    state = Map.from(state)..[letter] = LetterTracingResult(stars: best);
    _persist();
    final xp    = stars == 3 ? 10 : stars == 2 ? 6 : 3;
    final coins = stars == 3 ? 3  : stars == 2 ? 2 : 1;
    ref.read(profileProvider.notifier).addXpAndCoins(xp, coins);
  }

  void _persist() {
    LocalStore.box(LocalStore.profileBox).put(_key, {
      'results': {for (final e in state.entries) e.key: e.value.toMap()},
    });
  }
}
