import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/profile_provider.dart';
import '../coloring/coloring_provider.dart';
import 'parent_rewards_provider.dart';
import 'shop_models.dart';

// ignore_for_file: unused_element

class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final screenH = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Shop background ──────────────────────────────────────────────
          Image.asset(
            'assets/images/shop-bg.png',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),

          // ── Content overlay (sits on the parchment area) ─────────────────
          SafeArea(
            child: Column(
              children: [
                // Back + coin row (above the wooden sign)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                            shadows: [Shadow(blurRadius: 6)]),
                      ),
                      const Spacer(),
                      // Coin balance pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4A1A00).withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: const Color(0xFFFBBF24)
                                  .withValues(alpha: 0.7)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset('assets/images/icons/coin-icon.png',
                                width: 18, height: 18),
                            const SizedBox(width: 6),
                            Text(
                              '${profile.coins}',
                              style: const TextStyle(
                                color: Color(0xFFFBBF24),
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Spacer to push past the "SHOP" wooden sign (≈17% of screen)
                SizedBox(height: screenH * 0.10),

                // ── Tab bar (on the parchment) ────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF4A2800).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: const Color(0xFF8B5E3C)
                              .withValues(alpha: 0.4)),
                    ),
                    child: TabBar(
                      controller: _tab,
                      indicator: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      labelStyle: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 13),
                      unselectedLabelStyle: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13),
                      labelColor: Colors.white,
                      unselectedLabelColor: const Color(0xFF4A2800),
                      tabs: const [
                        Tab(text: '🪙  Shop'),
                        Tab(text: '🎁  Rewards'),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // ── Tab views (scrollable content on parchment) ───────────
                Expanded(
                  child: TabBarView(
                    controller: _tab,
                    children: [
                      _CoinShopTab(profile: profile),
                      const _ParentRewardsTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Coin Shop Tab ─────────────────────────────────────────────────────────────

class _CoinShopTab extends ConsumerWidget {
  const _CoinShopTab({required this.profile});
  final dynamic profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider);
    final birthdayBorders =
        kBorderCatalog.where((b) => b.isBirthday).toList();
    final isBday = p.isBirthdayToday;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        if (birthdayBorders.isNotEmpty) ...[
          const SizedBox(height: 24),

          // ── Birthday section ──────────────────────────────────────────
          _SectionHeader(
            emoji: '🎂',
            title: 'Birthday Borders',
            subtitle: isBday
                ? "It's your birthday! Pick your free frame!"
                : p.birthday.isEmpty
                    ? 'Set birthday in Settings to unlock!'
                    : 'Available on your birthday only 🎉',
            badgeColor: const Color(0xFFEC4899),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.82,
            ),
            itemCount: birthdayBorders.length,
            itemBuilder: (ctx, i) {
              final b = birthdayBorders[i];
              final owned = isBday || p.ownedBorderIds.contains(b.id);
              return _BorderCard(
                border: b,
                owned: owned,
                equipped: p.equippedBorderId == b.id,
                locked: !owned,
                lockedLabel: 'Birthday Only',
                onTap: () => _handleBirthdayTap(ctx, ref, b, p, isBday),
              );
            },
          ),
        ],

        const SizedBox(height: 24),

        // ── Coloring pages section with paint-splash frame ──────────────
        const _ColoringPagesSectionHeader(),
        const SizedBox(height: 10),
        _ColoringShopGrid(coins: p.coins),
      ],
    );
  }

  void _handleBirthdayTap(BuildContext ctx, WidgetRef ref, BorderDef b,
      dynamic p, bool isBday) {
    if (!isBday && !p.ownedBorderIds.contains(b.id)) {
      _snack(ctx, "Available on your birthday only! 🎂");
      return;
    }
    if (!p.ownedBorderIds.contains(b.id)) {
      ref.read(profileProvider.notifier).unlockBorder(b.id);
    }
    final equipped = p.equippedBorderId == b.id;
    ref.read(profileProvider.notifier).equipBorder(equipped ? '' : b.id);
    _snack(ctx, equipped ? 'Border removed!' : '${b.name} equipped! 🎉');
  }

  void _snack(BuildContext ctx, String msg) {
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: const Color(0xFF7C3AED),
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 2),
    ));
  }
}

