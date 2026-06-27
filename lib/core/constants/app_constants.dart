abstract final class AppConstants {
  static const int xpPerLevelBase = 100;
  static const int defaultDailyLimitMin = 60;
  static const int coinsPerLesson = 5;
  static const int xpPerLesson = 20;

  // Avatar IDs bundled with the app (emoji-only for now)
  static const List<String> avatarIds = [
    'fox_01', 'bear_01', 'bunny_01', 'cat_01', 'dino_01', 'owl_01',
  ];

  static const Map<String, String> avatarEmojis = {
    'fox_01': '🦊',
    'bear_01': '🐻',
    'bunny_01': '🐰',
    'cat_01': '🐱',
    'dino_01': '🦕',
    'owl_01': '🦉',
  };
}
