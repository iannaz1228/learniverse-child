import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../routes/app_router.dart';
import 'dot_to_dot_provider.dart';

// ── Stage-select screen ───────────────────────────────────────────────────────

class DotToDotScreen extends ConsumerWidget {
  const DotToDotScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(traceProgressProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF4338CA)],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white),
                    ),
                    const Text(
                      'Letter Tracing ✏️',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 6, 16, 12),
                child: Text(
                  'Swipe through the dots to trace letters!',
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ),
              Expanded(
                child: ListView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  children: [
                    for (final cat in kTraceCategories) ...[
                      _CatHeader(cat: cat, progress: progress),
                      const SizedBox(height: 10),
                      _CharGrid(
                        cat: cat,
                        progress: progress,
                        onTap: (idx) =>
                            context.push(AppRoutes.dotGame, extra: idx),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatHeader extends StatelessWidget {
  const _CatHeader({required this.cat, required this.progress});
  final TraceCatDef cat;
  final Map<int, TraceStageResult> progress;

  @override
  Widget build(BuildContext context) {
    final total = cat.end - cat.start + 1;
    final done = [for (int i = cat.start; i <= cat.end; i++) i]
        .where((i) => progress.containsKey(i))
        .length;
    return Row(
      children: [
        Text(cat.emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        Text(cat.name,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700)),
        const SizedBox(width: 8),
        Expanded(
            child: Container(
                height: 1, color: Colors.white.withValues(alpha: 0.2))),
        const SizedBox(width: 8),
        Text('$done/$total',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55), fontSize: 12)),
      ],
    );
  }
}

class _CharGrid extends StatelessWidget {
  const _CharGrid({
    required this.cat,
    required this.progress,
    required this.onTap,
  });
  final TraceCatDef cat;
  final Map<int, TraceStageResult> progress;
  final void Function(int idx) onTap;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 7,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 0.9,
      children: [
        for (int i = cat.start; i <= cat.end; i++)
          _CharTile(
            idx: i,
            result: progress[i],
            color: cat.color,
            onTap: () => onTap(i),
          ),
      ],
    );
  }
}

