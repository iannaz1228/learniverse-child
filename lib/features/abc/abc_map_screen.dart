import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routes/app_router.dart';
import '../../shared/domain/reward_models.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/widgets/avatar_with_border.dart';
import '../settings/settings_notifier.dart';
import 'abc_challenge_provider.dart';
import 'abc_provider.dart';

// ── Canvas & node layout ──────────────────────────────────────────────────────
// 26 nodes.  Canvas is trimmed to content: 280 px above FINISH (Z) for the
// champion banner, 180 px below START (A) for the start label.
// All y values shifted so Z sits at y=280 and A at y=2670.

const double _canvasH = 2850; // 2670 (A) + 180 bottom pad

const List<(double, double)> _nodeXY = [
  (0.70, 2670), // A  – start, bottom-right
  (0.50, 2500), // B
  (0.28, 2500), // C
  (0.12, 2330), // D  – left turn
  (0.28, 2160), // E
  (0.50, 2160), // F
  (0.72, 2160), // G
  (0.86, 1990), // H  – right turn
  (0.72, 1820), // I
  (0.50, 1820), // J
  (0.28, 1820), // K
  (0.12, 1650), // L  – left turn
  (0.28, 1480), // M
  (0.50, 1480), // N
  (0.72, 1480), // O
  (0.86, 1310), // P  – right turn
  (0.72, 1140), // Q
  (0.50, 1140), // R
  (0.28, 1140), // S
  (0.12,  970), // T  – left turn
  (0.28,  800), // U
  (0.50,  800), // V
  (0.72,  800), // W
  (0.86,  630), // X  – right turn
  (0.65,  460), // Y
  (0.40,  280), // Z  – finish
];

Offset _pos(double screenW, int index) {
  final (fx, y) = _nodeXY[index];
  return Offset(fx * screenW, y);
}

// ── Map screen ────────────────────────────────────────────────────────────────

class AbcMapScreen extends ConsumerStatefulWidget {
  const AbcMapScreen({super.key});

  @override
  ConsumerState<AbcMapScreen> createState() => _AbcMapScreenState();
}

