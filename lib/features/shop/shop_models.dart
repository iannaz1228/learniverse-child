import 'package:flutter/material.dart';

// ── Coin pack definition ──────────────────────────────────────────────────────

class CoinPackDef {
  const CoinPackDef({
    required this.id,
    required this.label,
    required this.emoji,
    required this.coins,
    required this.price,
    this.tag,
  });

  final String id;
  final String label;
  final String emoji;
  final int coins;
  final double price;
  final String? tag; // e.g. "BEST VALUE", "POPULAR"

  String get priceLabel => '\$${price.toStringAsFixed(2)}';
}

const kCoinPacks = <CoinPackDef>[
  CoinPackDef(
    id: 'coins_starter',
    label: 'Starter',
    emoji: '🪙',
    coins: 500,
    price: 1.99,
  ),
  CoinPackDef(
    id: 'coins_value',
    label: 'Value',
    emoji: '💰',
    coins: 900,
    price: 2.99,
    tag: 'POPULAR',
  ),
  CoinPackDef(
    id: 'coins_power',
    label: 'Power',
    emoji: '🏆',
    coins: 2000,
    price: 4.99,
  ),
  CoinPackDef(
    id: 'coins_mega',
    label: 'Mega',
    emoji: '💎',
    coins: 5500,
    price: 9.99,
    tag: 'BEST VALUE',
  ),
];

// ── Border purchase type ──────────────────────────────────────────────────────

enum BorderPurchaseType {
  coin,     // spend in-game coins
  iap,      // real money (IAP pack)
  birthday, // free, only on child's birthday
}

// ── IAP Pack definition ───────────────────────────────────────────────────────

class IapPack {
  const IapPack({
    required this.id,
    required this.name,
    required this.emoji,
    required this.price,
    required this.bonusCoins,
    required this.borderIds,
    required this.color,
  });

  final String id;
  final String name;
  final String emoji;
  final double price;
  final int bonusCoins;
  final List<String> borderIds;
  final Color color;

  String get priceLabel => '\$${price.toStringAsFixed(2)}';
}

// Packs are empty while border assets are being replaced.
const kIapPacks = <IapPack>[];

// ── Individual border definition ──────────────────────────────────────────────

class BorderDef {
  const BorderDef({
    required this.id,
    required this.assetPath,
    required this.name,
    required this.purchaseType,
    this.coinPrice = 0,
    this.iapPackId,
    this.borderScale = 1.0,
    this.avatarViewportScale = 1.0,
    this.avatarUpShift = 0.0,
    // When true the border image renders BEHIND the avatar circle (scene-fill borders).
    this.renderBehind = false,
  });

  final String id;
  final String assetPath;
  final String name;
  final BorderPurchaseType purchaseType;
  final int coinPrice;
  final String? iapPackId;
  final double borderScale;
  final double avatarViewportScale;
  final double avatarUpShift;
  final bool renderBehind;

  bool get isCoinBuyable => purchaseType == BorderPurchaseType.coin;
  bool get isIap        => purchaseType == BorderPurchaseType.iap;
  bool get isBirthday   => purchaseType == BorderPurchaseType.birthday;

  IapPack? get pack =>
      iapPackId == null ? null : kIapPacks.firstWhere((p) => p.id == iapPackId);
}

// All border assets are being replaced. Add new BorderDef entries here
// once the new PNG files are ready in assets/images/avatar_border/.
const kBorderCatalog = <BorderDef>[];

BorderDef? borderById(String id) {
  try {
    return kBorderCatalog.firstWhere((b) => b.id == id);
  } catch (_) {
    return null;
  }
}
