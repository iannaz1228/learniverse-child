import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/reward_models.dart';
import '../services/local_store.dart';

final profileProvider =
    NotifierProvider<ProfileNotifier, ChildProfile>(ProfileNotifier.new);

/// Active child's profile — persisted in Hive on every change.
class ProfileNotifier extends Notifier<ChildProfile> {
  static const _key = 'active';

  @override
  ChildProfile build() {
    final stored = LocalStore.box(LocalStore.profileBox).get(_key);
    return stored == null ? ChildProfile.fresh() : ChildProfile.fromMap(stored);
  }

  void update(ChildProfile profile) {
    state = profile;
    LocalStore.box(LocalStore.profileBox).put(_key, profile.toMap() as Map<dynamic, dynamic>);
  }

  void addXpAndCoins(int xp, int coins) {
    _applyAndCheckBadges(state.copyWith(
      xp: state.xp + xp,
      coins: state.coins + coins,
    ));
    _pushToSupabase();
  }

  /// Like [addXpAndCoins] but also increments [lessonsCompleted] by 1.
  /// Call this at the end of each completed activity/round.
  /// Pass [route] (e.g. 'ABC Adventures') so the parent activity log is readable.
  void recordLesson(int xp, int coins, {String route = 'lesson'}) {
    _applyAndCheckBadges(state.copyWith(
      xp: state.xp + xp,
      coins: state.coins + coins,
      lessonsCompleted: state.lessonsCompleted + 1,
    ));
    _pushToSupabase();
    _logActivitySession(route);
  }

  // ── Supabase sync (best-effort, never blocks the user) ──────────────────────

  /// Public: call on app open / login to push all accumulated Hive progress.
  void pushAllToSupabase() => Future.microtask(_doSupabaseSync);

  /// Fetches coins from Supabase and applies if greater than local value.
  /// Call before [pushAllToSupabase] on app open so parent-gifted coins are
  /// not overwritten by stale local Hive data.
  Future<void> pullCoinsFromSupabase() async {
    try {
      final client = Supabase.instance.client;
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;
      final data = await client
          .from('profiles')
          .select('coins')
          .eq('id', userId)
          .maybeSingle();
      final remoteCoins = (data?['coins'] as num?)?.toInt() ?? 0;
      if (remoteCoins > state.coins) {
        update(state.copyWith(coins: remoteCoins));
      }
    } catch (_) {}
  }

  void _pushToSupabase() {
    Future.microtask(_doSupabaseSync);
  }

  Future<void> _doSupabaseSync() async {
    try {
      final client = Supabase.instance.client;
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;

      // Collect all Hive profile-box entries (per-module progress maps)
      // into a single JSONB object for the parent to read.
      final profileBox = LocalStore.box(LocalStore.profileBox);
      final hiveProgress = <String, dynamic>{};
      for (final key in profileBox.keys) {
        if (key == 'active') continue;
        final val = profileBox.get(key);
        if (val is Map) {
          hiveProgress[key.toString()] = _deepJsonMap(val);
        }
      }

      await client.from('profiles').update({
        'xp':                state.xp,
        'coins':             state.coins,
        'level':             state.level,
        'streak_current':    state.streakCurrent,
        'streak_longest':    state.streakLongest,
        'badges':            state.badges,
        'hive_progress':     hiveProgress,
        'last_active_at':    DateTime.now().toIso8601String(),
        if (state.avatarId.isNotEmpty) 'avatar_id': state.avatarId,
        // When emoji is active, clear the photo URL so parent sees the emoji
        if (state.avatarId.isNotEmpty) 'avatar_url': state.avatarUrl,
      }).eq('id', userId);
    } catch (_) {}
  }

  Future<void> _logActivitySession(String route) async {
    try {
      final client = Supabase.instance.client;
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;
      final now = DateTime.now().toIso8601String();
      await client.from('activity_sessions').insert({
        'child_id':    userId,
        'route':       route,
        'started_at':  now,
        'ended_at':    now,
        'duration_sec': 0,
      });
    } catch (_) {}
  }