class _CharTile extends StatelessWidget {
  const _CharTile({
    required this.idx,
    required this.result,
    required this.color,
    required this.onTap,
  });
  final int idx;
  final TraceStageResult? result;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final def = traceCharDef(idx);
    final done = result != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: done
              ? color.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: done
                  ? Colors.white.withValues(alpha: 0.35)
                  : Colors.white.withValues(alpha: 0.15)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(def.char,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900)),
            if (done)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  3,
                  (i) => Icon(
                    i < result!.stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: i < result!.stars
                        ? const Color(0xFFFBBF24)
                        : Colors.white.withValues(alpha: 0.25),
                    size: 8,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Game screen ───────────────────────────────────────────────────────────────

class DotToDotGameScreen extends ConsumerStatefulWidget {
  const DotToDotGameScreen({super.key, required this.stageIdx});
  final int stageIdx;

  @override
  ConsumerState<DotToDotGameScreen> createState() =>
      _DotToDotGameScreenState();
}

class _DotToDotGameScreenState extends ConsumerState<DotToDotGameScreen>
    with SingleTickerProviderStateMixin {
  late final TraceCharDef _def;
  late final TraceCatDef _cat;

  int _nextDot = 0;
  Offset? _fingerPos;
  bool _isDragging = false;
  int _lifts = 0;
  bool _complete = false;

  // Canvas size captured from LayoutBuilder for hit-testing
  Size _canvasSize = Size.zero;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  late FlutterTts _tts;
  late AudioPlayer _tapPlayer;
  late AudioPlayer _rewardPlayer;

  static const double _hitRadius = 42.0;
  static const double _dotR = 20.0;

  @override
  void initState() {
    super.initState();
    _def = traceCharDef(widget.stageIdx);
    _cat = traceCatFor(widget.stageIdx);

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut);

    _tts = FlutterTts()..setSpeechRate(0.48);
    _tapPlayer = AudioPlayer();
    _rewardPlayer = AudioPlayer();
    _initAudio();

    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _tts.speak('Trace the ${_def.char}! Start at dot 1.');
    });
  }

  Future<void> _initAudio() async {
    try {
      await _tapPlayer.setAsset('assets/audio/tap-sound.mp3');
      await _rewardPlayer.setAsset('assets/audio/rewards-sound.mp3');
    } catch (_) {}
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _tts.stop();
    _tapPlayer.dispose();
    _rewardPlayer.dispose();
    super.dispose();
  }

  List<Offset> _scaledDots() => [
        for (final d in _def.dots)
          Offset(d.dx * _canvasSize.width, d.dy * _canvasSize.height)
      ];

  void _onPanStart(DragStartDetails d) {
    if (_complete) return;
    final dots = _scaledDots();
    if (dots.isEmpty) return;

    if ((d.localPosition - dots[0]).distance <= _hitRadius) {
      HapticFeedback.lightImpact();
      _tapPlayer.seek(Duration.zero);
      _tapPlayer.play();
      setState(() {
        _isDragging = true;
        _nextDot = 1;
        _fingerPos = d.localPosition;
      });
    }
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (!_isDragging || _complete) return;
    setState(() => _fingerPos = d.localPosition);

    if (_nextDot >= _def.dots.length) return;

    final dots = _scaledDots();
    if ((d.localPosition - dots[_nextDot]).distance <= _hitRadius) {
      HapticFeedback.lightImpact();
      _tapPlayer.seek(Duration.zero);
      _tapPlayer.play();
      setState(() => _nextDot++);
      if (_nextDot >= dots.length) _finish();
    }
  }

  void _onPanEnd(DragEndDetails _) {
    if (_complete) return;
    if (_isDragging && _nextDot < _def.dots.length) {
      _lifts++;
      HapticFeedback.mediumImpact();
      setState(() {
        _isDragging = false;
        _fingerPos = null;
        _nextDot = 0;
      });
    }
  }

  void _finish() {
    if (_complete) return;
    setState(() {
      _complete = true;
      _isDragging = false;
      _fingerPos = null;
    });
    final stars = calcTraceStars(_lifts);
    ref
        .read(traceProgressProvider.notifier)
        .completeStage(widget.stageIdx, stars);
    _rewardPlayer.seek(Duration.zero);
    _rewardPlayer.play();
    _tts.speak('${_def.char}! Great job!');
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _showResult(stars);
    });
  }

  void _showResult(int stars) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ResultDialog(
        def: _def,
        cat: _cat,
        stars: stars,
        lifts: _lifts,
        onNext: () {
          Navigator.of(context).pop();
          final nextIdx =
              ref.read(traceProgressProvider.notifier).nextStageIndex();
          if (nextIdx < kTraceStageCount) {
            context.pushReplacement(AppRoutes.dotGame, extra: nextIdx);
          } else {
            context.pop();
          }
        },
        onBack: () {
          Navigator.of(context).pop();
          context.pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catColor = _cat.color;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(catColor, const Color(0xFF0F172A), 0.65)!,
              Color.lerp(catColor, const Color(0xFF0F172A), 0.45)!,
              Color.lerp(catColor, const Color(0xFF1E3A5F), 0.35)!,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _GameHeader(
                cat: _cat,
                def: _def,
                lifts: _lifts,
                progress: _nextDot,
                total: _def.dots.length,
                onBack: () => context.pop(),
              ),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: LayoutBuilder(
                        builder: (ctx, constraints) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (_canvasSize != constraints.biggest) {
                              setState(
                                  () => _canvasSize = constraints.biggest);
                            }
                          });
                          return GestureDetector(
                            onPanStart: _onPanStart,
                            onPanUpdate: _onPanUpdate,
                            onPanEnd: _onPanEnd,
                            child: AnimatedBuilder(
                              animation: _pulse,
                              builder: (_, __) => CustomPaint(
                                size: constraints.biggest,
                                painter: _DotPainter(
                                  def: _def,
                                  nextDot: _nextDot,
                                  fingerPos: _fingerPos,
                                  pulse: _pulse.value,
                                  complete: _complete,
                                  catColor: catColor,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              _BottomHint(
                complete: _complete,
                isDragging: _isDragging,
                nextDot: _nextDot,
                total: _def.dots.length,
                lifts: _lifts,
                char: _def.char,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Custom painter ────────────────────────────────────────────────────────────

class _DotPainter extends CustomPainter {
  const _DotPainter({
    required this.def,
    required this.nextDot,
    required this.fingerPos,
    required this.pulse,
    required this.complete,
    required this.catColor,
  });

  final TraceCharDef def;
  final int nextDot;
  final Offset? fingerPos;
  final double pulse;
  final bool complete;
  final Color catColor;

  static const double _r = _DotToDotGameScreenState._dotR;

  @override
  void paint(Canvas canvas, Size size) {
    final scaled = [
      for (final d in def.dots)
        Offset(d.dx * size.width, d.dy * size.height)
    ];

    // ── Ghost character ───────────────────────────────────────────────────
    final tp = TextPainter(
      text: TextSpan(
        text: def.char,
        style: TextStyle(
          color: Colors.white.withValues(alpha: complete ? 0.22 : 0.10),
          fontSize: size.shortestSide * 0.72,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
        canvas,
        Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2));

    // ── Completed lines ───────────────────────────────────────────────────
    if (nextDot >= 2) {
      final p = Path()..moveTo(scaled[0].dx, scaled[0].dy);
      for (int i = 1; i < nextDot; i++) {
        p.lineTo(scaled[i].dx, scaled[i].dy);
      }
      canvas.drawPath(
        p,
        Paint()
          ..color = catColor.withValues(alpha: 0.92)
          ..strokeWidth = 4.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
    }

    // ── Live rubber-band line ─────────────────────────────────────────────
    if (fingerPos != null && nextDot > 0 && nextDot < scaled.length) {
      canvas.drawLine(
        scaled[nextDot - 1],
        fingerPos!,
        Paint()
          ..color = catColor.withValues(alpha: 0.55)
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }

    // ── Dots ──────────────────────────────────────────────────────────────
    for (int i = 0; i < scaled.length; i++) {
      final pos = scaled[i];
      final done = i < nextDot;
      final isNext = i == nextDot && !complete;

      // Pulse glow on next dot (or dot 1 before starting)
      if (isNext || (i == 0 && nextDot == 0)) {
        canvas.drawCircle(
          pos,
          _r + 7 + pulse * 7,
          Paint()
            ..color = catColor.withValues(alpha: 0.18 + pulse * 0.14),
        );
      }

      // Fill
      canvas.drawCircle(
        pos,
        _r,
        Paint()
          ..color = done
              ? catColor
              : isNext
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.2),
      );

      // Border
      canvas.drawCircle(
        pos,
        _r,
        Paint()
          ..color = done
              ? Colors.white.withValues(alpha: 0.45)
              : isNext
                  ? catColor.withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.3)
          ..strokeWidth = 1.8
          ..style = PaintingStyle.stroke,
      );

      // Label
      final label = complete ? '✓' : '${i + 1}';
      final numTp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: done
                ? Colors.white.withValues(alpha: 0.9)
                : isNext
                    ? catColor
                    : Colors.white.withValues(alpha: 0.5),
            fontSize: complete ? 12 : 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      numTp.paint(canvas,
          pos - Offset(numTp.width / 2, numTp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) =>
      old.nextDot != nextDot ||
      old.fingerPos != fingerPos ||
      old.pulse != pulse ||
      old.complete != complete;
}

// ── Game header ───────────────────────────────────────────────────────────────

class _GameHeader extends StatelessWidget {
  const _GameHeader({
    required this.cat,
    required this.def,
    required this.lifts,
    required this.progress,
    required this.total,
    required this.onBack,
  });
  final TraceCatDef cat;
  final TraceCharDef def;
  final int lifts, progress, total;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${cat.emoji} ${cat.name}',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 11)),
              Text(def.char,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 22)),
            ],
          ),
          const Spacer(),
          Row(
            children: List.generate(3, (i) {
              final ok = i < (3 - lifts.clamp(0, 3));
              return Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Icon(
                  ok
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: ok
                      ? const Color(0xFFEF4444)
                      : Colors.white.withValues(alpha: 0.3),
                  size: 20,
                ),
              );
            }),
          ),
          const SizedBox(width: 10),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: Text(
              '$progress / $total',
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bottom hint ───────────────────────────────────────────────────────────────

class _BottomHint extends StatelessWidget {
  const _BottomHint({
    required this.complete,
    required this.isDragging,
    required this.nextDot,
    required this.total,
    required this.lifts,
    required this.char,
  });
  final bool complete, isDragging;
  final int nextDot, total, lifts;
  final String char;

  @override
  Widget build(BuildContext context) {
    final String text;
    if (complete) {
      text = '$char — Well done! 🎉';
    } else if (!isDragging && nextDot == 0) {
      text = 'Press dot 1 and swipe!';
    } else if (isDragging) {
      text = 'Keep going → dot ${nextDot + 1}';
    } else {
      text = 'Lifted! Start from dot 1 again.';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 18, top: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.72),
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ── Result dialog ─────────────────────────────────────────────────────────────

class _ResultDialog extends StatefulWidget {
  const _ResultDialog({
    required this.def,
    required this.cat,
    required this.stars,
    required this.lifts,
    required this.onNext,
    required this.onBack,
  });
  final TraceCharDef def;
  final TraceCatDef cat;
  final int stars, lifts;
  final VoidCallback onNext, onBack;

  @override
  State<_ResultDialog> createState() => _ResultDialogState();
}

class _ResultDialogState extends State<_ResultDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 550))
      ..forward();
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final xp = widget.stars == 3 ? 10 : widget.stars == 2 ? 6 : 3;
    final catColor = widget.cat.color;
    return Dialog(
      backgroundColor: Colors.transparent,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(catColor, const Color(0xFF0F172A), 0.7)!,
                Color.lerp(catColor, const Color(0xFF0F172A), 0.55)!,
              ],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.25), width: 2),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 30),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${widget.cat.emoji} ${widget.cat.name}',
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 13),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: catColor.withValues(alpha: 0.5), width: 2),
                ),
                alignment: Alignment.center,
                child: Text(widget.def.char,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 62,
                        fontWeight: FontWeight.w900)),
              ),
              const SizedBox(height: 12),
              Text(
                widget.stars == 3
                    ? 'Perfect! 🎉'
                    : widget.stars == 2
                        ? 'Well done! ⭐'
                        : 'Good try! 💪',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  return TweenAnimationBuilder<double>(
                    tween: Tween(
                        begin: 0.0,
                        end: i < widget.stars ? 1.0 : 0.0),
                    duration:
                        Duration(milliseconds: 400 + i * 150),
                    curve: Curves.elasticOut,
                    builder: (_, v, __) => Transform.scale(
                      scale: v,
                      child: Icon(
                        i < widget.stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: i < widget.stars
                            ? const Color(0xFFFBBF24)
                            : Colors.white
                                .withValues(alpha: 0.25),
                        size: 44,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🌟', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Text('+$xp XP',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                    const SizedBox(width: 16),
                    Text(
                      '${widget.lifts} lift${widget.lifts == 1 ? '' : 's'}',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: widget.onNext,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Next',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: catColor,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: widget.onBack,
                icon: const Icon(Icons.grid_view_rounded,
                    color: Colors.white54, size: 18),
                label: const Text('All Characters',
                    style:
                        TextStyle(color: Colors.white54, fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
