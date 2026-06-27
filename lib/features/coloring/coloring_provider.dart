import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/profile_provider.dart';
import '../../shared/services/local_store.dart';

// ── Coloring page definition ──────────────────────────────────────────────────

class ColoringPageDef {
  const ColoringPageDef({
    required this.id,
    required this.label,
    required this.emoji,
    this.coinPrice = 0,
    this.iapPackId,
    this.ext = 'jpg',
  });

  final String id;
  final String label;
  final String emoji;
  final int coinPrice;
  final String? iapPackId; // non-null → belongs to an IAP pack (not coin-buyable)
  final String ext;        // file extension

  bool get isFree      => coinPrice == 0 && iapPackId == null;
  bool get isCoinPage  => coinPrice > 0 && iapPackId == null;
  bool get isIapPage   => iapPackId != null;

  String get assetPath => 'assets/images/coloring/$id.$ext';
}

// ── IAP coloring pack definition ──────────────────────────────────────────────

class ColoringPackDef {
  const ColoringPackDef({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
    required this.pageIds,
    this.price = 2.99,
  });

  final String id;
  final String name;
  final String emoji;
  final Color color;
  final List<String> pageIds; // exactly 3 pages per pack
  final double price;

  String get priceLabel => '\$${price.toStringAsFixed(2)}';
}

// ── Catalog ───────────────────────────────────────────────────────────────────
// Free (1–7) → always unlocked
// Coin (8–29) → buy with coins, min 499
// IAP (30+)  → belongs to a paid pack
// ─────────────────────────────────────────────────────────────────────────────

