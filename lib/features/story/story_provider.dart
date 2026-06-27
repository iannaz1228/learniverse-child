import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase_bootstrap.dart';
import '../../features/authentication/application/auth_notifier.dart';
import '../../shared/providers/profile_provider.dart';

// ── Models ───────────────────────────────────────────────────────────────────

class StoryPage {
  const StoryPage({required this.imageUrl, required this.text});
  final String imageUrl;
  final String text;

  factory StoryPage.fromJson(Map<String, dynamic> json) => StoryPage(
        imageUrl: json['image_url'] as String? ?? '',
        text: json['text'] as String? ?? '',
      );
}

enum StoryTier { free, coins, premium }

class Story {
  const Story({
    required this.id,
    required this.externalId,
    required this.title,
    required this.description,
    required this.coverUrl,
    required this.level,
    required this.pageCount,
    required this.tier,
    required this.coinPrice,
    this.youtubeId,
    this.pages = const [],
  });

  final String id;
  final String externalId;
  final String title;
  final String description;
  final String coverUrl;
  final int level;
  final int pageCount;
  final StoryTier tier;
  final int coinPrice;
  final String? youtubeId;
  final List<StoryPage> pages;

  bool get isFree => tier == StoryTier.free;
  bool get requiresCoins => tier == StoryTier.coins;
  bool get isPremium => tier == StoryTier.premium;
  bool get isVideo => youtubeId != null && youtubeId!.isNotEmpty;

  static String youtubeThumbnail(String videoId) =>
      'https://img.youtube.com/vi/$videoId/hqdefault.jpg';

  factory Story.fromJson(Map<String, dynamic> json) {
    final tierStr = json['tier'] as String? ?? 'free';
    final tier = switch (tierStr) {
      'coins'   => StoryTier.coins,
      'premium' => StoryTier.premium,
      _         => StoryTier.free,
    };
    final youtubeId = json['youtube_id'] as String?;
    final rawPages = json['pages'] as List<dynamic>? ?? [];
    final coverUrl = json['cover_url'] as String? ??
        (youtubeId != null ? Story.youtubeThumbnail(youtubeId) : '');
    return Story(
      id: json['id'] as String,
      externalId: json['external_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      coverUrl: coverUrl,
      level: json['level'] as int? ?? 1,
      pageCount: json['page_count'] as int? ?? 0,
      tier: tier,
      coinPrice: json['coin_price'] as int? ?? 0,
      youtubeId: youtubeId,
      pages: rawPages
          .map((p) => StoryPage.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }
}

// ── Providers ────────────────────────────────────────────────────────────────

// All stories for the grid (no pages — light payload)
final storiesProvider = FutureProvider<List<Story>>((ref) async {
  ref.watch(authStateProvider);
  final client = ref.read(supabaseClientProvider);
  if (client == null) return [];

  try {
    final data = await client
        .from('stories')
        .select('id, external_id, title, description, cover_url, level, page_count, tier, coin_price, youtube_id')
        .order('tier')
        .order('level')
        .order('title');
    return data.map((e) => Story.fromJson(e)).toList();
  } catch (_) {
    return [];
  }
});

// Story IDs that this child has unlocked with coins
final unlockedStoryIdsProvider = FutureProvider<Set<String>>((ref) async {
  final authUser = ref.watch(authStateProvider).asData?.value;
  if (authUser == null) return {};
  final client = ref.read(supabaseClientProvider);
  if (client == null) return {};

  try {
    final data = await client
        .from('story_unlocks')
        .select('story_id')
        .eq('child_id', authUser.id);
    return data.map<String>((e) => e['story_id'] as String).toSet();
  } catch (_) {
    return {};
  }
});

// Whether a child can read a given story
bool canReadStory(Story story, Set<String> unlockedIds, {bool storyPack = false}) {
  if (story.isFree) return true;
  if (story.requiresCoins) return unlockedIds.contains(story.id);
  if (story.isPremium) return storyPack;
  return false;
}

// Whether this child's profile has the Story Pack unlocked (set by parent)
final storyPackProvider = FutureProvider<bool>((ref) async {
  final authUser = ref.watch(authStateProvider).asData?.value;
  if (authUser == null) return false;
  final client = ref.read(supabaseClientProvider);
  if (client == null) return false;
  try {
    final data = await client
        .from('profiles')
        .select('story_pack')
        .eq('id', authUser.id)
        .maybeSingle();
    return data?['story_pack'] as bool? ?? false;
  } catch (_) {
    return false;
  }
});

// Single story with full pages (for the reader)
final storyDetailProvider = FutureProvider.family<Story?, String>((ref, storyId) async {
  final client = ref.read(supabaseClientProvider);
  if (client == null) return null;

  try {
    final data = await client
        .from('stories')
        .select()
        .eq('id', storyId)
        .maybeSingle();
    if (data == null) return null;
    return Story.fromJson(data);
  } catch (_) {
    return null;
  }
});

// ── Unlock action ─────────────────────────────────────────────────────────────

class StoryUnlockNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  // Returns null on success, error string on failure
  Future<String?> unlockWithCoins(String storyId) async {
    final client = ref.read(supabaseClientProvider);
    if (client == null) return 'No connection';

    try {
      final result = await client.rpc('unlock_story', params: {'p_story_id': storyId});
      final code = result as String? ?? '';
      if (code == 'ok' || code == 'already_unlocked') {
        ref.invalidate(unlockedStoryIdsProvider);
        ref.invalidate(profileProvider); // refresh coin balance
        return null;
      }
      if (code == 'insufficient_coins') return 'Not enough coins 🪙';
      if (code == 'premium') return 'This story needs a Story Pack from a parent.';
      return 'Something went wrong';
    } catch (e) {
      return e.toString();
    }
  }
}

final storyUnlockProvider =
    AsyncNotifierProvider<StoryUnlockNotifier, void>(StoryUnlockNotifier.new);
