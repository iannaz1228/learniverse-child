import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../routes/app_router.dart';
import 'number_tracing_provider.dart';

class NumberTracingGameScreen extends ConsumerStatefulWidget {
  const NumberTracingGameScreen({super.key, required this.number});
  final int number;

  @override
  ConsumerState<NumberTracingGameScreen> createState() =>
      _NumberTracingGameScreenState();
}

class _NumberTracingGameScreenState
    extends ConsumerState<NumberTracingGameScreen>
    with SingleTickerProviderStateMixin {
  late final List<String> _digits;
  int _digitStep = 0;      // which digit we're tracing now
  int _nextDot = 0;        // which dot in current digit
  int _totalLifts = 0;     // lifts accumulated across all digits
  Offset? _fingerPos;
  bool _isDragging = false;
  bool _transitioning = false; // briefly true between digits
  bool _complete = false;

  Size _canvasSize = Size.zero;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  late FlutterTts _tts;
  late AudioPlayer _tapPlayer;
  late AudioPlayer _rewardPlayer;

  static const double _hitRadius = 42.0;
  static const double _dotR = 20.0;
  static const Color _accent = Color(0xFF0EA5E9);

  List<Offset> get _currentDots => kDigitDots[_digits[_digitStep]]!;

  @override
  void initState() {
    super.initState();
    _digits = digitsOf(widget.number);

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut);

    _tts = FlutterTts()..setSpeechRate(0.48);
    _tapPlayer = AudioPlayer();
    _rewardPlayer = AudioPlayer();
    _initAudio();

    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) {
        _tts.speak(_digits.length == 1
            ? 'Trace the number ${widget.number}!'
            : 'Trace ${widget.number}! Start with ${_digits[0]}.');
      }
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
        for (final d in _currentDots)
          Offset(d.dx * _canvasSize.width, d.dy * _canvasSize.height)
      ];

  void _onPanStart(DragStartDetails d) {
    if (_complete || _transitioning) return;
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
    if (!_isDragging || _complete || _transitioning) return;
    setState(() => _fingerPos = d.localPosition);
    if (_nextDot >= _currentDots.length) return;
    final dots = _scaledDots();
    if ((d.localPosition - dots[_nextDot]).distance <= _hitRadius) {
      HapticFeedback.lightImpact();
      _tapPlayer.seek(Duration.zero);
      _tapPlayer.play();
      setState(() => _nextDot++);
      if (_nextDot >= dots.length) _onDigitDone();
    }
  }

  void _onPanEnd(DragEndDetails _) {
    if (_complete || _transitioning) return;
    if (_isDragging && _nextDot < _currentDots.length) {
      _totalLifts++;
      HapticFeedback.mediumImpact();
      setState(() {
        _isDragging = false;
        _fingerPos = null;
        _nextDot = 0;
      });
    }
  }

  void _onDigitDone() {
    if (_digitStep + 1 < _digits.length) {
      // More digits remain — advance after short delay
      _tts.speak('${_digits[_digitStep]}!');
      setState(() { _transitioning = true; _isDragging = false; _fingerPos = null; });
      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        setState(() {
          _digitStep++;
          _nextDot = 0;
          _transitioning = false;
        });
        _tts.speak('Now trace ${_digits[_digitStep]}!');
      });
    } else {
      _finish();
    }
  }

  void _finish() {
    if (_complete) return;
    setState(() { _complete = true; _isDragging = false; _fingerPos = null; });
    final stars = calcNumberTraceStars(_totalLifts);
    ref.read(numberTracingProvider.notifier).completeNumber(widget.number, stars);
    _rewardPlayer.seek(Duration.zero);
    _rewardPlayer.play();
    _tts.speak('${widget.number}! Amazing!');
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _showResult(stars);
    });
  }

  void _showResult(int stars) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ResultDialog(
        number: widget.number,
        stars: stars,
        lifts: _totalLifts,
        onNext: () {
          Navigator.of(context).pop();
          final nextNum = widget.number + 1;
          if (nextNum <= 100) {
            context.pushReplacement(AppRoutes.numberTracingPlay, extra: nextNum);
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
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0C2340), Color(0xFF0369A1), Color(0xFF075985)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── Header ────────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.pop(),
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
                    const SizedBox(width: 12),
                    // Number display
                    Expanded(
                      child: Row(
                        children: [
                          for (int i = 0; i < _digits.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: i < _digitStep
                                    ? _accent.withValues(alpha: 0.6)
                                    : i == _digitStep
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _digits[i],
                                style: TextStyle(
                                  color: i == _digitStep
                                      ? _accent
                                      : Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Lifts (hearts)
                    Row(
                      children: List.generate(3, (i) {
                        final ok = i < (3 - _totalLifts.clamp(0, 3));
                        return Padding(
                          padding: const EdgeInsets.only(left: 2),
                          child: Icon(
                            ok ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            color: ok ? const Color(0xFFEF4444) : Colors.white.withValues(alpha: 0.3),
                            size: 20,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${_digitStep + 1}/${_digits.length}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 4),

              // ── Digit canvas ──────────────────────────────────────────────
              Expanded(
                child: Center(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: LayoutBuilder(
                        builder: (ctx, constraints) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (_canvasSize != constraints.biggest) {
                              setState(() => _canvasSize = constraints.biggest);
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
                                painter: _NumberDigitPainter(
                                  digit: _digits[_digitStep],
                                  dots: _currentDots,
                                  nextDot: _nextDot,
                                  fingerPos: _fingerPos,
                                  pulse: _pulse.value,
                                  complete: _transitioning || _complete,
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

              // ── Bottom hint ────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(bottom: 18, top: 4),
                child: Text(
                  _complete
                      ? '${widget.number} — Amazing! 🎉'
                      : _transitioning
                          ? 'Great! Now trace ${_digitStep < _digits.length ? _digits[_digitStep] : ""}…'
                          : !_isDragging && _nextDot == 0
                              ? 'Press dot 1 and swipe!'
                              : _isDragging
                                  ? 'Keep going → dot ${_nextDot + 1}'
                                  : 'Lifted! Start from dot 1 again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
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

// ── Painter ────────────────────────────────────────────────────────────────────

class _NumberDigitPainter extends CustomPainter {
  const _NumberDigitPainter({
    required this.digit,
    required this.dots,
    required this.nextDot,
    required this.fingerPos,
    required this.pulse,
    required this.complete,
  });

  final String digit;
  final List<Offset> dots;
  final int nextDot;
  final Offset? fingerPos;
  final double pulse;
  final bool complete;

  static const double _r = _NumberTracingGameScreenState._dotR;
  static const Color _accent = _NumberTracingGameScreenState._accent;

  @override
  void paint(Canvas canvas, Size size) {
    final scaled = [
      for (final d in dots) Offset(d.dx * size.width, d.dy * size.height)
    ];

    // Ghost digit
    final tp = TextPainter(
      text: TextSpan(
        text: digit,
        style: TextStyle(
          color: Colors.white.withValues(alpha: complete ? 0.22 : 0.10),
          fontSize: size.shortestSide * 0.72,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas,
        Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2));

    // Completed lines
    if (nextDot >= 2) {
      final p = Path()..moveTo(scaled[0].dx, scaled[0].dy);
      for (int i = 1; i < nextDot; i++) {
        p.lineTo(scaled[i].dx, scaled[i].dy);
      }
      canvas.drawPath(
        p,
        Paint()
          ..color = _accent.withValues(alpha: 0.92)
          ..strokeWidth = 4.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
    }

    // Rubber-band line to finger
    if (fingerPos != null && nextDot > 0 && nextDot < scaled.length) {
      canvas.drawLine(
        scaled[nextDot - 1],
        fingerPos!,
        Paint()
          ..color = _accent.withValues(alpha: 0.55)
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }

    // Dots
    for (int i = 0; i < scaled.length; i++) {
      final pos = scaled[i];
      final done = i < nextDot || complete;
      final isNext = i == nextDot && !complete;

      if (isNext || (i == 0 && nextDot == 0)) {
        canvas.drawCircle(
          pos,
          _r + 7 + pulse * 7,
          Paint()..color = _accent.withValues(alpha: 0.18 + pulse * 0.14),
        );
      }

      canvas.drawCircle(
        pos,
        _r,
        Paint()
          ..color = done
              ? _accent
              : isNext
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.2),
      );
      canvas.drawCircle(
        pos,
        _r,
        Paint()
          ..color = done
              ? Colors.white.withValues(alpha: 0.45)
              : isNext
                  ? _accent.withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.3)
          ..strokeWidth = 1.8
          ..style = PaintingStyle.stroke,
      );

      final label = complete ? '✓' : '${i + 1}';
      final numTp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: done
                ? Colors.white.withValues(alpha: 0.9)
                : isNext
                    ? _accent
                    : Colors.white.withValues(alpha: 0.5),
            fontSize: complete ? 12 : 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      numTp.paint(canvas, pos - Offset(numTp.width / 2, numTp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_NumberDigitPainter old) =>
      old.digit != digit ||
      old.nextDot != nextDot ||
      old.fingerPos != fingerPos ||
      old.pulse != pulse ||
      old.complete != complete;
}

// ── Result dialog ─────────────────────────────────────────────────────────────

class _ResultDialog extends StatefulWidget {
  const _ResultDialog({
    required this.number,
    required this.stars,
    required this.lifts,
    required this.onNext,
    required this.onBack,
  });
  final int number, stars, lifts;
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
    const accent = Color(0xFF0EA5E9);
    final xp = widget.stars == 3 ? 8 : widget.stars == 2 ? 5 : 2;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0C2340), Color(0xFF075985)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.25), width: 2),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5), blurRadius: 30),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🔢 Number Tracing',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 16),
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: accent.withValues(alpha: 0.5), width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${widget.number}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: widget.number >= 100 ? 38 : widget.number >= 10 ? 48 : 62,
                    fontWeight: FontWeight.w900,
                  ),
                ),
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
                        begin: 0.0, end: i < widget.stars ? 1.0 : 0.0),
                    duration: Duration(milliseconds: 400 + i * 150),
                    curve: Curves.elasticOut,
                    builder: (_, v, __) => Transform.scale(
                      scale: v,
                      child: Icon(
                        i < widget.stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: i < widget.stars
                            ? const Color(0xFFFBBF24)
                            : Colors.white.withValues(alpha: 0.25),
                        size: 44,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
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
                  label: Text(
                    widget.number < 100 ? 'Next Number' : 'All Done!',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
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
                label: const Text('All Numbers',
                    style: TextStyle(color: Colors.white54, fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