const kColoringCatalog = <ColoringPageDef>[
  // ── FREE (1–7) ────────────────────────────────────────────────────────────
  ColoringPageDef(id: 'dino',      label: 'Dino',       emoji: '🦕'),
  ColoringPageDef(id: 'bear',      label: 'Bear',       emoji: '🐻'),
  ColoringPageDef(id: 'bunny',     label: 'Bunny',      emoji: '🐰'),
  ColoringPageDef(id: 'turtle',    label: 'Turtle',     emoji: '🐢'),
  ColoringPageDef(id: 'bee',       label: 'Bee',        emoji: '🐝'),
  ColoringPageDef(id: 'ladybug',   label: 'Ladybug',    emoji: '🐞'),
  ColoringPageDef(id: 'princess',  label: 'Princess',   emoji: '👸'),

  // ── COIN — Tier 1 (499) simple, few lines ─────────────────────────────────
  ColoringPageDef(id: 'sun',        label: 'Sun',        emoji: '☀️',  coinPrice: 499),
  ColoringPageDef(id: 'flower',     label: 'Flower',     emoji: '🌸',  coinPrice: 499),
  ColoringPageDef(id: 'icecream',   label: 'Ice Cream',  emoji: '🍦',  coinPrice: 499),
  ColoringPageDef(id: 'cupcake',    label: 'Cupcake',    emoji: '🧁',  coinPrice: 499),
  ColoringPageDef(id: 'ant',        label: 'Ant',        emoji: '🐜',  coinPrice: 499),
  ColoringPageDef(id: 'crab',       label: 'Crab',       emoji: '🦀',  coinPrice: 499),
  ColoringPageDef(id: 'goldfish',   label: 'Goldfish',   emoji: '🐟',  coinPrice: 499),
  ColoringPageDef(id: 'brontosaurus', label: 'Brontosaurus', emoji: '🦕', coinPrice: 499),
  ColoringPageDef(id: 'crocodile',  label: 'Crocodile',  emoji: '🐊',  coinPrice: 499),
  ColoringPageDef(id: 'hedgehog',   label: 'Hedgehog',   emoji: '🦔',  coinPrice: 499),
  ColoringPageDef(id: 'monkey',     label: 'Monkey',     emoji: '🐒',  coinPrice: 499),
  ColoringPageDef(id: 'racoon',     label: 'Raccoon',    emoji: '🦝',  coinPrice: 499),
  ColoringPageDef(id: 'zeebra',     label: 'Zebra',      emoji: '🦓',  coinPrice: 499),
  ColoringPageDef(id: 'vegetables', label: 'Vegetables', emoji: '🥦',  coinPrice: 499, ext: 'png'),

  // ── COIN — Tier 2 (599) medium detail ─────────────────────────────────────
  ColoringPageDef(id: 'tree',      label: 'Tree',        emoji: '🌳',  coinPrice: 599),
  ColoringPageDef(id: 'rainbow',   label: 'Rainbow',     emoji: '🌈',  coinPrice: 599),
  ColoringPageDef(id: 'dolphin',   label: 'Dolphin',     emoji: '🐬',  coinPrice: 599),
  ColoringPageDef(id: 'dolphins',  label: 'Dolphins',    emoji: '🐬',  coinPrice: 599),
  ColoringPageDef(id: 'tiger',     label: 'Tiger',       emoji: '🐯',  coinPrice: 599),
  ColoringPageDef(id: 'truck',     label: 'Monster Truck', emoji: '🚛', coinPrice: 599),

  // ── COIN — Tier 3 (699) detailed / beautiful ──────────────────────────────
  ColoringPageDef(id: 'lion',       label: 'Lion',       emoji: '🦁',  coinPrice: 699),
  ColoringPageDef(id: 'flamingo',   label: 'Flamingo',   emoji: '🦩',  coinPrice: 699),
  ColoringPageDef(id: 'kalaw',      label: 'Kalaw Bird', emoji: '🦜',  coinPrice: 699),
  ColoringPageDef(id: 'dragontruck', label: 'Dragon Truck', emoji: '🐉', coinPrice: 699),
  ColoringPageDef(id: 'peacock',    label: 'Peacock',    emoji: '🦚',  coinPrice: 699),

  // ── COIN — Tier 4 (799) intricate / most impressive ──────────────────────
  ColoringPageDef(id: 'unicorn',    label: 'Unicorn',    emoji: '🦄',  coinPrice: 799),
  ColoringPageDef(id: 'spiderman',  label: 'Spiderman',  emoji: '🕷️', coinPrice: 799),
  ColoringPageDef(id: 'mermaid',    label: 'Mermaid',    emoji: '🧜',  coinPrice: 799),

  // ── IAP — Pack 1: Frozen ──────────────────────────────────────────────────
  ColoringPageDef(id: 'elsa',      label: 'Elsa',        emoji: '❄️',  iapPackId: 'pack_frozen',  ext: 'png'),
  ColoringPageDef(id: 'anna',      label: 'Anna',        emoji: '🧣',  iapPackId: 'pack_frozen'),
  ColoringPageDef(id: 'snowhite',  label: 'Snow White',  emoji: '🍎',  iapPackId: 'pack_frozen'),

  // ── IAP — Pack 2: Disney Classics ────────────────────────────────────────
  ColoringPageDef(id: 'pinochio',  label: 'Pinocchio',   emoji: '🎭',  iapPackId: 'pack_disney'),
  ColoringPageDef(id: 'queensofy', label: 'Princess Sofia', emoji: '👑', iapPackId: 'pack_disney', ext: 'png'),
  ColoringPageDef(id: 'pumbaa',    label: 'Pumbaa',      emoji: '🐗',  iapPackId: 'pack_disney'),

  // ── IAP — Pack 3: Super Heroes ────────────────────────────────────────────
  ColoringPageDef(id: 'captainamerica', label: 'Captain America', emoji: '🛡️', iapPackId: 'pack_heroes'),
  ColoringPageDef(id: 'marvelspiderman', label: 'Marvel Spiderman', emoji: '🕸️', iapPackId: 'pack_heroes'),
  ColoringPageDef(id: 'bumblebee', label: 'Bumblebee',   emoji: '🤖',  iapPackId: 'pack_heroes'),
  ColoringPageDef(id: 'optimusprime', label: 'Optimus Prime', emoji: '🚗', iapPackId: 'pack_heroes'),

  // ── IAP — Pack 4: Bikini Bottom ───────────────────────────────────────────
  ColoringPageDef(id: 'spongebob', label: 'SpongeBob',   emoji: '🧽',  iapPackId: 'pack_bikini'),
  ColoringPageDef(id: 'patrick',   label: 'Patrick',     emoji: '⭐',  iapPackId: 'pack_bikini',  ext: 'png'),
  ColoringPageDef(id: 'squidward', label: 'Squidward',   emoji: '🎵',  iapPackId: 'pack_bikini'),

  // ── IAP — Pack 5: Anime Pals ──────────────────────────────────────────────
  ColoringPageDef(id: 'pikachu',   label: 'Pikachu',     emoji: '⚡',  iapPackId: 'pack_anime'),
  ColoringPageDef(id: 'doremon',   label: 'Doraemon',    emoji: '🤖',  iapPackId: 'pack_anime'),
  ColoringPageDef(id: 'yoshi',     label: 'Yoshi',       emoji: '🦎',  iapPackId: 'pack_anime'),

  // ── IAP — Pack 6: Fun Crew ────────────────────────────────────────────────
  ColoringPageDef(id: 'hellokitty',    label: 'Hello Kitty',    emoji: '🎀',  iapPackId: 'pack_fun', ext: 'png'),
  ColoringPageDef(id: 'powerpufgirls', label: 'PowerPuff Girls', emoji: '💥', iapPackId: 'pack_fun', ext: 'png'),
  ColoringPageDef(id: 'mrbean',        label: 'Mr. Bean',       emoji: '🧸',  iapPackId: 'pack_fun'),

  // ── IAP — Pack 7: Fairy Tale Homes ───────────────────────────────────────
  ColoringPageDef(id: 'fairyhouse',    label: 'Fairy House',    emoji: '🏡',  iapPackId: 'pack_fairy'),
  ColoringPageDef(id: 'mushroomhouse', label: 'Mushroom House', emoji: '🍄',  iapPackId: 'pack_fairy'),
  ColoringPageDef(id: 'lemonhouse',    label: 'Lemon House',    emoji: '🍋',  iapPackId: 'pack_fairy'),
];

