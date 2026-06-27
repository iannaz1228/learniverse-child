import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';

// ── Math operation & question ─────────────────────────────────────────────────

enum MathOp { add, subtract, multiply, divide }

class MathQuestion {
  const MathQuestion(this.a, this.b, this.op);
  final int a, b;
  final MathOp op;

  int get answer {
    switch (op) {
      case MathOp.add:      return a + b;
      case MathOp.subtract: return a - b;
      case MathOp.multiply: return a * b;
      case MathOp.divide:   return a ~/ b;
    }
  }

  String get symbol {
    switch (op) {
      case MathOp.add:      return '+';
      case MathOp.subtract: return '−';
      case MathOp.multiply: return '×';
      case MathOp.divide:   return '÷';
    }
  }
}

// ── Stage result ──────────────────────────────────────────────────────────────

class MathStageResult {
  const MathStageResult({required this.stars});
  final int stars;
  Map<String, dynamic> toMap() => {'stars': stars};
  factory MathStageResult.fromMap(Map m) =>
      MathStageResult(stars: (m['stars'] as int?) ?? 1);
}

// ── Stage definitions ─────────────────────────────────────────────────────────

class _Def {
  const _Def(this.title, this.op, this.minA, this.maxA, this.minB, this.maxB);
  final String title;
  final MathOp op;
  final int minA, maxA, minB, maxB;
}

const _defs = <_Def>[
  // ─ Chapter 1: Addition (0–7) ─────────────────────────────────────────────
  _Def('Adding to 4',     MathOp.add,      1, 2,  1, 2),
  _Def('Adding to 6',     MathOp.add,      1, 3,  1, 3),
  _Def('Adding to 8',     MathOp.add,      2, 4,  1, 4),
  _Def('Adding to 10',    MathOp.add,      1, 5,  1, 5),
  _Def('Bigger Sums',     MathOp.add,      3, 6,  3, 6),
  _Def('Growing Up',      MathOp.add,      4, 7,  3, 7),
  _Def('Teen Numbers',    MathOp.add,      5, 8,  5, 8),
  _Def('Big Sums!',       MathOp.add,      7, 9,  7, 9),
  // ─ Chapter 2: Subtraction (8–15) ─────────────────────────────────────────
  _Def('Take Away 1',     MathOp.subtract, 3, 5,  1, 2),
  _Def('Take Away 2',     MathOp.subtract, 4, 7,  1, 3),
  _Def('Minus Magic',     MathOp.subtract, 5, 8,  2, 4),
  _Def('Count Back',      MathOp.subtract, 6, 10, 3, 5),
  _Def('Going Down',      MathOp.subtract, 8, 12, 3, 6),
  _Def('Bigger Gaps',     MathOp.subtract, 10, 14, 4, 7),
  _Def('Teen Minus',      MathOp.subtract, 12, 16, 5, 8),
  _Def('Super Subtract',  MathOp.subtract, 14, 18, 6, 9),
  // ─ Chapter 3: Multiplication (16–21) ──────────────────────────────────────
  _Def('×2 Table',        MathOp.multiply, 2, 2,  1, 4),
  _Def('×2 Higher',       MathOp.multiply, 2, 2,  5, 9),
  _Def('×5 Table',        MathOp.multiply, 5, 5,  1, 4),
  _Def('×5 Higher',       MathOp.multiply, 5, 5,  5, 9),
  _Def('×3 and ×4',       MathOp.multiply, 3, 4,  1, 4),
  _Def('Mixed Tables',    MathOp.multiply, 3, 5,  3, 6),
  // ─ Chapter 4: Division (22–27) ────────────────────────────────────────────
  _Def('Share by 2',      MathOp.divide,   2, 10,  2, 2),
  _Def('Share by 5',      MathOp.divide,   5, 25,  5, 5),
  _Def('Share by 3',      MathOp.divide,   3, 15,  3, 3),
  _Def('Share by 4',      MathOp.divide,   4, 20,  4, 4),
  _Def('Mixed Sharing',   MathOp.divide,   2, 16,  2, 4),
  _Def('Big Sharing',     MathOp.divide,   6, 30,  3, 5),
];

const kMathStageCount = 28;

// ── Chapter metadata (for map UI) ─────────────────────────────────────────────

class MathChapterDef {
  const MathChapterDef({
    required this.name,
    required this.emoji,
    required this.startIdx,
    required this.endIdx,
  });
  final String name;
  final String emoji;
  final int startIdx;
  final int endIdx;
}