  /// Recursively converts Hive's Map<dynamic,dynamic> to Map<String,dynamic>
  /// so it can be serialised to JSON for Supabase.
  static Map<String, dynamic> _deepJsonMap(Map m) => {
        for (final e in m.entries)
          e.key.toString(): e.value is Map ? _deepJsonMap(e.value as Map) : e.value,
      };

  void _applyAndCheckBadges(ChildProfile updated) {
    final newIds = badgeRules
        .where((r) =>
            !state.badges.contains(r.badge.id) && r.isEarned(updated))
        .map((r) => r.badge.id)
        .toList();
    if (newIds.isNotEmpty) {
      updated = updated.copyWith(
          badges: [...updated.badges, ...newIds]);
    }
    update(updated);
  }

  /// Spend [coins] from the wallet. Returns false if not enough.
  bool spendCoins(int coins) {
    if (state.coins < coins) return false;
    update(state.copyWith(coins: state.coins - coins));
    return true;
  }

  /// Mark a border as owned (called after coin purchase or IAP grant).
  void unlockBorder(String borderId) {
    if (state.ownedBorderIds.contains(borderId)) return;
    update(state.copyWith(
      ownedBorderIds: [...state.ownedBorderIds, borderId],
    ));
  }

  /// Equip a border. Pass empty string to remove border.
  void equipBorder(String borderId) {
    update(state.copyWith(equippedBorderId: borderId));
  }

  /// Set child's birthday as 'MM-dd' (e.g. '06-14').
  void setBirthday(String mmdd) {
    update(state.copyWith(birthday: mmdd));
  }

  void reset() {
    LocalStore.box(LocalStore.profileBox).delete(_key);
    state = ChildProfile.fresh();
  }

  /// Fetches profile data from Supabase and syncs to local store.
  /// Called after login so a returning user gets their data on any device.
  /// Requires columns: nickname, avatar_url, birthday, owned_border_ids,
  /// equipped_border_id — add these to the Supabase `profiles` table.
  Future<void> syncFromSupabase(SupabaseClient client, String userId) async {
    try {
      final data = await client
          .from('profiles')
          .select(
              'nickname, avatar_url, birthday, owned_border_ids, equipped_border_id, coins')
          .eq('id', userId)
          .maybeSingle();
      if (data == null) return;

      var updated = state;

      final nickname = data['nickname'] as String?;
      if (nickname != null && nickname.trim().isNotEmpty) {
        updated = updated.copyWith(nickname: nickname.trim());
      }

      final remoteUrl = data['avatar_url'] as String?;
      if (remoteUrl != null && remoteUrl.startsWith('http')) {
        final busted = '$remoteUrl?t=${DateTime.now().millisecondsSinceEpoch}';
        updated = updated.copyWith(avatarUrl: busted);
      }

      final birthday = data['birthday'] as String?;
      if (birthday != null && birthday.isNotEmpty) {
        updated = updated.copyWith(birthday: birthday);
      }

      final ownedRaw = data['owned_border_ids'];
      if (ownedRaw is List && ownedRaw.isNotEmpty) {
        updated = updated.copyWith(
            ownedBorderIds: List<String>.from(ownedRaw));
      }

      final equippedId = data['equipped_border_id'] as String?;
      if (equippedId != null) {
        updated = updated.copyWith(equippedBorderId: equippedId);
      }

      // Take the higher of local vs remote coins so parent-gifted coins are not lost.
      final remoteCoins = (data['coins'] as num?)?.toInt() ?? 0;
      if (remoteCoins > updated.coins) {
        updated = updated.copyWith(coins: remoteCoins);
      }

      update(updated);
    } catch (_) {
      // Best-effort — login must not fail because of this
    }
  }

  /// Pushes border & birthday fields to Supabase.
  /// Call after any purchase, equip change, or birthday update.
  Future<void> pushBorderDataToSupabase(
      SupabaseClient client, String userId) async {
    try {
      await client.from('profiles').upsert({
        'id': userId,
        'birthday': state.birthday,
        'owned_border_ids': state.ownedBorderIds,
        'equipped_border_id': state.equippedBorderId,
      });
    } catch (_) {
      // Best-effort
    }
  }
}