// ── IAP pack catalog ──────────────────────────────────────────────────────────

const kColoringPacks = <ColoringPackDef>[
  ColoringPackDef(
    id: 'pack_frozen',
    name: 'Frozen Adventure',
    emoji: '❄️',
    color: Color(0xFF60A5FA),
    pageIds: ['elsa', 'anna', 'snowhite'],
  ),
  ColoringPackDef(
    id: 'pack_disney',
    name: 'Disney Classics',
    emoji: '✨',
    color: Color(0xFFF59E0B),
    pageIds: ['pinochio', 'queensofy', 'pumbaa'],
  ),
  ColoringPackDef(
    id: 'pack_heroes',
    name: 'Super Heroes',
    emoji: '🛡️',
    color: Color(0xFFEF4444),
    pageIds: ['captainamerica', 'marvelspiderman', 'bumblebee', 'optimusprime'],
    price: 3.99, // 4 pages — slightly higher
  ),
  ColoringPackDef(
    id: 'pack_bikini',
    name: 'Bikini Bottom',
    emoji: '🧽',
    color: Color(0xFFFBBF24),
    pageIds: ['spongebob', 'patrick', 'squidward'],
  ),
  ColoringPackDef(
    id: 'pack_anime',
    name: 'Anime Pals',
    emoji: '⚡',
    color: Color(0xFF10B981),
    pageIds: ['pikachu', 'doremon', 'yoshi'],
  ),
  ColoringPackDef(
    id: 'pack_fun',
    name: 'Fun Crew',
    emoji: '🎀',
    color: Color(0xFFEC4899),
    pageIds: ['hellokitty', 'powerpufgirls', 'mrbean'],
  ),
  ColoringPackDef(
    id: 'pack_fairy',
    name: 'Fairy Tale Homes',
    emoji: '🏡',
    color: Color(0xFF8B5CF6),
    pageIds: ['fairyhouse', 'mushroomhouse', 'lemonhouse'],
  ),
];

// Quick lookups
ColoringPageDef? coloringPageById(String id) {
  try {
    return kColoringCatalog.firstWhere((p) => p.id == id);
  } catch (_) {
    return null;
  }
}

ColoringPackDef? coloringPackById(String id) {
  try {
    return kColoringPacks.firstWhere((p) => p.id == id);
  } catch (_) {
    return null;
  }
}

// ── Unlock provider ───────────────────────────────────────────────────────────

class ColoringUnlockNotifier extends Notifier<Set<String>> {
  static const _hiveKey = 'coloring_unlocks';

  @override
  Set<String> build() {
    final box = LocalStore.box(LocalStore.profileBox);
    final saved = box.get(_hiveKey) as Map?;
    final ids = <String>{};

    if (saved != null) {
      ids.addAll((saved['ids'] as List).cast<String>());
    }
    // Free pages are always unlocked regardless of saved state.
    for (final page in kColoringCatalog) {
      if (page.isFree) ids.add(page.id);
    }
    return ids;
  }

  bool isUnlocked(String id) => state.contains(id);

  /// Spends [coinPrice] coins and unlocks a single coin page.
  /// Returns false if not enough coins.
  bool purchase(String id, int coinPrice) {
    final ok = ref.read(profileProvider.notifier).spendCoins(coinPrice);
    if (!ok) return false;
    state = {...state, id};
    _persist();
    return true;
  }

  /// Unlocks all pages in [pack] — called after a successful IAP.
  void unlockPack(ColoringPackDef pack) {
    state = {...state, ...pack.pageIds};
    _persist();
  }

  /// [DEV] Unlock a pack without payment — remove before release.
  void devUnlockPack(ColoringPackDef pack) => unlockPack(pack);

  void _persist() {
    LocalStore.box(LocalStore.profileBox)
        .put(_hiveKey, {'ids': state.toList()});
  }
}

final coloringUnlockProvider =
    NotifierProvider<ColoringUnlockNotifier, Set<String>>(
        ColoringUnlockNotifier.new);
