import 'dart:math' as math;
import '../../core/constants/app_constants.dart';

const Object _profileSentinel = Object();

class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.nickname,
    required this.age,
    required this.avatarId,
    this.avatarUrl,
    required this.xp,
    required this.coins,
    required this.badges,
    required this.streakCurrent,
    required this.streakLongest,
    required this.lastActiveDate,
    required this.dailyLimitMin,
    required this.lessonsCompleted,
    this.birthday = '',
    this.ownedBorderIds = const [],
    this.equippedBorderId = '',
  });

  final String id;
  final String nickname;
  final int age;
  final String avatarId;
  final String? avatarUrl;
  final int xp;
  final int coins;
  final List<String> badges;
  final int streakCurrent;
  final int streakLongest;
  final String lastActiveDate; // yyyy-MM-dd
  final int dailyLimitMin;
  final int lessonsCompleted;
  /// Child's birthday in 'MM-dd' format (e.g. '06-14'). Empty = not set.
  final String birthday;
  /// Border IDs the child has unlocked (coin or IAP purchases).
  final List<String> ownedBorderIds;
  /// Currently equipped border ID, or empty string for none.
  final String equippedBorderId;

  bool get isBirthdayToday {
    if (birthday.isEmpty) return false;
    final now = DateTime.now();
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    return birthday == '$mm-$dd';
  }

  int get level => levelForXp(xp);
  int get xpIntoLevel => xp - xpForLevel(level);
  int get xpForNextLevel => xpForLevel(level + 1) - xpForLevel(level);

  static int levelForXp(int xp) =>
      math.sqrt(xp / AppConstants.xpPerLevelBase).floor() + 1;

  static int xpForLevel(int level) =>
      (level - 1) * (level - 1) * AppConstants.xpPerLevelBase;

  static ChildProfile fresh() => const ChildProfile(
        id: 'local_child',
        nickname: 'Explorer',
        age: 5,
        avatarId: 'fox_01',
        avatarUrl: null,
        xp: 0,
        coins: 0,
        badges: [],
        streakCurrent: 0,
        streakLongest: 0,
        lastActiveDate: '',
        dailyLimitMin: AppConstants.defaultDailyLimitMin,
        lessonsCompleted: 0,
      );

  ChildProfile copyWith({
    String? nickname,
    int? age,
    String? avatarId,
    Object? avatarUrl = _profileSentinel,
    int? xp,
    int? coins,
    List<String>? badges,
    int? streakCurrent,
    int? streakLongest,
    String? lastActiveDate,
    int? dailyLimitMin,
    int? lessonsCompleted,
    String? birthday,
    List<String>? ownedBorderIds,
    String? equippedBorderId,
  }) =>
      ChildProfile(
        id: id,
        nickname: nickname ?? this.nickname,
        age: age ?? this.age,
        avatarId: avatarId ?? this.avatarId,
        avatarUrl:
            avatarUrl == _profileSentinel ? this.avatarUrl : avatarUrl as String?,
        xp: xp ?? this.xp,
        coins: coins ?? this.coins,
        badges: badges ?? this.badges,
        streakCurrent: streakCurrent ?? this.streakCurrent,
        streakLongest: streakLongest ?? this.streakLongest,
        lastActiveDate: lastActiveDate ?? this.lastActiveDate,
        dailyLimitMin: dailyLimitMin ?? this.dailyLimitMin,
        lessonsCompleted: lessonsCompleted ?? this.lessonsCompleted,
        birthday: birthday ?? this.birthday,
        ownedBorderIds: ownedBorderIds ?? this.ownedBorderIds,
        equippedBorderId: equippedBorderId ?? this.equippedBorderId,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'nickname': nickname,
        'age': age,
        'avatarId': avatarId,
        'avatarUrl': avatarUrl,
        'xp': xp,
        'coins': coins,
        'badges': badges,
        'streakCurrent': streakCurrent,
        'streakLongest': streakLongest,
        'lastActiveDate': lastActiveDate,
        'dailyLimitMin': dailyLimitMin,
        'lessonsCompleted': lessonsCompleted,
        'birthday': birthday,
        'ownedBorderIds': ownedBorderIds,
        'equippedBorderId': equippedBorderId,
      };

  factory ChildProfile.fromMap(Map map) => ChildProfile(
        id: map['id'] as String? ?? 'local_child',
        nickname: (map['nickname'] as String?) ?? 'Explorer',
        age: (map['age'] as int?) ?? 5,
        avatarId: (map['avatarId'] as String?) ?? 'fox_01',
        avatarUrl: map['avatarUrl'] as String?,
        xp: (map['xp'] as int?) ?? 0,
        coins: (map['coins'] as int?) ?? 0,
        badges: List<String>.from((map['badges'] as List?) ?? const []),
        streakCurrent: (map['streakCurrent'] as int?) ?? 0,
        streakLongest: (map['streakLongest'] as int?) ?? 0,
        lastActiveDate: (map['lastActiveDate'] as String?) ?? '',
        dailyLimitMin:
            (map['dailyLimitMin'] as int?) ?? AppConstants.defaultDailyLimitMin,
        lessonsCompleted: (map['lessonsCompleted'] as int?) ?? 0,
        birthday: (map['birthday'] as String?) ?? '',
        ownedBorderIds:
            List<String>.from((map['ownedBorderIds'] as List?) ?? const []),
        equippedBorderId: (map['equippedBorderId'] as String?) ?? '',
      );
}

