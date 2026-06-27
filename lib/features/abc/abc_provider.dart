import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';

/// Tracks which letters the child has learned (tapped) this session and beyond.
final abcProgressProvider =
    NotifierProvider<AbcProgressNotifier, Set<String>>(AbcProgressNotifier.new);

class AbcProgressNotifier extends Notifier<Set<String>> {
  static const _key = 'abc_learned';

  @override
  Set<String> build() {
    final stored = LocalStore.box(LocalStore.profileBox).get(_key);
    if (stored == null) return {};
    return Set<String>.from((stored['letters'] as List?) ?? []);
  }

  void markLearned(String letter) {
    final alreadyKnown = state.contains(letter);
    state = {...state, letter};
    LocalStore.box(LocalStore.profileBox)
        .put(_key, {'letters': state.toList()});
    if (!alreadyKnown) {
      ref.read(profileProvider.notifier).addXpAndCoins(5, 1);
    }
  }

  void reset() {
    state = {};
    LocalStore.box(LocalStore.profileBox).delete(_key);
  }
}

// ── Alphabet data ──────────────────────────────────────────────────────────

class AbcLetter {
  const AbcLetter({
    required this.letter,
    required this.word,
    required this.imagePath, // null = no image asset
  });

  final String letter;
  final String word;
  final String? imagePath;
}

const List<AbcLetter> kAlphabet = [
  AbcLetter(letter: 'A', word: 'Apple',     imagePath: 'assets/images/abc/apple.png'),
  AbcLetter(letter: 'B', word: 'Banana',    imagePath: 'assets/images/abc/banana.png'),
  AbcLetter(letter: 'C', word: 'Corn',      imagePath: 'assets/images/abc/corn.png'),
  AbcLetter(letter: 'D', word: 'Dog',       imagePath: 'assets/images/abc/dog.png'),
  AbcLetter(letter: 'E', word: 'Eggplant',  imagePath: 'assets/images/abc/eggplant.png'),
  AbcLetter(letter: 'F', word: 'Fly',       imagePath: 'assets/images/abc/fly.png'),
  AbcLetter(letter: 'G', word: 'Gold',      imagePath: 'assets/images/abc/gold.png'),
  AbcLetter(letter: 'H', word: 'Hat',       imagePath: 'assets/images/abc/hat.png'),
  AbcLetter(letter: 'I', word: 'Igloo',     imagePath: 'assets/images/abc/igloo.png'),
  AbcLetter(letter: 'J', word: 'Juice',     imagePath: 'assets/images/abc/juice.png'),
  AbcLetter(letter: 'K', word: 'Kettle',    imagePath: 'assets/images/abc/kettle.png'),
  AbcLetter(letter: 'L', word: 'Lamb',      imagePath: 'assets/images/abc/lamb.png'),
  AbcLetter(letter: 'M', word: 'Marker',    imagePath: 'assets/images/abc/marker.png'),
  AbcLetter(letter: 'N', word: 'Notebook',  imagePath: 'assets/images/abc/notebook.png'),
  AbcLetter(letter: 'O', word: 'Octopus',   imagePath: 'assets/images/abc/octopus.png'),
  AbcLetter(letter: 'P', word: 'Pizza',     imagePath: 'assets/images/abc/pizza.png'),
  AbcLetter(letter: 'Q', word: 'Queen',     imagePath: 'assets/images/abc/queen.png'),
  AbcLetter(letter: 'R', word: 'Rooster',   imagePath: 'assets/images/abc/rooster.png'),
  AbcLetter(letter: 'S', word: 'Snake',     imagePath: 'assets/images/abc/snake.png'),
  AbcLetter(letter: 'T', word: 'Telephone', imagePath: 'assets/images/abc/telephone.png'),
  AbcLetter(letter: 'U', word: 'Umbrella',  imagePath: 'assets/images/abc/umbrella.png'),
  AbcLetter(letter: 'V', word: 'Vase',      imagePath: 'assets/images/abc/vase.png'),
  AbcLetter(letter: 'W', word: 'Water',     imagePath: 'assets/images/abc/water.png'),
  AbcLetter(letter: 'X', word: 'X-ray',     imagePath: 'assets/images/abc/xray.png'),
  AbcLetter(letter: 'Y', word: 'Yak',       imagePath: 'assets/images/abc/yak.png'),
  AbcLetter(letter: 'Z', word: 'Zebra',     imagePath: 'assets/images/abc/zebra.png'),
];

const List<List<int>> kLetterColors = [
  [0xFFEF4444, 0xFFDC2626], // red
  [0xFFF97316, 0xFFEA580C], // orange
  [0xFFF59E0B, 0xFFD97706], // amber
  [0xFF10B981, 0xFF059669], // green
  [0xFF06B6D4, 0xFF0891B2], // cyan
  [0xFF6366F1, 0xFF4F46E5], // indigo
  [0xFF8B5CF6, 0xFF7C3AED], // violet
  [0xFFEC4899, 0xFFDB2777], // pink
];