// ── Coin Stack visual (stacked coin images) ───────────────────────────────────

class _CoinStack extends StatelessWidget {
  const _CoinStack({required this.count});
  final int count; // 2, 3, or 4 coins

  @override
  Widget build(BuildContext context) {
    const size = 26.0;
    const overlap = 8.0;
    final totalW = size + (count - 1) * (size - overlap);
    return SizedBox(
      width: totalW,
      height: size + 4,
      child: Stack(
        children: List.generate(count, (i) {
          return Positioned(
            left: i * (size - overlap),
            top: i == 1 || i == 3 ? 4 : 0,
            child: Image.asset(
              'assets/images/icons/coin-icon.png',
              width: size,
              height: size,
            ),
          );
        }),
      ),
    );
  }
}

// ── Coin Pack Row ─────────────────────────────────────────────────────────────

class _CoinPackRow extends ConsumerWidget {
  const _CoinPackRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        itemCount: kCoinPacks.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (ctx, i) {
          final pack = kCoinPacks[i];
          final isBest = pack.tag == 'BEST VALUE';
          final isPopular = pack.tag == 'POPULAR';
          final borderColor = isBest
              ? const Color(0xFF7C3AED)
              : isPopular
                  ? const Color(0xFFF59E0B)
                  : const Color(0xFF8B5E3C);

          return GestureDetector(
            onTap: () => _handleBuy(ctx, ref, pack),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 100,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isBest
                          ? [const Color(0xFF4C1D95), const Color(0xFF3B1085)]
                          : [const Color(0xFF3B2000), const Color(0xFF281500)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: borderColor,
                        width: isBest ? 2 : 1.5),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Stacked coin image — bigger = more value
                      _CoinStack(count: isBest ? 4 : isPopular ? 3 : 2),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset('assets/images/icons/coin-icon.png',
                              width: 14, height: 14),
                          const SizedBox(width: 3),
                          Text(
                            _formatCoins(pack.coins),
                            style: const TextStyle(
                              color: Color(0xFFFBBF24),
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isBest
                              ? const Color(0xFF7C3AED)
                              : const Color(0xFF6B3A00),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          pack.priceLabel,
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
                // Tag badge
                if (pack.tag != null)
                  Positioned(
                    top: -8,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isBest
                              ? const Color(0xFF7C3AED)
                              : const Color(0xFFF59E0B),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          pack.tag!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatCoins(int n) =>
      n >= 1000 ? '${(n / 1000).toStringAsFixed(n % 1000 == 0 ? 0 : 1)}K' : '$n';

  void _handleBuy(BuildContext ctx, WidgetRef ref, CoinPackDef pack) {
    showDialog(
      context: ctx,
      builder: (_) => _CoinPackDialog(pack: pack),
    );
  }
}

// ── Coin Pack Dialog ──────────────────────────────────────────────────────────

class _CoinPackDialog extends ConsumerWidget {
  const _CoinPackDialog({required this.pack});
  final CoinPackDef pack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBest = pack.tag == 'BEST VALUE';
    final accentColor =
        isBest ? const Color(0xFF7C3AED) : const Color(0xFFF59E0B);

    return AlertDialog(
      backgroundColor: const Color(0xFF2D1A00),
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(pack.emoji, style: const TextStyle(fontSize: 52)),
          const SizedBox(height: 4),
          Text('${pack.label} Pack',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/images/icons/coin-icon.png',
                  width: 22, height: 22),
              const SizedBox(width: 6),
              Text(
                '${pack.coins} coins',
                style: TextStyle(
                    color: accentColor,
                    fontSize: 26,
                    fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(pack.priceLabel,
              style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 15,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Ask a parent or guardian to purchase this for you! 🙏',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 14),
          // DEV button — remove before release
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: accentColor),
              foregroundColor: accentColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.of(context).pop();
              ref
                  .read(profileProvider.notifier)
                  .addXpAndCoins(0, pack.coins);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(
                    '+${pack.coins} coins added! ${pack.emoji}'),
                backgroundColor: accentColor,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ));
            },
            child: const Text('[DEV] Add Coins',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Maybe Later',
              style: TextStyle(color: Colors.white54)),
        ),
      ],
    );
  }
}

// ── Coloring Pages Section Header (paint-splash frame) ────────────────────────

class _ColoringPagesSectionHeader extends StatelessWidget {
  const _ColoringPagesSectionHeader();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 72,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Paint-splash background
            Image.asset(
              'assets/images/shop-container-bg.jpg',
              fit: BoxFit.cover,
            ),
            // Dark overlay for readability
            Container(
              color: Colors.black.withValues(alpha: 0.18),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text('🎨',
                          style: TextStyle(fontSize: 22)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Coloring Pages',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              shadows: [
                                Shadow(
                                    color: Colors.black54, blurRadius: 4)
                              ]),
                        ),
                        Text(
                          'Unlock fun pages with your coins!',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              shadows: [
                                Shadow(
                                    color: Colors.black54, blurRadius: 3)
                              ]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Coloring Shop Grid ────────────────────────────────────────────────────────

class _ColoringShopGrid extends ConsumerWidget {
  const _ColoringShopGrid({required this.coins});
  final int coins;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unlocked = ref.watch(coloringUnlockProvider);
    final coinPages =
        kColoringCatalog.where((p) => p.isCoinPage).toList();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.82,
      ),
      itemCount: coinPages.length,
      itemBuilder: (ctx, i) {
        final page = coinPages[i];
        final owned = unlocked.contains(page.id);
        final canAfford = coins >= page.coinPrice;
        return _ColoringCard(
          page: page,
          owned: owned,
          canAfford: canAfford,
          onTap: () {
            if (owned) {
              _snack(ctx, '${page.emoji} ${page.label} already unlocked!');
              return;
            }
            if (!canAfford) {
              _snack(ctx, 'Not enough coins! Keep learning 🪙');
              return;
            }
            _showBuyDialog(ctx, ref, page);
          },
        );
      },
    );
  }

  void _showBuyDialog(
      BuildContext ctx, WidgetRef ref, ColoringPageDef page) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF2D1A00),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Unlock ${page.label}?',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(page.assetPath,
                  width: 110, height: 110, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(page.emoji,
                          style: const TextStyle(fontSize: 42)),
                    ),
                  )),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/images/icons/coin-icon.png',
                    width: 20, height: 20),
                const SizedBox(width: 6),
                Text('${page.coinPrice} coins',
                    style: const TextStyle(
                        color: Color(0xFFFBBF24),
                        fontWeight: FontWeight.w800,
                        fontSize: 16)),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              final ok = ref
                  .read(coloringUnlockProvider.notifier)
                  .purchase(page.id, page.coinPrice);
              if (ok) {
                _snack(ctx, '${page.emoji} ${page.label} unlocked! 🎨');
              } else {
                _snack(ctx, 'Not enough coins!');
              }
            },
            child: const Text('Buy!',
                style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  void _snack(BuildContext ctx, String msg) {
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: const Color(0xFF7C3AED),
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 2),
    ));
  }
}

