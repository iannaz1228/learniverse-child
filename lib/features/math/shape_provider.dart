import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';

final shapeProvider =
    NotifierProvider<ShapeNotifier, Set<String>>(ShapeNotifier.new);

class ShapeNotifier extends Notifier<Set<String>> {
  static const _key = 'shapes_discovered';

  @override
  Set<String> build() {
    final raw = LocalStore.box(LocalStore.profileBox).get(_key);
    if (raw is Map) {
      final ids = raw['ids'];
      if (ids is List) return Set<String>.from(ids.map((e) => '$e'));
    }
    return {};
  }

  void discover(String shapeId) {
    if (state.contains(shapeId)) return;
    state = {...state, shapeId};
    ref.read(profileProvider.notifier).addXpAndCoins(8, 2);
    LocalStore.box(LocalStore.profileBox)
        .put(_key, {'ids': state.toList()});
  }
}
