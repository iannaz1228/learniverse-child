import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_bootstrap.dart';
import '../../features/authentication/application/auth_notifier.dart';
import '../../shared/services/local_store.dart';

class UsageState {
  const UsageState({this.isLocked = false, this.minutesUsedToday = 0});
  final bool isLocked;
  final int minutesUsedToday;
}

final usageProvider = NotifierProvider<UsageNotifier, UsageState>(UsageNotifier.new);

class UsageNotifier extends Notifier<UsageState> {
  RealtimeChannel? _channel;

  @override
  UsageState build() {
    // Watch auth so this rebuilds (and re-subscribes) when the user logs in
    final authUser = ref.watch(authStateProvider).asData?.value;

    final box = LocalStore.box(LocalStore.usageBox);
    final locked = (box.get('locked'))?['locked'] as bool? ?? false;

    if (authUser != null) {
      _subscribeToRemoteLock(authUser.id);
    }
    ref.onDispose(() => _channel?.unsubscribe());

    return UsageState(isLocked: locked);
  }

  void _subscribeToRemoteLock(String userId) {
    final client = ref.read(supabaseClientProvider);
    if (client == null) return;

    // Sync initial is_locked from Supabase right after login
    _syncIsLocked(client, userId);

    _channel?.unsubscribe();
    _channel = client
        .channel('child_lock_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'profiles',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: userId,
          ),
          callback: (payload) {
            final remoteLocked = payload.newRecord['is_locked'] as bool? ?? false;
            if (remoteLocked != state.isLocked) {
              _applyLock(remoteLocked);
            }
          },
        )
        .subscribe();
  }

  Future<void> _syncIsLocked(SupabaseClient client, String userId) async {
    try {
      final data = await client
          .from('profiles')
          .select('is_locked, access_start_time, access_end_time')
          .eq('id', userId)
          .maybeSingle();
      if (data == null) return;
      final remoteLocked = data['is_locked'] as bool? ?? false;
      final outsideHours = _isOutsideAccessHours(
        data['access_start_time'] as String?,
        data['access_end_time']   as String?,
      );
      final shouldLock = remoteLocked || outsideHours;
      if (shouldLock != state.isLocked) _applyLock(shouldLock);
    } catch (_) {}
  }

  bool _isOutsideAccessHours(String? start, String? end) {
    if (start == null || end == null || start.isEmpty || end.isEmpty) return false;
    final now = DateTime.now();
    final startParts = start.split(':');
    final endParts   = end.split(':');
    if (startParts.length != 2 || endParts.length != 2) return false;
    final startMinutes = int.tryParse(startParts[0])! * 60 + int.tryParse(startParts[1])!;
    final endMinutes   = int.tryParse(endParts[0])!   * 60 + int.tryParse(endParts[1])!;
    final nowMinutes   = now.hour * 60 + now.minute;
    if (startMinutes <= endMinutes) {
      return nowMinutes < startMinutes || nowMinutes >= endMinutes;
    } else {
      // Overnight window (e.g. 22:00 – 07:00)
      return nowMinutes >= endMinutes && nowMinutes < startMinutes;
    }
  }

  void _applyLock(bool locked) {
    state = UsageState(isLocked: locked, minutesUsedToday: state.minutesUsedToday);
    _persist(locked);
  }

  void unlock() => _applyLock(false);
  void lock()   => _applyLock(true);

  void _persist(bool locked) {
    LocalStore.box(LocalStore.usageBox)
        .put('locked', {'locked': locked} as Map<dynamic, dynamic>);
  }
}
