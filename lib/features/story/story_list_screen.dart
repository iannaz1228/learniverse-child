import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routes/app_router.dart';
import '../../shared/providers/profile_provider.dart';
import 'story_provider.dart';

// ── Coin image helper ─────────────────────────────────────────────────────────

Widget _coinImg({double size = 16}) => Image.asset(
      'assets/images/icons/coin-icon.png',
      width: size,
      height: size,
      errorBuilder: (_, __, ___) =>
          Icon(Icons.monetization_on_rounded, color: const Color(0xFFFBBF24), size: size),
    );

class StoryListScreen extends ConsumerWidget {
  const StoryListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storiesAsync  = ref.watch(storiesProvider);
    final unlockedAsync = ref.watch(unlockedStoryIdsProvider);
    final storyPack     = ref.watch(storyPackProvider).value ?? false;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0C4A6E), Color(0xFF0EA5E9), Color(0xFF38BDF8)],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(),
              Expanded(
                child: storiesAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                  error: (_, __) => const Center(
                    child: Text('Could not load stories 😔',
                        style: TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                  data: (stories) {
                    if (stories.isEmpty) return _EmptyState();
                    final unlockedIds = unlockedAsync.value ?? {};
                    return _StoryGrid(
                      stories: stories,
                      unlockedIds: unlockedIds,
                      storyPack: storyPack,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          ),
          const SizedBox(width: 4),
          const Text(
            '📖  Story Time',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('📚', style: TextStyle(fontSize: 64)),
          SizedBox(height: 16),
          Text(
            'No stories yet!\nAsk a grown-up to add some.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

// ── Grid ──────────────────────────────────────────────────────────────────────

class _StoryGrid extends StatelessWidget {
  const _StoryGrid({
    required this.stories,
    required this.unlockedIds,
    required this.storyPack,
  });
  final List<Story> stories;
  final Set<String> unlockedIds;
  final bool storyPack;

  @override
  Widget build(BuildContext context) {
    final free    = stories.where((s) => s.isFree).toList();
    final coins   = stories.where((s) => s.requiresCoins).toList();
    final premium = stories.where((s) => s.isPremium).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        if (free.isNotEmpty) ...[
          _SectionLabel(label: '🆓  Free Stories', color: const Color(0xFF10B981)),
          _Grid(stories: free, unlockedIds: unlockedIds, storyPack: false),
          const SizedBox(height: 20),
        ],
        if (coins.isNotEmpty) ...[
          _SectionLabel(label: '🪙  Unlock with Coins', color: const Color(0xFFF59E0B)),
          _Grid(stories: coins, unlockedIds: unlockedIds, storyPack: false),
          const SizedBox(height: 20),
        ],
        if (premium.isNotEmpty) ...[
          _SectionLabel(
            label: storyPack ? '👑  Story Pack — Unlocked' : '👑  Story Pack (Parent)',
            color: storyPack ? const Color(0xFF38BDF8) : const Color(0xFF8B5CF6),
          ),
          if (storyPack)
            _Grid(stories: premium, unlockedIds: const {}, storyPack: true)
          else ...[
            _PremiumBanner(count: premium.length),
            const SizedBox(height: 12),
            _PremiumLockedScroll(stories: premium),
          ],
        ],
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 15,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.stories, required this.unlockedIds, required this.storyPack});
  final List<Story> stories;
  final Set<String> unlockedIds;
  final bool storyPack;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: stories.length,
      itemBuilder: (_, i) => _StoryCard(
        story: stories[i],
        unlockedIds: unlockedIds,
        storyPack: storyPack,
      ),
    );
  }
}

// ── Premium showcase ──────────────────────────────────────────────────────────

class _PremiumBanner extends StatelessWidget {
  const _PremiumBanner({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4C1D95), Color(0xFF6D28D9), Color(0xFF9333EA)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Text('👑', style: TextStyle(fontSize: 22)),
                    SizedBox(width: 8),
                    Text(
                      'Story Pack',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '$count premium illustrated\nstories, unlocked by a parent.',
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => _askParent(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF6D28D9),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text(
                    'Ask a Parent',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Text('📚', style: TextStyle(fontSize: 54)),
        ],
      ),
    );
  }

  void _askParent(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('👑 Story Pack', textAlign: TextAlign.center),
        content: const Text(
          'Ask a parent to unlock the Story Pack\nfrom the parent app!',
          textAlign: TextAlign.center,
          style: TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }
}

class _PremiumLockedScroll extends StatelessWidget {
  const _PremiumLockedScroll({required this.stories});
  final List<Story> stories;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: stories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => _LockedCoverThumb(story: stories[i]),
      ),
    );
  }
}

