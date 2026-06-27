import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/providers/profile_provider.dart';
import '../../../../shared/services/local_store.dart';
import '../models/element_model.dart';
import '../services/element_service.dart';

// ── All elements (async) ─────────────────────────────────────────────────────

final elementListProvider = FutureProvider<List<ElementModel>>((ref) {
  return ElementService.loadAll();
});

// ── Discovered elements (persisted) ──────────────────────────────────────────

final elementDiscoveryProvider =
    NotifierProvider<ElementDiscoveryNotifier, Set<int>>(
        ElementDiscoveryNotifier.new);

class ElementDiscoveryNotifier extends Notifier<Set<int>> {
  static const _key = 'elements_discovered';

  @override
  Set<int> build() {
    final raw = LocalStore.box(LocalStore.profileBox).get(_key);
    if (raw is Map) {
      final ids = raw['ids'];
      if (ids is List) return Set<int>.from(ids.map((e) => e as int));
    }
    return {};
  }

  void discover(int atomicNumber) {
    if (state.contains(atomicNumber)) return;
    state = {...state, atomicNumber};
    ref.read(profileProvider.notifier).addXpAndCoins(5, 1);
    LocalStore.box(LocalStore.profileBox)
        .put(_key, {'ids': state.toList()});
  }
}
