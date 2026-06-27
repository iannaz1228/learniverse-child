import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routes/app_router.dart';
import '../../shared/domain/reward_models.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/widgets/avatar_with_border.dart';
import '../settings/settings_notifier.dart';
import 'math_challenge_provider.dart';

// ── Chapter colors ────────────────────────────────────────────────────────────

const _chapterColors = [
  Color(0xFF06B6D4), // Addition    — cyan
  Color(0xFF3B82F6), // Subtraction — blue
  Color(0xFF8B5CF6), // Multiply    — purple
  Color(0xFFF97316), // Division    — orange
];

Color _nodeColor(int stageIdx, {bool completed = false, bool locked = false}) {
  if (locked) return const Color(0xFF374151);
  final ch = kMathChapters.indexWhere(
      (c) => stageIdx >= c.startIdx && stageIdx <= c.endIdx);
  final base = _chapterColors[ch.clamp(0, 3)];
  return completed ? const Color(0xFF34D399) : base;
}

// ── Canvas & node positions ───────────────────────────────────────────────────
// 28 nodes.  Canvas trimmed to content: 280 px above FINISH (node 27) for the
// champion banner, 180 px below START (node 0).
// All y values shifted so node 27 sits at y=280 and node 0 at y=2830.

const double _canvasH = 3010; // 2830 (node 0) + 180 bottom pad

const List<(double, double)> _nodeXY = [
  // ─ Chapter 1: Addition (0–7) ─────────────────────────────────────────────
  (0.70, 2830), // 0  start
  (0.50, 2660), // 1
  (0.28, 2660), // 2
  (0.12, 2490), // 3  left turn
  (0.28, 2320), // 4
  (0.50, 2320), // 5
  (0.72, 2320), // 6
  (0.86, 2150), // 7  right turn
  // ─ Chapter 2: Subtraction (8–15) ─────────────────────────────────────────
  (0.72, 1980), // 8
  (0.50, 1980), // 9
  (0.28, 1980), // 10
  (0.12, 1810), // 11 left turn
  (0.28, 1640), // 12
  (0.50, 1640), // 13
  (0.72, 1640), // 14
  (0.86, 1470), // 15 right turn
  // ─ Chapter 3: Multiplication (16–21) ──────────────────────────────────────
  (0.72, 1300), // 16
  (0.50, 1300), // 17
  (0.28, 1300), // 18
  (0.12, 1130), // 19 left turn
  (0.28,  960), // 20
  (0.72,  960), // 21 right
  // ─ Chapter 4: Division (22–27) ────────────────────────────────────────────
  (0.86,  790), // 22 right turn
  (0.72,  620), // 23
  (0.50,  620), // 24
  (0.28,  620), // 25
  (0.12,  450), // 26 left turn
  (0.40,  280), // 27 finish
];

// Banner positions: halfway between chapter boundary nodes (shifted y values)
const _bannerY = [
  // Ch2 banner — between node 7 (y=2150) and node 8 (y=1980)
  (2150 + 1980) / 2.0,
  // Ch3 banner — between node 15 (y=1470) and node 16 (y=1300)
  (1470 + 1300) / 2.0,
  // Ch4 banner — between node 21 (y=960) and node 22 (y=790)
  (960 + 790) / 2.0,
];

Offset _pos(double sw, int i) {
  final (fx, y) = _nodeXY[i];
  return Offset(fx * sw, y);
}

// ── Map screen ────────────────────────────────────────────────────────────────

class MathMapScreen extends ConsumerStatefulWidget {
  const MathMapScreen({super.key});

  @override
  ConsumerState<MathMapScreen> createState() => _MathMapScreenState();
}

