import 'dart:io';
import 'package:flutter/material.dart';
import '../../features/shop/shop_models.dart';

/// Renders the child's avatar with an optional equipped border.
///
/// Layout contract
/// ───────────────
/// • For standard circular ring borders (borderScale == 1.0):
///     The widget is exactly [size]×[size] and is wrapped in a [ClipOval].
///     The avatar fills the full [size] circle; the ring decoration image renders
///     on top and naturally frames the face. ClipOval eliminates the transparent
///     outer corners that background-removed PNGs always have, preventing the
///     face circle from "bleeding" outside the ring graphic.
///
/// • For portrait / non-square borders (borderScale > 1.0, e.g. Space Helmet):
///     The widget is [size × borderScale] on each axis. ClipOval is NOT applied
///     so the full portrait shape can render. avatarViewportScale + avatarUpShift
///     position the face inside the non-standard cutout (visor, head opening, etc.).
class AvatarWithBorder extends StatelessWidget {
  const AvatarWithBorder({
    super.key,
    required this.size,
    this.avatarUrl,
    this.emoji = '',
    this.nickname = '',
    this.equippedBorderId = '',
    this.bgColor = const Color(0xFFA855F7),
  });

  final double size;
  final String? avatarUrl;
  /// Emoji avatar (e.g. '🦊'). Shown when [avatarUrl] is null/empty.
  final String emoji;
  final String nickname;
  final String equippedBorderId;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    final border = equippedBorderId.isNotEmpty
        ? borderById(equippedBorderId)
        : null;

    // No border — return a plain avatar circle.
    if (border == null) {
      return _AvatarCircle(
        size: size,
        avatarUrl: avatarUrl,
        emoji: emoji,
        nickname: nickname,
        bgColor: bgColor,
      );
    }

    final double frameSize = size * border.borderScale;
    final double avatarDisplaySize = size * border.avatarViewportScale;
    final double upShift = size * border.avatarUpShift;

    final Widget frame = SizedBox(
      width: frameSize,
      height: frameSize,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Scene-fill borders render BEHIND the avatar (e.g. Beach Day).
          if (border.renderBehind)
            Positioned.fill(
              child: IgnorePointer(
                child: Image.asset(border.assetPath, fit: BoxFit.contain),
              ),
            ),

          // Avatar circle, shifted to align with the border's face cutout.
          Transform.translate(
            offset: Offset(0, -upShift),
            child: _AvatarCircle(
              size: avatarDisplaySize,
              avatarUrl: avatarUrl,
              emoji: emoji,
              nickname: nickname,
              bgColor: bgColor,
            ),
          ),

          // Ring/frame borders render ON TOP of the avatar.
          if (!border.renderBehind)
            Positioned.fill(
              child: IgnorePointer(
                child: Image.asset(border.assetPath, fit: BoxFit.contain),
              ),
            ),
        ],
      ),
    );

    // Standard circular borders (borderScale == 1.0): wrap in ClipOval so the
    // transparent outer corners of background-removed PNGs are clipped away.
    // Portrait borders (borderScale > 1.0) skip the oval clip — they need the
    // full rectangular frame to render the bottom decorations correctly.
    if (border.borderScale <= 1.02) {
      return ClipOval(child: frame);
    }
    return frame;
  }
}

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({
    required this.size,
    required this.avatarUrl,
    required this.emoji,
    required this.nickname,
    required this.bgColor,
  });

  final double size;
  final String? avatarUrl;
  final String emoji;
  final String nickname;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: bgColor),
      clipBehavior: Clip.antiAlias,
      child: _buildAvatar(),
    );
  }

  Widget _buildAvatar() {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      if (avatarUrl!.startsWith('http')) {
        return Image.network(
          avatarUrl!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _emojiOrInitials(),
        );
      } else {
        return Image.file(
          File(avatarUrl!),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _emojiOrInitials(),
        );
      }
    }
    return _emojiOrInitials();
  }

  Widget _emojiOrInitials() {
    if (emoji.isNotEmpty) {
      return Center(
        child: Text(
          emoji,
          style: TextStyle(fontSize: size * 0.54),
        ),
      );
    }
    final letter = nickname.isNotEmpty ? nickname[0].toUpperCase() : '?';
    return Center(
      child: Text(
        letter,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
