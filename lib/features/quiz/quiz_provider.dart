import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';
import 'quiz_questions.dart';

// ── State models ──────────────────────────────────────────────────────────────

class DailyQuizState {
  const DailyQuizState({
    this.completedDateKey = '',
    this.streak = 0,
    this.lastScore = 0,
  });

  final String completedDateKey; // 'yyyy-MM-dd' of last completion
  final int streak;
  final int lastScore;           // correct answers out of 5

  bool get isDoneToday => completedDateKey == _todayKey();

  static String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toMap() => {
        'date': completedDateKey,
        'streak': streak,
        'last_score': lastScore,
      };

  factory DailyQuizState.fromMap(Map m) => DailyQuizState(
        completedDateKey: (m['date'] as String?) ?? '',
        streak: (m['streak'] as num?)?.toInt() ?? 0,
        lastScore: (m['last_score'] as num?)?.toInt() ?? 0,
      );
}

class WeeklyQuizState {
  const WeeklyQuizState({
    this.completedWeekKey = '',
    this.lastScore = 0,
    this.bestScore = 0,
  });

  final String completedWeekKey; // 'yyyy-wNN'
  final int lastScore;           // correct answers out of 12
  final int bestScore;

  bool get isDoneThisWeek => completedWeekKey == _thisWeekKey();

  static String _thisWeekKey() {
    final n = DateTime.now();
    final week = n.difference(DateTime(n.year)).inDays ~/ 7;
    return '${n.year}-w${week.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toMap() => {
        'week': completedWeekKey,
        'last_score': lastScore,
        'best_score': bestScore,
      };

  factory WeeklyQuizState.fromMap(Map m) => WeeklyQuizState(
        completedWeekKey: (m['week'] as String?) ?? '',
        lastScore: (m['last_score'] as num?)?.toInt() ?? 0,
        bestScore: (m['best_score'] as num?)?.toInt() ?? 0,
      );
}

// ── Daily Quiz Provider ───────────────────────────────────────────────────────

final dailyQuizProvider =
    NotifierProvider<DailyQuizNotifier, DailyQuizState>(DailyQuizNotifier.new);

class DailyQuizNotifier extends Notifier<DailyQuizState> {
  static const _key = 'daily_quiz_v2';

  @override
  DailyQuizState build() {
    final stored = LocalStore.box(LocalStore.profileBox).get(_key);
    if (stored == null) return const DailyQuizState();
    return DailyQuizState.fromMap(stored);
  }

  void completeDaily(int correctAnswers) {
    final today = DailyQuizState._todayKey();
    final yesterday = _yesterdayKey();

    // Streak: +1 if yesterday was completed, reset to 1 otherwise
    final newStreak = state.completedDateKey == yesterday
        ? state.streak + 1
        : 1;

    state = DailyQuizState(
      completedDateKey: today,
      streak: newStreak,
      lastScore: correctAnswers,
    );
    _persist();

    // XP + coins: base + streak bonus
    final xp = 25 + (newStreak >= 7 ? 10 : newStreak >= 3 ? 5 : 0);
    final coins = 10 + (newStreak >= 7 ? 5 : newStreak >= 3 ? 2 : 0);
    ref.read(profileProvider.notifier).recordLesson(xp, coins, route: 'Daily Quiz');
  }

  static String _yesterdayKey() {
    final y = DateTime.now().subtract(const Duration(days: 1));
    return '${y.year}-${y.month.toString().padLeft(2, '0')}-${y.day.toString().padLeft(2, '0')}';
  }

  void _persist() {
    LocalStore.box(LocalStore.profileBox)
        .put(_key, state.toMap() as Map<dynamic, dynamic>);
  }
}

// ── Weekly Quiz Provider ──────────────────────────────────────────────────────

final weeklyQuizProvider =
    NotifierProvider<WeeklyQuizNotifier, WeeklyQuizState>(WeeklyQuizNotifier.new);

class WeeklyQuizNotifier extends Notifier<WeeklyQuizState> {
  static const _key = 'weekly_quiz_v2';

  @override
  WeeklyQuizState build() {
    final stored = LocalStore.box(LocalStore.profileBox).get(_key);
    if (stored == null) return const WeeklyQuizState();
    return WeeklyQuizState.fromMap(stored);
  }

  void completeWeekly(int correctAnswers) {
    final thisWeek = WeeklyQuizState._thisWeekKey();
    final newBest = correctAnswers > state.bestScore
        ? correctAnswers
        : state.bestScore;

    state = WeeklyQuizState(
      completedWeekKey: thisWeek,
      lastScore: correctAnswers,
      bestScore: newBest,
    );
    _persist();

    final isPerfect = correctAnswers == 12;
    final xp = isPerfect ? 100 : 50;
    final coins = isPerfect ? 40 : 20;
    ref.read(profileProvider.notifier).recordLesson(xp, coins, route: 'Weekly Quiz');
  }

  void _persist() {
    LocalStore.box(LocalStore.profileBox)
        .put(_key, state.toMap() as Map<dynamic, dynamic>);
  }
}

// ── Convenience getters ───────────────────────────────────────────────────────

/// Today's 5 quiz questions (deterministic by date).
final dailyQuestionsProvider = Provider<List<QuizQuestion>>(
  (_) => getDailyQuestions(),
);

/// This week's 12 quiz questions (deterministic by week).
final weeklyQuestionsProvider = Provider<List<QuizQuestion>>(
  (_) => getWeeklyQuestions(),
);
