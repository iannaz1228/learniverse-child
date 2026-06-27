import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_bootstrap.dart';
import 'sync_queue.dart';

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final client = ref.read(supabaseClientProvider);
  return SyncEngine(client: client);
});

/// Drains the offline write queue whenever connectivity is restored.
class SyncEngine {
  SyncEngine({required this.client});

  final SupabaseClient? client;
  final _queue = SyncQueue();
  StreamSubscription? _sub;

  void start() {
    if (client == null) return;
    _sub = Connectivity()
        .onConnectivityChanged
        .listen((results) {
      if (results.any((r) => r != ConnectivityResult.none)) {
        _flush();
      }
    });
  }

  Future<void> _flush() async {
    if (client == null || _queue.isEmpty) return;
    final ops = _queue.drain();
    for (final op in ops) {
      try {
        if (op.type == 'delete') {
          await client!.from(op.collection).delete().eq('id', op.docId);
        } else {
          // upsert — insert or update based on primary key
          await client!.from(op.collection).upsert({
            'id': op.docId,
            ...op.data,
          });
        }
      } catch (e) {
        debugPrint('SyncEngine flush error [${op.collection}/${op.docId}]: $e');
        _queue.enqueue(op);
      }
    }
  }

  void dispose() => _sub?.cancel();
}