class _LockedCoverThumb extends StatelessWidget {
  const _LockedCoverThumb({required this.story});
  final Story story;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 82,
        height: 110,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (story.coverUrl.isNotEmpty)
              ColorFiltered(
                colorFilter: ColorFilter.mode(
                  Colors.black.withValues(alpha: 0.55),
                  BlendMode.darken,
                ),
                child: Image.network(
                  story.coverUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      Container(color: const Color(0xFF2D1B69)),
                ),
              )
            else
              Container(color: const Color(0xFF2D1B69)),
            const Center(
              child: Icon(Icons.workspace_premium_rounded,
                  color: Color(0xFFE879F9), size: 26),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Story card ────────────────────────────────────────────────────────────────

class _StoryCard extends ConsumerWidget {
  const _StoryCard({
    required this.story,
    required this.unlockedIds,
    required this.storyPack,
  });
  final Story story;
  final Set<String> unlockedIds;
  final bool storyPack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isReadable = canReadStory(story, unlockedIds, storyPack: storyPack);

    return GestureDetector(
      onTap: () => _onTap(context, ref, isReadable),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 5,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                    child: story.coverUrl.isNotEmpty
                        ? Image.network(
                            story.coverUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _PlaceholderCover(),
                          )
                        : _PlaceholderCover(),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          story.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                            height: 1.2,
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            _LevelBadge(level: story.level),
                            const Spacer(),
                            Text(
                              '${story.pageCount}p',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Lock overlay
            if (!isReadable)
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.48),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            story.isPremium
                                ? Icons.workspace_premium_rounded
                                : Icons.lock_rounded,
                            color: story.isPremium
                                ? const Color(0xFFE879F9)
                                : const Color(0xFFFBBF24),
                            size: 30,
                          ),
                          const SizedBox(height: 5),
                          if (story.requiresCoins)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _coinImg(size: 15),
                                const SizedBox(width: 4),
                                Text(
                                  '${story.coinPrice}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            )
                          else
                            const Text(
                              '👑 Pack',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _onTap(BuildContext context, WidgetRef ref, bool isReadable) {
    if (isReadable) {
      context.push(AppRoutes.storyReader, extra: story.id);
      return;
    }
    if (story.isPremium) {
      _showPremiumDialog(context);
      return;
    }
    _showBuyDialog(context);
  }

  void _showPremiumDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('👑 Story Pack', textAlign: TextAlign.center),
        content: const Text(
          'Ask a parent to unlock the Story Pack\nfrom the parent app!',
          textAlign: TextAlign.center,
          style: TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showBuyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => _BuyStoryDialog(story: story),
    );
  }
}

// ── Buy dialog ────────────────────────────────────────────────────────────────

class _BuyStoryDialog extends ConsumerStatefulWidget {
  const _BuyStoryDialog({required this.story});
  final Story story;

  @override
  ConsumerState<_BuyStoryDialog> createState() => _BuyStoryDialogState();
}

class _BuyStoryDialogState extends ConsumerState<_BuyStoryDialog> {
  bool _loading = false;
  String? _error;

  Future<void> _unlock() async {
    setState(() { _loading = true; _error = null; });
    HapticFeedback.mediumImpact();
    final err = await ref
        .read(storyUnlockProvider.notifier)
        .unlockWithCoins(widget.story.id);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop();
      context.push(AppRoutes.storyReader, extra: widget.story.id);
    } else {
      setState(() { _loading = false; _error = err; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile   = ref.watch(profileProvider);
    final balance   = profile.coins;
    final canAfford = balance >= widget.story.coinPrice;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      title: Text(widget.story.title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.story.coverUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(widget.story.coverUrl,
                  height: 120, width: double.infinity, fit: BoxFit.cover),
            ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _coinImg(size: 28),
              const SizedBox(width: 8),
              Text(
                '${widget.story.coinPrice} coins',
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFF59E0B)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Your balance: $balance ',
                style: TextStyle(
                  fontSize: 13,
                  color: canAfford ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                  fontWeight: FontWeight.w600,
                ),
              ),
              _coinImg(size: 14),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFEF4444), fontSize: 13)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: (!canAfford || _loading) ? null : _unlock,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFF59E0B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _loading
              ? const SizedBox(
                  width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Unlock Story 🔓'),
        ),
      ],
    );
  }
}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _PlaceholderCover extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFFE0F2FE),
        child: const Center(child: Text('📖', style: TextStyle(fontSize: 48))),
      );
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: level == 1 ? const Color(0xFF10B981) : const Color(0xFF0EA5E9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Lvl $level',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