const kMathChapters = <MathChapterDef>[
  MathChapterDef(name: 'Addition',       emoji: '➕', startIdx: 0,  endIdx: 7),
  MathChapterDef(name: 'Subtraction',    emoji: '➖', startIdx: 8,  endIdx: 15),
  MathChapterDef(name: 'Multiplication', emoji: '✖️', startIdx: 16, endIdx: 21),
  MathChapterDef(name: 'Division',       emoji: '➗', startIdx: 22, endIdx: 27),
];

String stageTitle(int idx) => _defs[idx].title;
MathOp stageOp(int idx) => _defs[idx].op;

// ── Deterministic question generation ────────────────────────────────────────
// Same seed → same 5 questions every time for a given stage.

List<MathQuestion> questionsForStage(int stageIdx) {
  final rng = math.Random(stageIdx * 31 + 17);
  final def = _defs[stageIdx];
  final questions = <MathQuestion>[];
  final seen = <String>{};

  var attempts = 0;
  while (questions.length < 5 && attempts < 200) {
    attempts++;
    late MathQuestion q;

    if (def.op == MathOp.divide) {
      final b = def.minB + rng.nextInt(def.maxB - def.minB + 1);
      final maxMult = def.maxA ~/ b;
      final minMult = (def.minA / b).ceil();
      if (maxMult < minMult) continue;
      final mult = minMult + rng.nextInt(maxMult - minMult + 1);
      q = MathQuestion(b * mult, b, def.op);
    } else if (def.op == MathOp.subtract) {
      final a = def.minA + rng.nextInt(def.maxA - def.minA + 1);
      final maxB = math.min(def.maxB, a - 1);
      if (maxB < def.minB) continue;
      final b = def.minB + rng.nextInt(maxB - def.minB + 1);
      q = MathQuestion(a, b, def.op);
    } else {
      final a = def.minA + rng.nextInt(def.maxA - def.minA + 1);
      final b = def.minB + rng.nextInt(def.maxB - def.minB + 1);
      q = MathQuestion(a, b, def.op);
    }

    final key = '${q.a}${q.symbol}${q.b}';
    if (!seen.contains(key)) {
      seen.add(key);
      questions.add(q);
    }
  }
  return questions;
}

/// Four answer choices — correct + 3 plausible distractors.
List<int> buildChoices(int correct, math.Random rng) {
  final set = <int>{correct};
  final deltas = [1, 2, 3, 4, 5, 6, 7, 8];
  deltas.shuffle(rng);
  for (final d in deltas) {
    if (set.length >= 4) break;
    final lo = correct - d;
    final hi = correct + d;
    if (lo >= 0 && !set.contains(lo)) set.add(lo);
    if (set.length < 4 && !set.contains(hi)) set.add(hi);
  }
  while (set.length < 4) set.add(correct + set.length + 10);
  return set.take(4).toList()..shuffle(rng);
}

/// Stars: 3★ = perfect · 2★ = 1 mistake · 1★ = 2+ mistakes
int calcMathStars(int mistakes) {
  if (mistakes == 0) return 3;
  if (mistakes == 1) return 2;
  return 1;
}

// ── Provider ──────────────────────────────────────────────────────────────────

final mathChallengeProvider =
    NotifierProvider<MathChallengeNotifier, Map<int, MathStageResult>>(
        MathChallengeNotifier.new);

class MathChallengeNotifier extends Notifier<Map<int, MathStageResult>> {
  static const _key = 'math_challenge';

  @override
  Map<int, MathStageResult> build() {
    final stored = LocalStore.box(LocalStore.profileBox).get(_key);
    if (stored == null) return {};
    final raw = stored['results'] as Map? ?? {};
    return {
      for (final e in raw.entries)
        int.parse(e.key.toString()): MathStageResult.fromMap(e.value as Map)
    };
  }

  void completeStage(int stageIdx, int stars) {
    final existing = state[stageIdx];
    final best = existing == null ? stars : math.max(stars, existing.stars);
    state = Map.from(state)..[stageIdx] = MathStageResult(stars: best);
    _persist();
    final xp = stars == 3 ? 15 : stars == 2 ? 10 : 5;
    final coins = stars == 3 ? 5 : stars == 2 ? 3 : 1;
    ref.read(profileProvider.notifier).recordLesson(xp, coins);
  }

  int nextStageIndex() {
    for (int i = 0; i < kMathStageCount; i++) {
      if (!state.containsKey(i)) return i;
    }
    return kMathStageCount;
  }

  void reset() {
    state = {};
    LocalStore.box(LocalStore.profileBox).delete(_key);
  }

  void _persist() {
    LocalStore.box(LocalStore.profileBox).put(_key, {
      'results': {
        for (final e in state.entries) '${e.key}': e.value.toMap()
      },
    });
  }
}