class _MathMapScreenState extends ConsumerState<MathMapScreen> {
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
    final nextIdx = ref.read(mathChallengeProvider.notifier).nextStageIndex();
    final idx = nextIdx.clamp(0, kMathStageCount - 1);
    final nodeY = _nodeXY[idx].$2;
    final screenH = MediaQuery.of(context).size.height;
    final offset =
        (_canvasH - nodeY - screenH / 2).clamp(0.0, _scroll.position.maxScrollExtent);
    _scroll.animateTo(offset,
        duration: const Duration(milliseconds: 800), curve: Curves.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(mathChallengeProvider);
    final nextIdx = ref.watch(mathChallengeProvider.notifier).nextStageIndex();
    final profile = ref.watch(profileProvider);
    final sw = MediaQuery.of(context).size.width;
    final completed = results.length;

    final avatarIdx = (nextIdx - 1).clamp(0, kMathStageCount - 1);
    final showAvatar = nextIdx > 0;

    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      body: Stack(
        children: [
          SingleChildScrollView(
            controller: _scroll,
            child: SizedBox(
              width: sw,
              height: _canvasH,
              child: Stack(
                children: [
                  // ── Background ───────────────────────────────
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/underseabg.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x55000000),
                            Color(0x22000000),
                            Color(0x55000000),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // ── Winding path ─────────────────────────────
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _MathPathPainter(sw: sw, nextIdx: nextIdx),
                    ),
                  ),
                  // ── Chapter banners ───────────────────────────
                  for (int c = 0; c < 3; c++)
                    _buildChapterBanner(c + 1, sw),
                  // ── Nodes ─────────────────────────────────────
                  for (int i = 0; i < kMathStageCount; i++)
                    _buildNode(i, nextIdx, results, sw),
                  // ── Avatar pin ────────────────────────────────
                  if (showAvatar) _buildAvatarPin(avatarIdx, sw, profile),
                  // ── Start / Finish labels ─────────────────────
                  _buildStartLabel(sw),
                  _buildFinishBanner(sw),
                ],
              ),
            ),
          ),
          // ── Fixed header ───────────────────────────────────
          SafeArea(
            child: _MathMapHeader(
                completed: completed, total: kMathStageCount),
          ),
        ],
      ),
    );
  }

  Widget _buildNode(
      int i, int nextIdx, Map<int, MathStageResult> results, double sw) {
    final result = results[i];
    final isCompleted = result != null;
    final isCurrent = i == nextIdx;
    final isLocked = i > nextIdx;
    final pos = _pos(sw, i);
    return Positioned(
      left: pos.dx - 34,
      top: pos.dy - 34,
      child: _MathNode(
        index: i,
        stars: result?.stars ?? 0,
        isCompleted: isCompleted,
        isCurrent: isCurrent,
        isLocked: isLocked,
        onTap: isLocked
            ? null
            : () => context.push(AppRoutes.mathQuiz, extra: i),
      ),
    );
  }

  Widget _buildChapterBanner(int chapterIdx, double sw) {
    final ch = kMathChapters[chapterIdx];
    final color = _chapterColors[chapterIdx];
    final y = _bannerY[chapterIdx - 1];
    return Positioned(
      left: 0,
      right: 0,
      top: y - 20,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withValues(alpha: 0.85), color.withValues(alpha: 0.65)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 16),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(ch.emoji, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Text(
                ch.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(width: 8),
              Text(ch.emoji, style: const TextStyle(fontSize: 18)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarPin(int idx, double sw, ChildProfile profile) {
    final pos = _pos(sw, idx);
    return Positioned(
      left: pos.dx + 32,
      top: pos.dy - 24,
      child: _AvatarPin(profile: profile),
    );
  }

  Widget _buildStartLabel(double sw) {
    final pos = _pos(sw, 0); // node 0 at y=2830
    return Positioned(
      left: 0,
      right: 0,
      top: pos.dy + 52,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: const Text(
            '🚀  START HERE',
            style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.2),
          ),
        ),
      ),
    );
  }

  Widget _buildFinishBanner(double sw) {
    final pos = _pos(sw, kMathStageCount - 1); // node 27 at y=280
    return Positioned(
      left: 0,
      right: 0,
      top: pos.dy - 260,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/champion.png',
              width: 110,
              height: 110,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 6),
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
            size: 42,
            avatarUrl: profile.avatarUrl,
            emoji: resolveAvatar(profile),
            nickname: profile.nickname,
            equippedBorderId: profile.equippedBorderId,
            bgColor: const Color(0xFF06B6D4),
          ),
        ),
      ],
    );
  }
}


class _TrianglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(0, size.height)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFBBF24));
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ── Header ────────────────────────────────────────────────────────────────────

