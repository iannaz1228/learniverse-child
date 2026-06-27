import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase_bootstrap.dart';

// ── Models ────────────────────────────────────────────────────────────────────

class ChildParentReward {
  const ChildParentReward({
    required this.id,
    required this.name,
    required this.emoji,
    required this.description,
    required this.coinPrice,
  });
  final String id;
  final String name;
  final String emoji;
  final String description;
  final int coinPrice;

  factory ChildParentReward.fromMap(Map<String, dynamic> m) =>
      ChildParentReward(
        id: m['id'] as String,
        name: m['name'] as String? ?? '',
        emoji: m['emoji'] as String? ?? '🎁',
        description: m['description'] as String? ?? '',
        coinPrice: (m['coin_price'] as num?)?.toInt() ?? 10,
      );
}

// pending | approved | denied | none
class RewardRequestStatus {
  const RewardRequestStatus({required this.requestId, required this.status});
  final String? requestId;
  final String status; // 'none', 'pending', 'approved', 'denied'

  bool get isPending  => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isDenied   => status == 'denied';
  bool get hasRequest => status != 'none';
}

// ── Parent rewards for child ──────────────────────────────────────────────────

final parentRewardsForChildProvider =
    FutureProvider<List<ChildParentReward>>((ref) async {
  final client = ref.read(supabaseClientProvider);
  final userId = client?.auth.currentUser?.id;
  if (client == null || userId == null) return [];

  // Get child's parent_id
  final profile = await client
      .from('profiles')
      .select('parent_id')
      .eq('id', userId)
      .maybeSingle();

  final parentId = profile?['parent_id'] as String?;
  if (parentId == null) return [];

  final rows = await client
      .from('parent_rewards')
      .select()
      .eq('parent_id', parentId)
      .eq('is_active', true)
      .order('created_at', ascending: false);

  return (rows as List)
      .map((r) => ChildParentReward.fromMap(r))
      .toList();
});

// ── My request statuses ───────────────────────────────────────────────────────

final myRewardRequestsProvider =
    FutureProvider<Map<String, RewardRequestStatus>>((ref) async {
  final client = ref.read(supabaseClientProvider);
  final userId = client?.auth.currentUser?.id;
  if (client == null || userId == null) return {};

  final rows = await client
      .from('reward_requests')
      .select('id, reward_id, status')
      .eq('child_id', userId)
      .order('created_at', ascending: false);

  // Keep the latest request per reward
  final Map<String, RewardRequestStatus> map = {};
  for (final r in (rows as List)) {
    final rewardId = r['reward_id'] as String;
    if (!map.containsKey(rewardId)) {
      map[rewardId] = RewardRequestStatus(
        requestId: r['id'] as String,
        status: r['status'] as String? ?? 'pending',
      );
    }
  }
  return map;
});

// ── Request action ────────────────────────────────────────────────────────────

final rewardRequestActionsProvider =
    Provider((ref) => _ChildRewardActions(ref));

class _ChildRewardActions {
  const _ChildRewardActions(this._ref);
  final Ref _ref;

  Future<String?> requestReward(ChildParentReward reward, String parentId) async {
    final client = _ref.read(supabaseClientProvider);
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return 'Not signed in';
    try {
      await client.from('reward_requests').insert({
        'reward_id': reward.id,
        'child_id': userId,
        'parent_id': parentId,
        'coin_price_at_request': reward.coinPrice,
        'status': 'pending',
      });
      _ref.invalidate(myRewardRequestsProvider);
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

// ── Parent ID for child (cached) ──────────────────────────────────────────────

final childParentIdProvider = FutureProvider<String?>((ref) async {
  final client = ref.read(supabaseClientProvider);
  final userId = client?.auth.currentUser?.id;
  if (client == null || userId == null) return null;
  final data = await client
      .from('profiles')
      .select('parent_id')
      .eq('id', userId)
      .maybeSingle();
  return data?['parent_id'] as String?;
});