// ── Coloring Card ─────────────────────────────────────────────────────────────

class _ColoringCard extends StatelessWidget {
  const _ColoringCard({
    required this.page,
    required this.owned,
    required this.canAfford,
    required this.onTap,
  });

  final ColoringPageDef page;
  final bool owned;
  final bool canAfford;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Paint-splash frame fills the card exactly (BoxFit.fill shows
            // the full rainbow border + white center from the image itself)
            Image.asset(
              'assets/images/shop-container-bg.jpg',
              fit: BoxFit.fill,
            ),

            // Owned green tint
            if (owned)
              Container(color: const Color(0xFF10B981).withValues(alpha: 0.10)),

            // Centered content column
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Thumbnail
                Stack(
                  alignment: Alignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: ColorFiltered(
                        colorFilter: owned
                            ? const ColorFilter.mode(
                                Colors.transparent, BlendMode.multiply)
                            : ColorFilter.mode(
                                Colors.black.withValues(alpha: 0.20),
                                BlendMode.darken),
                        child: Image.asset(
                          page.assetPath,
                          width: 86,
                          height: 86,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 86,
                            height: 86,
                            decoration: BoxDecoration(
                              color: Colors.grey.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Text(page.emoji,
                                  style: const TextStyle(fontSize: 38)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (!owned)
                      Container(
                        width: 86,
                        height: 86,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.lock_rounded,
                            color: Colors.white, size: 28),
                      ),
                    if (owned)
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check_rounded,
                              color: Colors.white, size: 10),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    '${page.emoji} ${page.label}',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Color(0xFF2D1A00),
                        fontSize: 11,
                        fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 5),
                if (owned)
                  const Text('Unlocked 🎨',
                      style: TextStyle(
                          color: Color(0xFF059669),
                          fontSize: 10,
                          fontWeight: FontWeight.w700))
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: canAfford
                          ? const Color(0xFFFBBF24)
                          : Colors.black.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset('assets/images/icons/coin-icon.png',
                            width: 12, height: 12),
                        const SizedBox(width: 3),
                        Text(
                          '${page.coinPrice}',
                          style: TextStyle(
                            color: canAfford
                                ? const Color(0xFF4A1A00)
                                : Colors.white60,
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),

            // Outer border ring drawn on top
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: owned
                        ? const Color(0xFF10B981).withValues(alpha: 0.8)
                        : Colors.transparent,
                    width: 2.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Premium Tab ───────────────────────────────────────────────────────────────

class _PremiumTab extends ConsumerWidget {
  const _PremiumTab({required this.profile});
  final dynamic profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unlocked = ref.watch(coloringUnlockProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        // Ask-a-parent notice
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF2D1A00),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFBBF24).withValues(alpha: 0.35)),
          ),
          child: const Row(
            children: [
              Text('🔒', style: TextStyle(fontSize: 22)),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ask a Parent!',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 14)),
                    SizedBox(height: 2),
                    Text(
                      'These packs need a parent to purchase. 3 coloring pages per pack!',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Coloring packs
        for (final pack in kColoringPacks) ...[
          _ColoringPackCard(pack: pack, unlocked: unlocked),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

// ── Coloring Pack Card ────────────────────────────────────────────────────────

class _ColoringPackCard extends ConsumerWidget {
  const _ColoringPackCard({required this.pack, required this.unlocked});
  final ColoringPackDef pack;
  final Set<String> unlocked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pages = pack.pageIds
        .map((id) => coloringPageById(id))
        .whereType<ColoringPageDef>()
        .toList();
    final allOwned = pages.every((p) => unlocked.contains(p.id));

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(pack.color, const Color(0xFF1A0A00), 0.35)!,
            Color.lerp(pack.color, const Color(0xFF0D0500), 0.55)!,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pack.color.withValues(alpha: 0.80), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Text(pack.emoji, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pack.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900)),
                      Text(
                        '${pages.length} coloring pages',
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () =>
                      _handlePurchase(context, ref, pages, allOwned),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      gradient: allOwned
                          ? null
                          : LinearGradient(colors: [
                              pack.color,
                              pack.color.withValues(alpha: 0.7)
                            ]),
                      color: allOwned
                          ? Colors.white.withValues(alpha: 0.15)
                          : null,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      allOwned ? '✓ Owned' : pack.priceLabel,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Page preview strip ────────────────────────────────────────
          SizedBox(
            height: 90,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
              itemCount: pages.length,
              itemBuilder: (ctx, i) {
                final page = pages[i];
                final owned = unlocked.contains(page.id);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: ColorFiltered(
                          colorFilter: owned
                              ? const ColorFilter.mode(
                                  Colors.transparent, BlendMode.multiply)
                              : ColorFilter.mode(
                                  Colors.black.withValues(alpha: 0.3),
                                  BlendMode.darken),
                          child: Image.asset(
                            page.assetPath,
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: pack.color.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(page.emoji,
                                    style: const TextStyle(fontSize: 28)),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (owned)
                        Positioned(
                          bottom: 2,
                          right: 2,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                                color: pack.color, shape: BoxShape.circle),
                            child: const Icon(Icons.check_rounded,
                                size: 10, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _handlePurchase(BuildContext ctx, WidgetRef ref,
      List<ColoringPageDef> pages, bool allOwned) {
    if (allOwned) {
      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
        content: Text('You already own all pages in this pack! 🎨'),
        backgroundColor: Color(0xFF7C3AED),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    showDialog(
      context: ctx,
      builder: (_) => _ColoringPackDialog(pack: pack, pages: pages),
    );
  }
}

// ── Coloring Pack Dialog ──────────────────────────────────────────────────────

class _ColoringPackDialog extends ConsumerWidget {
  const _ColoringPackDialog({required this.pack, required this.pages});
  final ColoringPackDef pack;
  final List<ColoringPageDef> pages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AlertDialog(
      backgroundColor: const Color(0xFF2D1A00),
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(pack.emoji, style: const TextStyle(fontSize: 44)),
          const SizedBox(height: 6),
          Text(pack.name,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(pack.priceLabel,
              style: TextStyle(
                  color: pack.color,
                  fontSize: 28,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          // Page emoji preview row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: pages
                .map((p) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(p.emoji,
                          style: const TextStyle(fontSize: 24)),
                    ))
                .toList(),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Ask a parent or guardian to purchase this pack for you! 🙏',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 14),
          // DEV unlock button — remove before release
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: pack.color),
              foregroundColor: pack.color,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.of(context).pop();
              ref
                  .read(coloringUnlockProvider.notifier)
                  .devUnlockPack(pack);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content:
                    Text('${pack.name} unlocked! ${pack.emoji}'),
                backgroundColor: pack.color,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ));
            },
            child: const Text('[DEV] Unlock Pack',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Maybe Later',
              style: TextStyle(color: Colors.white54)),
        ),
      ],
    );
  }
}

// ── Pack Card (avatar border packs — kept for future use) ────────────────────

class _PackCard extends ConsumerWidget {
  const _PackCard({required this.pack, required this.profile});
  final IapPack pack;
  final dynamic profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider);
    final packBorders =
        kBorderCatalog.where((b) => b.iapPackId == pack.id).toList();
    final allOwned =
        packBorders.every((b) => p.ownedBorderIds.contains(b.id));

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(pack.color, const Color(0xFF1A0A00), 0.35)!,
            Color.lerp(pack.color, const Color(0xFF0D0500), 0.55)!,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pack.color.withValues(alpha: 0.80), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Text(pack.emoji,
                    style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pack.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900)),
                      Row(children: [
                        Image.asset('assets/images/icons/coin-icon.png',
                            width: 13, height: 13),
                        const SizedBox(width: 4),
                        Text('+${pack.bonusCoins} bonus coins',
                            style: const TextStyle(
                                color: Color(0xFFFBBF24),
                                fontSize: 11,
                                fontWeight: FontWeight.w700)),
                      ]),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () =>
                      _handlePurchase(context, ref, p, packBorders),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      gradient: allOwned
                          ? null
                          : LinearGradient(
                              colors: [pack.color, pack.color.withValues(alpha: 0.7)]),
                      color: allOwned
                          ? Colors.white.withValues(alpha: 0.15)
                          : null,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      allOwned ? '✓ Owned' : pack.priceLabel,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Border preview strip
          SizedBox(
            height: 76,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              itemCount: packBorders.length,
              itemBuilder: (ctx, i) {
                final b = packBorders[i];
                final owned = p.ownedBorderIds.contains(b.id);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: owned
                                ? pack.color
                                : Colors.white.withValues(alpha: 0.15),
                            width: owned ? 2 : 1,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Image.asset(b.assetPath,
                              fit: BoxFit.contain),
                        ),
                      ),
                      if (owned)
                        Positioned(
                          bottom: 2,
                          right: 2,
                          child: Container(
                            width: 15,
                            height: 15,
                            decoration: BoxDecoration(
                                color: pack.color,
                                shape: BoxShape.circle),
                            child: const Icon(Icons.check_rounded,
                                size: 9, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _handlePurchase(BuildContext ctx, WidgetRef ref, dynamic p,
      List<BorderDef> packBorders) {
    final allOwned =
        packBorders.every((b) => p.ownedBorderIds.contains(b.id));
    if (allOwned) {
      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
        content: Text('You already own all borders in this pack!'),
        backgroundColor: Color(0xFF7C3AED),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    showDialog(
      context: ctx,
      builder: (_) =>
          _AskParentDialog(pack: pack, packBorders: packBorders),
    );
  }
}

// ── Ask Parent Dialog ─────────────────────────────────────────────────────────

class _AskParentDialog extends ConsumerWidget {
  const _AskParentDialog(
      {required this.pack, required this.packBorders});
  final IapPack pack;
  final List<BorderDef> packBorders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AlertDialog(
      backgroundColor: const Color(0xFF2D1A00),
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🔒', style: TextStyle(fontSize: 44)),
          const SizedBox(height: 6),
          Text(pack.name,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(pack.priceLabel,
              style: TextStyle(
                  color: pack.color,
                  fontSize: 28,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Image.asset('assets/images/icons/coin-icon.png',
                width: 15, height: 15),
            const SizedBox(width: 4),
            Text('+${pack.bonusCoins} bonus coins!',
                style: const TextStyle(
                    color: Color(0xFFFBBF24),
                    fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Ask a parent or guardian to purchase this pack for you! 🙏',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 14),
          // DEV unlock — remove before release
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: pack.color),
              foregroundColor: pack.color,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.of(context).pop();
              final n = ref.read(profileProvider.notifier);
              for (final b in packBorders) {
                n.unlockBorder(b.id);
              }
              n.addXpAndCoins(0, pack.bonusCoins);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(
                    '${pack.name} unlocked! +${pack.bonusCoins} coins!'),
                backgroundColor: pack.color,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ));
            },
            child: const Text('[DEV] Unlock Pack',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Maybe Later',
              style: TextStyle(color: Colors.white54)),
        ),
      ],
    );
  }
}

// ── Border Card ───────────────────────────────────────────────────────────────

class _BorderCard extends StatelessWidget {
  const _BorderCard({
    required this.border,
    required this.owned,
    required this.equipped,
    required this.locked,
    required this.onTap,
    this.lockedLabel,
    this.priceWidget,
  });

  final BorderDef border;
  final bool owned;
  final bool equipped;
  final bool locked;
  final VoidCallback onTap;
  final String? lockedLabel;
  final Widget? priceWidget;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: equipped
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFA855F7), Color(0xFF7C3AED)])
              : owned
                  ? LinearGradient(colors: [
                      const Color(0xFF10B981).withValues(alpha: 0.25),
                      const Color(0xFF059669).withValues(alpha: 0.1),
                    ])
                  : LinearGradient(colors: [
                      const Color(0xFF4A2800).withValues(alpha: 0.18),
                      const Color(0xFF4A2800).withValues(alpha: 0.08),
                    ]),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: equipped
                ? const Color(0xFFA855F7)
                : owned
                    ? const Color(0xFF10B981).withValues(alpha: 0.6)
                    : const Color(0xFF8B5E3C).withValues(alpha: 0.35),
            width: equipped ? 2.5 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 100,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(border.assetPath,
                      width: 88, height: 88, fit: BoxFit.contain),
                  if (locked)
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.52),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.lock_rounded,
                          color: Colors.white54, size: 30),
                    ),
                  if (equipped)
                    Positioned(
                      top: 2,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: const Text('ON',
                            style: TextStyle(
                              color: Color(0xFF7C3AED),
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                            )),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                border.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 3),
            if (equipped)
              const Text('Equipped',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w600))
            else if (owned)
              const Text('Tap to equip',
                  style: TextStyle(
                      color: Color(0xFF10B981),
                      fontSize: 10,
                      fontWeight: FontWeight.w600))
            else if (locked && lockedLabel != null)
              Text(lockedLabel!,
                  style: const TextStyle(
                      color: Color(0xFFEC4899),
                      fontSize: 10,
                      fontWeight: FontWeight.w600))
            else if (priceWidget != null)
              priceWidget!,
          ],
        ),
      ),
    );
  }
}

