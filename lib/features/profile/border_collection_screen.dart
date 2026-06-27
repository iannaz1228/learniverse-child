import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routes/app_router.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/widgets/avatar_with_border.dart';
import '../settings/settings_notifier.dart';
import '../shop/shop_models.dart';

class BorderCollectionScreen extends ConsumerWidget {
  const BorderCollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final isBday = profile.isBirthdayToday;

    // Split catalog into sections
    final coinBorders =
        kBorderCatalog.where((b) => b.isCoinBuyable).toList();
    final iapBorders =
        kBorderCatalog.where((b) => b.isIap).toList();
    final bdayBorders =
        kBorderCatalog.where((b) => b.isBirthday).toList();

    bool isUnlocked(BorderDef b) {
      if (b.isBirthday) return isBday || profile.ownedBorderIds.contains(b.id);
      return profile.ownedBorderIds.contains(b.id);
    }

    int ownedCount = kBorderCatalog
        .where((b) => isUnlocked(b))
        .length;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E0533), Color(0xFF3B0764), Color(0xFF4C1D95)],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              // ── Header ─────────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white),
                      ),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'My Borders 🖼️',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'Tap to equip or remove',
                              style: TextStyle(
                                  color: Colors.white60, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      // Owned count badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFA855F7).withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: const Color(0xFFA855F7)
                                  .withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          '$ownedCount / ${kBorderCatalog.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Live preview ────────────────────────────────────────────
              SliverToBoxAdapter(
                child: _LivePreview(profile: profile),
              ),

              // ── Birthday borders ────────────────────────────────────────
              SliverToBoxAdapter(
                child: _SectionHeader(
                  emoji: '🎂',
                  title: 'Birthday Borders',
                  subtitle: isBday
                      ? "It's your birthday! These are free today!"
                      : profile.birthday.isEmpty
                          ? 'Set birthday in Settings to unlock'
                          : 'Unlocks on your birthday',
                  badgeColor: const Color(0xFFEC4899),
                ),
              ),
              _BorderGrid(
                borders: bdayBorders,
                isUnlocked: isUnlocked,
                profile: profile,
                ref: ref,
                context: context,
              ),

              // ── Coin borders ────────────────────────────────────────────
              SliverToBoxAdapter(
                child: _SectionHeader(
                  emoji: '🪙',
                  title: 'Coin Borders',
                  subtitle: 'Earned from the Coin Shop',
                  badgeColor: const Color(0xFFFBBF24),
                ),
              ),
              _BorderGrid(
                borders: coinBorders,
                isUnlocked: isUnlocked,
                profile: profile,
                ref: ref,
                context: context,
              ),

              // ── Premium borders ─────────────────────────────────────────
              SliverToBoxAdapter(
                child: _SectionHeader(
                  emoji: '💎',
                  title: 'Premium Borders',
                  subtitle: 'From Premium Packs in the Shop',
                  badgeColor: const Color(0xFF7C3AED),
                ),
              ),
              _BorderGrid(
                borders: iapBorders,
                isUnlocked: isUnlocked,
                profile: profile,
                ref: ref,
                context: context,
              ),

              // ── Get more button ─────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                  child: ElevatedButton.icon(
                    onPressed: () => context.push(AppRoutes.shop),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFA855F7),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: Image.asset('assets/images/icons/shop-icon.png',
                        width: 22, height: 22),
                    label: const Text(
                      'Get More Borders',
                      style: TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Live avatar preview ───────────────────────────────────────────────────────

class _LivePreview extends StatelessWidget {
  const _LivePreview({required this.profile});
  final dynamic profile;

  @override
  Widget build(BuildContext context) {
    final hasEquipped = (profile.equippedBorderId as String).isNotEmpty;
    final border = hasEquipped ? borderById(profile.equippedBorderId) : null;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          const Text(
            'Preview',
            style: TextStyle(
                color: Colors.white54,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2),
          ),
          const SizedBox(height: 16),
          AvatarWithBorder(
            size: 110,
            avatarUrl: profile.avatarUrl,
            emoji: resolveAvatar(profile),
            nickname: profile.nickname,
            equippedBorderId: profile.equippedBorderId,
            bgColor: const Color(0xFFA855F7),
          ),
          const SizedBox(height: 12),
          Text(
            hasEquipped ? border?.name ?? '' : 'No border equipped',
            style: TextStyle(
              color: hasEquipped ? Colors.white : Colors.white38,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          if (hasEquipped)
            TextButton(
              onPressed: () {},
              // Equip empty to remove — handled via onTap in grid
              child: const Text('Tap your border below to remove',
                  style: TextStyle(color: Colors.white38, fontSize: 11)),
            ),
        ],
      ),
    );
  }
}

