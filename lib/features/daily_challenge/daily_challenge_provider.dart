import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../routes/app_router.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';

// ── Challenge definition ──────────────────────────────────────────────────────

class DailyChallengeDef {
  const DailyChallengeDef({
    required this.title,
    required this.emoji,
    required this.description,
    required this.route,
    required this.bonusXp,
    required this.bonusCoins,
  });

  final String title;
  final String emoji;
  final String description;
  final String route;
  final int bonusXp;
  final int bonusCoins;
}

const _kChallenges = <DailyChallengeDef>[
  DailyChallengeDef(
    title: 'Word Match',
    emoji: '🔍',
    description: 'Match 26 pictures to their words!',
    route: AppRoutes.wordMatch,
    bonusXp: 15,
    bonusCoins: 5,
  ),
  DailyChallengeDef(
    title: 'Missing Letter',
    emoji: '🔡',
    description: 'Find the hidden letter in each word!',
    route: AppRoutes.missingLetter,
    bonusXp: 15,
    bonusCoins: 5,
  ),
  DailyChallengeDef(
    title: 'ABC Adventure',
    emoji: '📖',
    description: 'Spell your way through the alphabet!',
    route: AppRoutes.abcMap,
    bonusXp: 20,
    bonusCoins: 6,
  ),
  DailyChallengeDef(
    title: 'Math Challenge',
    emoji: '🔢',
    description: 'Crush today\'s number puzzles!',
    route: AppRoutes.mathMap,
    bonusXp: 20,
    bonusCoins: 6,
  ),
  DailyChallengeDef(
    title: 'Space Explorer',
    emoji: '🚀',
    description: 'Discover a new planet today!',
    route: AppRoutes.spaceExplorer,
    bonusXp: 20,
    bonusCoins: 6,
  ),
  DailyChallengeDef(
    title: 'Animal Kingdom',
    emoji: '🦁',
    description: 'Meet amazing animals and learn facts!',
    route: AppRoutes.animalKingdom,
    bonusXp: 15,
    bonusCoins: 5,
  ),
  DailyChallengeDef(
    title: 'Jigsaw Puzzle',
    emoji: '🧩',
    description: 'Piece together today\'s puzzle!',
    route: AppRoutes.puzzleMap,
    bonusXp: 20,
    bonusCoins: 6,
  ),
  DailyChallengeDef(
    title: 'ABC Learn',
    emoji: '🔤',
    description: 'Tap through all 26 letters and words!',
    route: AppRoutes.abcLearn,
    bonusXp: 10,
    bonusCoins: 3,
  ),
  DailyChallengeDef(
    title: 'Counting Fun',
    emoji: '🐠',
    description: 'Count fish and earn stars!',
    route: AppRoutes.mathCount,
    bonusXp: 10,
    bonusCoins: 3,
  ),
];

// ── State ─────────────────────────────────────────────────────────────────────

class DailyChallengeState {
  const DailyChallengeState({
    required this.challenge,
    required this.completedToday,
    required this.dateKey,
  });

  final DailyChallengeDef challenge;
  final bool completedToday;
  final String dateKey;
}

// ── Notifier ──────────────────────────────────────────────────────────────────

final dailyChallengeProvider =
    NotifierProvider<DailyChallengeNotifier, DailyChallengeState>(
        DailyChallengeNotifier.new);

class DailyChallengeNotifier extends Notifier<DailyChallengeState> {
  static const _key = 'daily_challenge';

  @override
  DailyChallengeState build() {
    final today = _todayKey();
    final stored = LocalStore.box(LocalStore.profileBox).get(_key) as Map?;
    final completedDate = stored?['date'] as String? ?? '';
    final completedToday = completedDate == today;
    return DailyChallengeState(
      challenge: _challengeForDay(),
      completedToday: completedToday,
      dateKey: today,
    );
  }

  /// Call when the user taps the banner — awards bonus and marks done.
  void completeToday() {
    if (state.completedToday) return;
    ref.read(profileProvider.notifier).recordLesson(
          state.challenge.bonusXp,
          state.challenge.bonusCoins,
        );
    LocalStore.box(LocalStore.profileBox)
        .put(_key, {'date': state.dateKey} as Map<dynamic, dynamic>);
    state = DailyChallengeState(
      challenge: state.challenge,
      completedToday: true,
      dateKey: state.dateKey,
    );
  }

  static DailyChallengeDef _challengeForDay() {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year)).inDays;
    return _kChallenges[dayOfYear % _kChallenges.length];
  }

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
}
