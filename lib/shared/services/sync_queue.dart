import 'package:hive/hive.dart';

import 'local_store.dart';
import 'sync_op.dart';

/// Durable queue backed by Hive. Ops survive app restarts.
class SyncQueue {
  Box<Map> get _box => LocalStore.box(LocalStore.syncQueueBox);

  void enqueue(SyncOp op) => _box.put(op.id, op.toMap() as Map<dynamic, dynamic>);

  List<SyncOp> drain() {
    final ops = _box.values.map((m) => SyncOp.fromMap(m)).toList();
    _box.clear();
    return ops;
  }

  bool get isEmpty => _box.isEmpty;
}
