import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';

final mathProgressProvider =
    NotifierProvider<MathProgressNotifier, Set<int>>(MathProgressNotifier.new);

class MathProgressNotifier extends Notifier<Set<int>> {
  static const _key = 'math_counting';

  @override
  Set<int> build() {
    final stored = LocalStore.box(LocalStore.profileBox).get(_key);
    if (stored == null) return {};
    return Set<int>.from(
      (stored['numbers'] as List?)?.map((e) => e as int) ?? [],
    );
  }

  void markCompleted(int number) {
    final alreadyDone = state.contains(number);
    state = {...state, number};
    LocalStore.box(LocalStore.profileBox)
        .put(_key, {'numbers': state.toList()});
    if (!alreadyDone) {
      ref.read(profileProvider.notifier).addXpAndCoins(5, 2);
    }
  }

  void reset() {
    state = {};
    LocalStore.box(LocalStore.profileBox).delete(_key);
  }
}

// Fish asset paths (fish0.png = original fish.png, fish1–fish11)
const List<String> kFishImages = [
  'assets/images/math/fish0.png',
  'assets/images/math/fish1.png',
  'assets/images/math/fish2.png',
  'assets/images/math/fish3.png',
  'assets/images/math/fish4.png',
  'assets/images/math/fish5.png',
  'assets/images/math/fish6.png',
  'assets/images/math/fish7.png',
  'assets/images/math/fish8.png',
  'assets/images/math/fish9.png',
  'assets/images/math/fish10.png',
  'assets/images/math/fish11.png',
];

const Map<int, String> kNumberWords = {
  1: 'one',   2: 'two',   3: 'three', 4: 'four',  5: 'five',
  6: 'six',   7: 'seven', 8: 'eight', 9: 'nine',  10: 'ten',
};
