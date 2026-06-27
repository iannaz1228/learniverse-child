import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/services/local_store.dart';

// ── Data model ─────────────────────────────────────────────────────────────────

class ArtEntry {
  const ArtEntry({
    required this.path,
    required this.label,
    required this.savedAt,
  });
  final String path, label;
  final DateTime savedAt;

  Map<String, dynamic> toMap() => {
        'path': path,
        'label': label,
        'savedAt': savedAt.millisecondsSinceEpoch,
      };

  factory ArtEntry.fromMap(Map m) => ArtEntry(
        path: m['path'] as String,
        label: m['label'] as String,
        savedAt: DateTime.fromMillisecondsSinceEpoch(m['savedAt'] as int),
      );
}

// ── Notifier ───────────────────────────────────────────────────────────────────

class MyArtNotifier extends Notifier<List<ArtEntry>> {
  static const _key = 'my_art';

  @override
  List<ArtEntry> build() {
    final box = LocalStore.box(LocalStore.profileBox);
    final raw = box.get(_key);
    if (raw == null) return [];
    final list = (raw['entries'] as List?) ?? [];
    return list
        .map((e) => ArtEntry.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));
  }

  void save(String path, String label) {
    state = [ArtEntry(path: path, label: label, savedAt: DateTime.now()), ...state];
    _persist();
  }

  void delete(String path) {
    state = state.where((e) => e.path != path).toList();
    _persist();
  }

  void _persist() {
    LocalStore.box(LocalStore.profileBox).put(_key, {
      'entries': state.map((e) => e.toMap()).toList(),
    });
  }
}

final myArtProvider =
    NotifierProvider<MyArtNotifier, List<ArtEntry>>(MyArtNotifier.new);
