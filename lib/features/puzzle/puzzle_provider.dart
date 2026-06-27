import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';

// ── Stage definition ──────────────────────────────────────────────────────────

class PuzzleStageDef {
  const PuzzleStageDef({
    required this.imagePath,
    required this.label,
    required this.gridSize,
  });
  final String imagePath;
  final String label;
  final int gridSize; // 3 or 4
}

// ── Stage result ──────────────────────────────────────────────────────────────

class PuzzleStageResult {
  const PuzzleStageResult({required this.stars});
  final int stars;
  Map<String, dynamic> toMap() => {'stars': stars};
  factory PuzzleStageResult.fromMap(Map m) =>
      PuzzleStageResult(stars: (m['stars'] as int?) ?? 1);
}

// ── Stage definitions (24 stages using existing ABC images) ───────────────────

const _kDefs = <PuzzleStageDef>[
  // ─ Chapter 1: Animals (0–5) — 3×3 ──────────────────────────────────────────
  PuzzleStageDef(imagePath: 'assets/images/puzzle/1.png',  label: 'Puzzle 1',  gridSize: 3),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/2.png',  label: 'Puzzle 2',  gridSize: 3),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/3.jpg',  label: 'Puzzle 3',  gridSize: 3),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/4.jpg',  label: 'Puzzle 4',  gridSize: 3),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/5.jpg',  label: 'Puzzle 5',  gridSize: 3),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/6.jpg',  label: 'Puzzle 6',  gridSize: 3),
  // ─ Chapter 2: Nature (6–11) — 3×3 ──────────────────────────────────────────
  PuzzleStageDef(imagePath: 'assets/images/puzzle/7.jpg',  label: 'Puzzle 7',  gridSize: 3),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/8.jpg',  label: 'Puzzle 8',  gridSize: 3),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/9.jpg',  label: 'Puzzle 9',  gridSize: 3),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/10.jpg', label: 'Puzzle 10', gridSize: 3),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/11.jpg', label: 'Puzzle 11', gridSize: 3),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/12.jpg', label: 'Puzzle 12', gridSize: 3),
  // ─ Chapter 3: Things (12–17) — 4×4 ─────────────────────────────────────────
  PuzzleStageDef(imagePath: 'assets/images/puzzle/13.jpg', label: 'Puzzle 13', gridSize: 4),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/14.jpg', label: 'Puzzle 14', gridSize: 4),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/15.jpg', label: 'Puzzle 15', gridSize: 4),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/16.jpg', label: 'Puzzle 16', gridSize: 4),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/17.jpg', label: 'Puzzle 17', gridSize: 4),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/18.jpg', label: 'Puzzle 18', gridSize: 4),
  // ─ Chapter 4: Challenge (18–23) — 4×4 ──────────────────────────────────────
  PuzzleStageDef(imagePath: 'assets/images/puzzle/19.jpg', label: 'Puzzle 19', gridSize: 4),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/20.jpg', label: 'Puzzle 20', gridSize: 4),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/21.jpg', label: 'Puzzle 21', gridSize: 4),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/22.jpg', label: 'Puzzle 22', gridSize: 4),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/23.jpg', label: 'Puzzle 23', gridSize: 4),
  PuzzleStageDef(imagePath: 'assets/images/puzzle/24.jpg', label: 'Puzzle 24', gridSize: 4),
];

const kPuzzleStageCount = 24;

PuzzleStageDef puzzleStageDef(int idx) => _kDefs[idx];

// ── Chapter metadata ──────────────────────────────────────────────────────────

class PuzzleChapterDef {
  const PuzzleChapterDef({
    required this.name,
    required this.emoji,
    required this.color,
    required this.startIdx,
    required this.endIdx,
  });
  final String name;
  final String emoji;
  final Color color;
  final int startIdx;
  final int endIdx;
}

const kPuzzleChapters = <PuzzleChapterDef>[
  PuzzleChapterDef(name: 'Animals',   emoji: '🐾', color: Color(0xFFF97316), startIdx: 0,  endIdx: 5),
  PuzzleChapterDef(name: 'Nature',    emoji: '🌿', color: Color(0xFF10B981), startIdx: 6,  endIdx: 11),
  PuzzleChapterDef(name: 'Things',    emoji: '🔧', color: Color(0xFF3B82F6), startIdx: 12, endIdx: 17),
  PuzzleChapterDef(name: 'Challenge', emoji: '⚡', color: Color(0xFF8B5CF6), startIdx: 18, endIdx: 23),
];

PuzzleChapterDef puzzleChapterFor(int idx) => kPuzzleChapters.firstWhere(
    (c) => idx >= c.startIdx && idx <= c.endIdx);

/// 3★ = no mistakes · 2★ = 1–2 mistakes · 1★ = 3+ mistakes
int calcPuzzleStars(int mistakes) {
  if (mistakes == 0) return 3;
  if (mistakes <= 2) return 2;
  return 1;
}

// ── Provider ──────────────────────────────────────────────────────────────────

final puzzleChallengeProvider =
    NotifierProvider<PuzzleChallengeNotifier, Map<int, PuzzleStageResult>>(
        PuzzleChallengeNotifier.new);

class PuzzleChallengeNotifier extends Notifier<Map<int, PuzzleStageResult>> {
  static const _key = 'puzzle_challenge';

  @override
  Map<int, PuzzleStageResult> build() {
    final stored = LocalStore.box(LocalStore.profileBox).get(_key);
    if (stored == null) return {};
    final raw = stored['results'] as Map? ?? {};
    return {
      for (final e in raw.entries)
        int.parse(e.key.toString()): PuzzleStageResult.fromMap(e.value as Map)
    };
  }

  void completeStage(int stageIdx, int stars) {
    final existing = state[stageIdx];
    final best = existing == null ? stars : math.max(stars, existing.stars);
    state = Map.from(state)..[stageIdx] = PuzzleStageResult(stars: best);
    _persist();
    final xp = stars == 3 ? 15 : stars == 2 ? 10 : 5;
    final coins = stars == 3 ? 5 : stars == 2 ? 3 : 1;
    ref.read(profileProvider.notifier).recordLesson(xp, coins);
  }

  int nextStageIndex() {
    for (int i = 0; i < kPuzzleStageCount; i++) {
      if (!state.containsKey(i)) return i;
    }
    return kPuzzleStageCount;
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
