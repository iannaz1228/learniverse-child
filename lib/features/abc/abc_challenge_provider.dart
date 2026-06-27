import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';
import 'abc_provider.dart';

// ── Stage result ─────────────────────────────────────────────────────────────

class StageResult {
  const StageResult({required this.stars, required this.timeSeconds});
  final int stars;       // 1–3
  final int timeSeconds; // how fast they completed it

  Map<String, dynamic> toMap() => {'stars': stars, 'time': timeSeconds};

  factory StageResult.fromMap(Map map) => StageResult(
        stars: (map['stars'] as int?) ?? 1,
        timeSeconds: (map['time'] as int?) ?? 0,
      );
}

// ── Provider ─────────────────────────────────────────────────────────────────

final abcChallengeProvider =
    NotifierProvider<AbcChallengeNotifier, Map<String, StageResult>>(
        AbcChallengeNotifier.new);

class AbcChallengeNotifier extends Notifier<Map<String, StageResult>> {
  static const _key = 'abc_challenge';

  @override
  Map<String, StageResult> build() {
    final stored = LocalStore.box(LocalStore.profileBox).get(_key);
    if (stored == null) return {};
    final raw = stored['results'] as Map? ?? {};
    return {
      for (final e in raw.entries)
        e.key as String: StageResult.fromMap(e.value as Map)
    };
  }

  void completeStage(String letter, int stars, int timeSeconds) {
    final existing = state[letter];
    // Keep the best star rating
    final best = existing == null
        ? stars
        : (stars > existing.stars ? stars : existing.stars);
    final next = Map<String, StageResult>.from(state)
      ..[letter] = StageResult(stars: best, timeSeconds: timeSeconds);
    state = next;
    _persist();

    // XP / coins scale with stars
    final xp = stars == 3 ? 15 : stars == 2 ? 10 : 5;
    final coins = stars == 3 ? 5 : stars == 2 ? 3 : 1;
    ref.read(profileProvider.notifier).recordLesson(xp, coins);
  }

  /// Index of the first stage that hasn't been completed yet.
  int nextStageIndex() {
    for (int i = 0; i < kAlphabet.length; i++) {
      if (!state.containsKey(kAlphabet[i].letter)) return i;
    }
    return kAlphabet.length; // all done
  }

  void reset() {
    state = {};
    LocalStore.box(LocalStore.profileBox).delete(_key);
  }

  void _persist() {
    LocalStore.box(LocalStore.profileBox).put(_key, {
      'results': {for (final e in state.entries) e.key: e.value.toMap()},
    });
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

/// Seconds the child has to spell the word.
/// Scales with word length: 5s per letter, min 20s.
int timeLimitFor(String word) {
  final letters = word.replaceAll(RegExp(r'[^A-Za-z]'), '');
  return (letters.length * 5).clamp(20, 60);
}

/// Stars earned based on how quickly + accurately the word was spelled.
/// [timeLimit] total seconds allowed; [timeLeft] remaining when finished;
/// [mistakes] number of wrong placements.
int calcStars(int timeLimit, int timeLeft, int mistakes) {
  if (mistakes == 0 && timeLeft > timeLimit * 0.6) return 3;
  if (mistakes <= 1 && timeLeft > timeLimit * 0.25) return 2;
  return 1;
}