class _AbcMapScreenState extends ConsumerState<AbcMapScreen> {
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    _scroll = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToCurrent() {
    if (!_scroll.hasClients) return;
    final nextIdx =
        ref.read(abcChallengeProvider.notifier).nextStageIndex();
    final idx = nextIdx.clamp(0, kAlphabet.length - 1);
    final nodeY = _nodeXY[idx].$2;
    final screenH = MediaQuery.of(context).size.height;
    final offset =
        (_canvasH - nodeY - screenH / 2).clamp(0.0, _scroll.position.maxScrollExtent);
    _scroll.animateTo(offset,
        duration: const Duration(milliseconds: 800), curve: Curves.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(abcChallengeProvider);
    final nextIdx =
        ref.watch(abcChallengeProvider.notifier).nextStageIndex();
    final profile = ref.watch(profileProvider);
    final screenW = MediaQuery.of(context).size.width;
    final completed = results.length;

    // Index of the "last played" node to show the avatar
    final avatarIdx = (nextIdx - 1).clamp(0, kAlphabet.length - 1);
    final showAvatar = nextIdx > 0;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1B2A),
      body: Stack(
        children: [
          // ── Scrollable map canvas ──────────────────────────────
          SingleChildScrollView(
            controller: _scroll,
            child: SizedBox(
              width: screenW,
              height: _canvasH,
              child: Stack(
                children: [
                  // Background
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/path-ui.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                  ),
                  // Subtle dark vignette for readability
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x44000000),
                            Color(0x22000000),
                            Color(0x44000000),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Winding path
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _PathPainter(
                        screenW: screenW,
                        nextIdx: nextIdx,
                      ),
                    ),
                  ),
                  // Stage nodes
                  for (int i = 0; i < kAlphabet.length; i++)
                    _buildNode(i, nextIdx, results, screenW),
                  // User avatar on last played stage
                  if (showAvatar)
                    _buildAvatarPin(avatarIdx, screenW, profile),
                  // "FINISH" banner above Z
                  _buildFinishBanner(screenW),
                  // "START" banner below A
                  _buildStartBanner(screenW),
                ],
              ),
            ),
          ),
          // ── Fixed header ───────────────────────────────────────
          SafeArea(
            child: _MapHeader(
              completed: completed,
              total: kAlphabet.length,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNode(
    int i,
    int nextIdx,
    Map<String, StageResult> results,
    double screenW,
  ) {
    final letter = kAlphabet[i];
    final result = results[letter.letter];
    final isCompleted = result != null;
    final isCurrent = i == nextIdx;
    final isLocked = i > nextIdx;
    final pos = _pos(screenW, i);

    return Positioned(
      left: pos.dx - 34,
      top: pos.dy - 34,
      child: _StageNode(
        index: i,
        letter: letter.letter,
        stars: result?.stars ?? 0,
        isCompleted: isCompleted,
        isCurrent: isCurrent,
        isLocked: isLocked,
        onTap: isLocked
            ? null
            : () => context.push(AppRoutes.abcSpell, extra: letter.letter),
      ),
    );
  }

  Widget _buildAvatarPin(int idx, double screenW, ChildProfile profile) {
    final pos = _pos(screenW, idx);
    // Place avatar to the right of the node, vertically centred
    final left = pos.dx + 30;
    final top = pos.dy - 22;
    return Positioned(
      left: left,
      top: top,
      child: _AvatarPin(profile: profile),
    );
  }

  Widget _buildFinishBanner(double screenW) {
    final pos = _pos(screenW, kAlphabet.length - 1); // Z at y=280
    return Positioned(
      left: 0,
      right: 0,
      top: pos.dy - 260, // champion image + label fits in 260px above node
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Champion trophy image
            Image.asset(
              'assets/images/champion.png',
              width: 110,
              height: 110,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 6),
            // FINISH label
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFFBBF24).withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFFFBBF24).withValues(alpha: 0.5),
                      blurRadius: 14),
                ],
              ),
              child: const Text(
                'F I N I S H',
                style: TextStyle(
                  color: Color(0xFF1A1040),
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  letterSpacing: 3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStartBanner(double screenW) {
    final pos = _pos(screenW, 0);
    return Positioned(
      left: 0,
      right: 0,
      top: pos.dy + 50,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🚀', style: TextStyle(fontSize: 14)),
              SizedBox(width: 6),
              Text('START HERE',
                  style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      letterSpacing: 1.5)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Avatar pin ────────────────────────────────────────────────────────────────

class _AvatarPin extends StatelessWidget {
  const _AvatarPin({required this.profile});
  final ChildProfile profile;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(size: const Size(14, 8), painter: _TrianglePainter()),
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFFBBF24), width: 2.5),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFBBF24).withValues(alpha: 0.5),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: AvatarWithBorder(
            size: 44,
            avatarUrl: profile.avatarUrl,
            emoji: resolveAvatar(profile),
            nickname: profile.nickname,
            equippedBorderId: profile.equippedBorderId,
            bgColor: const Color(0xFF7C3AED),
          ),
        ),
      ],
    );
  }
}


class _TrianglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFFBBF24);
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(0, size.height)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ── Header ────────────────────────────────────────────────────────────────────

class _MapHeader extends StatelessWidget {
  const _MapHeader({required this.completed, required this.total});
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.3), blurRadius: 10),
        ],
      ),
      child: Row(
        children: [
          // Back
          _HeaderBtn(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 8),
          // Title
          const Text(
            'ABC Adventure',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
            ),
          ),
          const Spacer(),
          // Progress pill
          _ProgressPill(completed: completed, total: total),
          const SizedBox(width: 8),
          // A-Z shortcut
          _HeaderBtn(
            label: 'A-Z',
            onTap: () => context.push(AppRoutes.abc),
          ),
        ],
      ),
    );
  }
}

class _HeaderBtn extends StatelessWidget {
  const _HeaderBtn({this.icon, this.label, required this.onTap});
  final IconData? icon;
  final String? label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: icon != null
            ? const EdgeInsets.all(8)
            : const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: icon != null
            ? Icon(icon, color: Colors.white, size: 18)
            : Text(
                label!,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold),
              ),
      ),
    );
  }
}

