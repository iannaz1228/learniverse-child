import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';

final animalProvider =
    NotifierProvider<AnimalNotifier, Set<String>>(AnimalNotifier.new);

class AnimalNotifier extends Notifier<Set<String>> {
  static const _key = 'animal_discovered';

  @override
  Set<String> build() {
    final raw = LocalStore.box(LocalStore.profileBox).get(_key);
    if (raw == null) return {};
    final ids = raw['ids'];
    if (ids is List) return Set<String>.from(ids.cast<String>());
    return {};
  }

  void discover(String animalId) {
    if (state.contains(animalId)) return;
    state = {...state, animalId};
    ref.read(profileProvider.notifier).addXpAndCoins(10, 2);
    _persist();
  }

  void _persist() {
    LocalStore.box(LocalStore.profileBox)
        .put(_key, {'ids': state.toList()} as Map<dynamic, dynamic>);
  }
}