class RewardResult {
  const RewardResult({
    required this.xpEarned,
    required this.coinsEarned,
    required this.leveledUp,
    required this.newBadges,
    required this.stars,
  });

  final int xpEarned;
  final int coinsEarned;
  final bool leveledUp;
  final List<Badge> newBadges;
  final int stars; // 1–3
}

class Badge {
  const Badge({
    required this.id,
    required this.title,
    required this.emoji,
    required this.description,
  });

  final String id;
  final String title;
  final String emoji;
  final String description;
}

class BadgeRule {
  const BadgeRule({required this.badge, required this.isEarned});

  final Badge badge;
  final bool Function(ChildProfile) isEarned;
}

// 18 badges — 6 rows of 3 in the grid
final List<BadgeRule> badgeRules = [
  // ── Lesson milestones ───────────────────────────────────────────────────────
  BadgeRule(
    badge: const Badge(
      id: 'first_lesson',
      title: 'First Steps',
      emoji: '👣',
      description: 'Complete your first activity',
    ),
    isEarned: (p) => p.lessonsCompleted >= 1,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'lessons_5',
      title: 'Quick Start',
      emoji: '⚡',
      description: 'Complete 5 activities',
    ),
    isEarned: (p) => p.lessonsCompleted >= 5,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'lessons_10',
      title: 'Busy Bee',
      emoji: '🐝',
      description: 'Complete 10 activities',
    ),
    isEarned: (p) => p.lessonsCompleted >= 10,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'lessons_25',
      title: 'Go-Getter',
      emoji: '🎯',
      description: 'Complete 25 activities',
    ),
    isEarned: (p) => p.lessonsCompleted >= 25,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'lessons_50',
      title: 'Super Scholar',
      emoji: '🎓',
      description: 'Complete 50 activities',
    ),
    isEarned: (p) => p.lessonsCompleted >= 50,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'lessons_100',
      title: 'Century Club',
      emoji: '💎',
      description: 'Complete 100 activities',
    ),
    isEarned: (p) => p.lessonsCompleted >= 100,
  ),
  // ── Streak milestones ───────────────────────────────────────────────────────
  BadgeRule(
    badge: const Badge(
      id: 'streak_3',
      title: 'On Fire',
      emoji: '🔥',
      description: 'Learn 3 days in a row',
    ),
    isEarned: (p) => p.streakCurrent >= 3,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'streak_7',
      title: 'Week Champion',
      emoji: '🏆',
      description: 'Learn 7 days in a row',
    ),
    isEarned: (p) => p.streakCurrent >= 7,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'streak_14',
      title: 'Two Weeks Strong',
      emoji: '🌊',
      description: 'Learn 14 days in a row',
    ),
    isEarned: (p) => p.streakCurrent >= 14,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'streak_30',
      title: 'Unstoppable',
      emoji: '☄️',
      description: 'Learn 30 days in a row',
    ),
    isEarned: (p) => p.streakCurrent >= 30,
  ),
  // ── Level milestones ────────────────────────────────────────────────────────
  BadgeRule(
    badge: const Badge(
      id: 'level_3',
      title: 'Level Up!',
      emoji: '🚀',
      description: 'Reach Level 3',
    ),
    isEarned: (p) => p.level >= 3,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'level_5',
      title: 'Rising Star',
      emoji: '⭐',
      description: 'Reach Level 5',
    ),
    isEarned: (p) => p.level >= 5,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'level_10',
      title: 'Champion',
      emoji: '👑',
      description: 'Reach Level 10',
    ),
    isEarned: (p) => p.level >= 10,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'level_20',
      title: 'Legend',
      emoji: '🌈',
      description: 'Reach Level 20',
    ),
    isEarned: (p) => p.level >= 20,
  ),
  // ── XP milestones ───────────────────────────────────────────────────────────
  BadgeRule(
    badge: const Badge(
      id: 'xp_100',
      title: 'XP Hunter',
      emoji: '✨',
      description: 'Earn 100 XP total',
    ),
    isEarned: (p) => p.xp >= 100,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'xp_500',
      title: 'XP Star',
      emoji: '🌟',
      description: 'Earn 500 XP total',
    ),
    isEarned: (p) => p.xp >= 500,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'xp_1000',
      title: 'XP Legend',
      emoji: '💫',
      description: 'Earn 1,000 XP total',
    ),
    isEarned: (p) => p.xp >= 1000,
  ),
  BadgeRule(
    badge: const Badge(
      id: 'xp_2000',
      title: 'XP Master',
      emoji: '🎖️',
      description: 'Earn 2,000 XP total',
    ),
    isEarned: (p) => p.xp >= 2000,
  ),
];