// ── Border grid sliver ────────────────────────────────────────────────────────

class _BorderGrid extends SliverToBoxAdapter {
  _BorderGrid({
    required List<BorderDef> borders,
    required bool Function(BorderDef) isUnlocked,
    required dynamic profile,
    required WidgetRef ref,
    required BuildContext context,
  }) : super(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: borders.length,
              itemBuilder: (_, i) {
                final b = borders[i];
                final owned = isUnlocked(b);
                final equipped =
                    (profile.equippedBorderId as String) == b.id;
                return _CollectionCard(
                  border: b,
                  owned: owned,
                  equipped: equipped,
                  onTap: () {
                    if (!owned) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(b.isBirthday
                            ? 'Available on your birthday! 🎂'
                            : 'Visit the Shop to unlock this border!'),
                        backgroundColor: const Color(0xFF7C3AED),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        duration: const Duration(seconds: 2),
                      ));
                      return;
                    }
                    ref
                        .read(profileProvider.notifier)
                        .equipBorder(equipped ? '' : b.id);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(equipped
                          ? 'Border removed!'
                          : '${b.name} equipped! ✨'),
                      backgroundColor: const Color(0xFF7C3AED),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      duration: const Duration(seconds: 2),
                    ));
                  },
                );
              },
            ),
          ),
        );
}

// ── Collection card ───────────────────────────────────────────────────────────

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({
    required this.border,
    required this.owned,
    required this.equipped,
    required this.onTap,
  });

  final BorderDef border;
  final bool owned;
  final bool equipped;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: equipped
              ? const LinearGradient(
                  colors: [Color(0xFFA855F7), Color(0xFF7C3AED)])
              : owned
                  ? LinearGradient(colors: [
                      const Color(0xFF10B981).withValues(alpha: 0.22),
                      const Color(0xFF059669).withValues(alpha: 0.08),
                    ])
                  : LinearGradient(colors: [
                      Colors.white.withValues(alpha: 0.06),
                      Colors.white.withValues(alpha: 0.03),
                    ]),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: equipped
                ? const Color(0xFFA855F7)
                : owned
                    ? const Color(0xFF10B981).withValues(alpha: 0.55)
                    : Colors.white.withValues(alpha: 0.1),
            width: equipped ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Opacity(
                      opacity: owned ? 1.0 : 0.30,
                      child: Image.asset(border.assetPath,
                          fit: BoxFit.contain),
                    ),
                  ),
                  if (!owned)
                    const Icon(Icons.lock_rounded,
                        color: Colors.white54, size: 36),
                  if (equipped)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('ON',
                            style: TextStyle(
                                color: Color(0xFF7C3AED),
                                fontSize: 10,
                                fontWeight: FontWeight.w900)),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 2),
              child: Text(
                border.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: owned ? Colors.white : Colors.white38,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                equipped
                    ? 'Equipped ✓'
                    : owned
                        ? 'Tap to equip'
                        : border.isBirthday
                            ? '🎂 Birthday Only'
                            : border.isCoinBuyable
                                ? '🪙 ${border.coinPrice} coins'
                                : '💎 Premium Pack',
                style: TextStyle(
                  color: equipped
                      ? Colors.white70
                      : owned
                          ? const Color(0xFF10B981)
                          : Colors.white30,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Section header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.badgeColor,
  });
  final String emoji;
  final String title;
  final String subtitle;
  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 16))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900)),
                Text(subtitle,
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