class _ProgressPill extends StatelessWidget {
  const _ProgressPill({required this.completed, required this.total});
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$completed / $total',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 4),
          const Text('⭐', style: TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

// ── Stage node ────────────────────────────────────────────────────────────────

class _StageNode extends StatefulWidget {
  const _StageNode({
    required this.index,
    required this.letter,
    required this.stars,
    required this.isCompleted,
    required this.isCurrent,
    required this.isLocked,
    required this.onTap,
  });
  final int index;
  final String letter;
  final int stars;
  final bool isCompleted;
  final bool isCurrent;
  final bool isLocked;
  final VoidCallback? onTap;

  @override
  State<_StageNode> createState() => _StageNodeState();
}

class _StageNodeState extends State<_StageNode>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 950));
    _scale = Tween<double>(begin: 1.0, end: 1.15).animate(
        CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
    if (widget.isCurrent) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _StageNode old) {
    super.didUpdateWidget(old);
    if (widget.isCurrent && !old.isCurrent) {
      _pulse.repeat(reverse: true);
    } else if (!widget.isCurrent && old.isCurrent) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) => Transform.scale(
          scale: widget.isCurrent ? _scale.value : 1.0,
          child: child,
        ),
        child: SizedBox(
          width: 68,
          height: 86, // extra height for stars row
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Glow ring for current stage ──────────────────────
              Stack(
                alignment: Alignment.center,
                children: [
                  if (widget.isCurrent)
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFA78BFA)
                                .withValues(alpha: 0.65),
                            blurRadius: 22,
                            spreadRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  // ── Main circle ────────────────────────────────
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: _gradient(),
                      border: Border.all(
                        color: widget.isLocked
                            ? Colors.white.withValues(alpha: 0.15)
                            : Colors.white.withValues(alpha: 0.6),
                        width: 2.5,
                      ),
                      boxShadow: widget.isLocked
                          ? []
                          : [
                              BoxShadow(
                                color: _shadowColor(),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Center(child: _nodeContent()),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              // ── Stars row (completed only) ──────────────────────
              if (widget.isCompleted)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    3,
                    (s) => Icon(
                      s < widget.stars
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: s < widget.stars
                          ? const Color(0xFFFBBF24)
                          : Colors.white.withValues(alpha: 0.3),
                      size: 13,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  LinearGradient _gradient() {
    if (widget.isLocked) {
      return const LinearGradient(colors: [Color(0xFF4B5563), Color(0xFF374151)]);
    }
    if (widget.isCompleted) {
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF34D399), Color(0xFF059669)],
      );
    }
    // current / unlocked
    return const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFC4B5FD), Color(0xFF7C3AED)],
    );
  }

  Color _shadowColor() {
    if (widget.isCompleted) return const Color(0xFF059669).withValues(alpha: 0.55);
    return const Color(0xFF7C3AED).withValues(alpha: 0.55);
  }

  Widget _nodeContent() {
    if (widget.isLocked) {
      return Icon(Icons.lock_rounded,
          color: Colors.white.withValues(alpha: 0.4), size: 24);
    }
    return Text(
      widget.letter,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 24,
        fontWeight: FontWeight.w900,
        shadows: [Shadow(color: Colors.black38, blurRadius: 4)],
      ),
    );
  }
}

// ── Path painter ──────────────────────────────────────────────────────────────

class _PathPainter extends CustomPainter {
  const _PathPainter({required this.screenW, required this.nextIdx});
  final double screenW;
  final int nextIdx;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = List.generate(_nodeXY.length, (i) => _pos(screenW, i));

    // Completed section paint (green tint)
    final completedPaint = Paint()
      ..color = const Color(0xFF34D399).withValues(alpha: 0.85)
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // Locked section paint (white)
    final lockedPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // Inner highlight
    final innerPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Build completed path (A → last completed node)
    if (nextIdx > 0) {
      final cPath = _buildPath(pts, 0, math.min(nextIdx, pts.length - 1));
      canvas.drawPath(cPath, completedPaint);
      canvas.drawPath(cPath, innerPaint);
    }

    // Build locked path (current → Z)
    if (nextIdx < pts.length - 1) {
      final lPath = _buildPath(pts, math.max(nextIdx, 0), pts.length - 1);
      canvas.drawPath(lPath, lockedPaint);
    }
  }

  Path _buildPath(List<Offset> pts, int from, int to) {
    final path = Path();
    path.moveTo(pts[from].dx, pts[from].dy);
    for (int i = from + 1; i <= to; i++) {
      final prev = pts[i - 1];
      final curr = pts[i];
      final mx = (prev.dx + curr.dx) / 2;
      final my = (prev.dy + curr.dy) / 2;
      path.quadraticBezierTo(prev.dx, prev.dy, mx, my);
    }
    if (from < to) path.lineTo(pts[to].dx, pts[to].dy);
    return path;
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) =>
      old.screenW != screenW || old.nextIdx != nextIdx;
}