// ── Parent Rewards Tab ────────────────────────────────────────────────────────

class _ParentRewardsTab extends ConsumerWidget {
  const _ParentRewardsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parentIdAsync = ref.watch(childParentIdProvider);
    final rewardsAsync  = ref.watch(parentRewardsForChildProvider);
    final statusesAsync = ref.watch(myRewardRequestsProvider);
    final profile       = ref.watch(profileProvider);

    return parentIdAsync.when(
      loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF7C3AED))),
      error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.white54))),
      data: (parentId) {
        if (parentId == null) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('🔗', style: TextStyle(fontSize: 48)),
                  SizedBox(height: 12),
                  Text(
                    'No Parent Linked',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Ask your parent to share their invite code,\nthen enter it in Settings → Link to Parent.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                ],
              ),
            ),
          );
        }

        return rewardsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF7C3AED))),
          error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.white54))),
          data: (rewards) {
            if (rewards.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('🎁', style: TextStyle(fontSize: 48)),
                      SizedBox(height: 12),
                      Text(
                        'No Rewards Yet',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Your parent hasn\'t posted any rewards yet.\nCheck back later!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white54, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              );
            }

            final statuses = statusesAsync.value ?? {};

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                // Header notice
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1040),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF7C3AED).withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Image.asset('assets/images/icons/coin-icon.png', width: 20, height: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'You have ${profile.coins} coins · Request a reward from your parent!',
                          style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final reward in rewards)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ParentRewardCard(
                      reward: reward,
                      parentId: parentId,
                      myCoins: profile.coins,
                      status: statuses[reward.id],
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

// ── Parent Reward Card ────────────────────────────────────────────────────────

class _ParentRewardCard extends ConsumerStatefulWidget {
  const _ParentRewardCard({
    required this.reward,
    required this.parentId,
    required this.myCoins,
    required this.status,
  });
  final ChildParentReward reward;
  final String parentId;
  final int myCoins;
  final RewardRequestStatus? status;

  @override
  ConsumerState<_ParentRewardCard> createState() => _ParentRewardCardState();
}

class _ParentRewardCardState extends ConsumerState<_ParentRewardCard> {
  bool _loading = false;

  Future<void> _request() async {
    if (_loading) return;
    setState(() => _loading = true);
    final err = await ref
        .read(rewardRequestActionsProvider)
        .requestReward(widget.reward, widget.parentId);
    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Error: $err'),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Request sent! 🎁 Wait for your parent to approve.'),
        backgroundColor: const Color(0xFF7C3AED),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final status   = widget.status;
    final canAfford = widget.myCoins >= widget.reward.coinPrice;
    final isPending  = status?.isPending  ?? false;
    final isApproved = status?.isApproved ?? false;
    final isDenied   = status?.isDenied   ?? false;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E1040), Color(0xFF110826)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isApproved
              ? const Color(0xFF10B981).withValues(alpha: 0.7)
              : isPending
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.5)
                  : const Color(0xFF7C3AED).withValues(alpha: 0.35),
          width: isApproved ? 1.8 : 1.2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Row(
          children: [
            // Emoji bubble
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(widget.reward.emoji, style: const TextStyle(fontSize: 30)),
              ),
            ),
            const SizedBox(width: 12),

            // Name + description + price
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.reward.name,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                  if (widget.reward.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      widget.reward.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Image.asset('assets/images/icons/coin-icon.png', width: 14, height: 14),
                      const SizedBox(width: 4),
                      Text(
                        '${widget.reward.coinPrice} coins',
                        style: TextStyle(
                          color: canAfford ? const Color(0xFFFBBF24) : Colors.white38,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Action button / status chip
            if (isApproved)
              _StatusChip(label: '✓ Approved', color: const Color(0xFF10B981))
            else if (isPending)
              _StatusChip(label: '⏳ Pending', color: const Color(0xFFF59E0B))
            else if (_loading)
              const SizedBox(
                width: 36,
                height: 36,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Color(0xFF7C3AED),
                ),
              )
            else
              Column(
                children: [
                  ElevatedButton(
                    onPressed: canAfford ? _request : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      disabledBackgroundColor: Colors.white12,
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.white38,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(isDenied ? 'Try Again' : 'Request',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  ),
                  if (!canAfford) ...[
                    const SizedBox(height: 3),
                    const Text('Need more', style: TextStyle(color: Colors.white38, fontSize: 9)),
                    const Text('coins', style: TextStyle(color: Colors.white38, fontSize: 9)),
                  ],
                  if (isDenied) ...[
                    const SizedBox(height: 3),
                    const Text('Denied', style: TextStyle(color: Color(0xFFEF4444), fontSize: 10, fontWeight: FontWeight.w700)),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12),
      ),
    );
  }
}

// ── Section Header ────────────────────────────────────────────────────────────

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
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 17))),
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
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}