class _MathMapHeader extends StatelessWidget {
  const _MathMapHeader({required this.completed, required this.total});
  final int completed, total;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.40),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 10),
        ],
      ),
      child: Row(
        children: [
          _Btn(icon: Icons.arrow_back_ios_new_rounded,
              onTap: () => Navigator.of(context).pop()),
          const SizedBox(width: 8),
          const Text(
            'Math Adventure',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
            ),
          ),
          const Spacer(),
          // Progress pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF06B6D4), Color(0xFF0284C7)]),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                    color: const Color(0xFF06B6D4).withValues(alpha: 0.4),
                    blurRadius: 8),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$completed / $total',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
                const SizedBox(width: 4),
                const Text('⭐', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _Btn(label: '1-2-3', onTap: () => context.push(AppRoutes.math)),
        ],
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  const _Btn({this.icon, this.label, required this.onTap});
  final IconData? icon;
  final String? label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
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
              : Text(label!,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
        ),
      );
}

// ── Stage node ────────────────────────────────────────────────────────────────

class _MathNode extends StatefulWidget {
  const _MathNode({
    required this.index,
    required this.stars,
    required this.isCompleted,
    required this.isCurrent,
    required this.isLocked,
    required this.onTap,
  });
  final int index, stars;
  final bool isCompleted, isCurrent, isLocked;
  final VoidCallback? onTap;

  @override
  State<_MathNode> createState() => _MathNodeState();
}

class _MathNodeState extends State<_MathNode>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 950));
    _scale = Tween<double>(begin: 1.0, end: 1.15)
        .animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
    if (widget.isCurrent) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _MathNode old) {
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

  Color get _baseColor =>
      _nodeColor(widget.index, completed: widget.isCompleted, locked: widget.isLocked);

  Color get _glowColor {
    if (widget.isCompleted) return const Color(0xFF34D399);
    final ch = kMathChapters.indexWhere(
        (c) => widget.index >= c.startIdx && widget.index <= c.endIdx);
    return _chapterColors[ch.clamp(0, 3)];
  }

  String get _label {
    final op = stageOp(widget.index);
    switch (op) {
      case MathOp.add:      return '+';
      case MathOp.subtract: return '−';
      case MathOp.multiply: return '×';
      case MathOp.divide:   return '÷';
    }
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
          height: 86,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
                              color: _glowColor.withValues(alpha: 0.65),
                              blurRadius: 22,
                              spreadRadius: 8),
                        ],
                      ),
                    ),
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: widget.isLocked
                            ? [const Color(0xFF4B5563), const Color(0xFF374151)]
                            : widget.isCompleted
                                ? [
                                    const Color(0xFF34D399),
                                    const Color(0xFF059669)
                                  ]
                                : [
                                    _baseColor.withValues(alpha: 0.9),
                                    _baseColor,
                                  ],
                      ),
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
                                  color: _glowColor.withValues(alpha: 0.45),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4)),
                            ],
                    ),
                    child: Center(
                      child: widget.isLocked
                          ? Icon(Icons.lock_rounded,
                              color: Colors.white.withValues(alpha: 0.4),
                              size: 22)
                          : Text(
                              _label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                shadows: [
                                  Shadow(color: Colors.black38, blurRadius: 4)
                                ],
                              ),
                            ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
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
}

// ── Path painter ──────────────────────────────────────────────────────────────

class _MathPathPainter extends CustomPainter {
  const _MathPathPainter({required this.sw, required this.nextIdx});
  final double sw;
  final int nextIdx;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = List.generate(kMathStageCount, (i) => _pos(sw, i));

    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    Path buildPath(int from, int to) {
      final p = Path();
      p.moveTo(pts[from].dx, pts[from].dy);
      for (int i = from + 1; i <= to; i++) {
        final prev = pts[i - 1];
        final curr = pts[i];
        final mx = (prev.dx + curr.dx) / 2;
        final my = (prev.dy + curr.dy) / 2;
        p.quadraticBezierTo(prev.dx, prev.dy, mx, my);
      }
      if (from < to) p.lineTo(pts[to].dx, pts[to].dy);
      return p;
    }

    // Completed segment — teal glow
    if (nextIdx > 0) {
      final cp = buildPath(0, math.min(nextIdx, pts.length - 1));
      canvas.drawPath(cp, stroke(const Color(0xFF34D399), 20));
      canvas.drawPath(cp, stroke(Colors.white.withValues(alpha: 0.35), 9));
    }
    // Locked segment — white
    if (nextIdx < pts.length - 1) {
      final lp = buildPath(math.max(nextIdx, 0), pts.length - 1);
      canvas.drawPath(lp, stroke(Colors.white.withValues(alpha: 0.65), 20));
    }
  }

  @override
  bool shouldRepaint(covariant _MathPathPainter old) =>
      old.sw != sw || old.nextIdx != nextIdx;
}
