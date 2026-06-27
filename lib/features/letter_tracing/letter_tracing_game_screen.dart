import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../routes/app_router.dart';
import 'letter_tracing_provider.dart';

// ── Letter-select grid ────────────────────────────────────────────────────────

class LetterTracingScreen extends ConsumerWidget {
  const LetterTracingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(letterTracingProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A1040), Color(0xFF2E1065), Color(0xFF4C1D95)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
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
                          fontSize: 22,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                child: Text(
                  'Tap a letter to trace it!',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7), fontSize: 14),
                ),
              ),
              // Progress bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                child: Row(
                  children: [
                    Text(
                      '${progress.length} / 26 letters traced',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 12),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress.length / 26,
                          backgroundColor: Colors.white.withValues(alpha: 0.15),
                          valueColor: const AlwaysStoppedAnimation(
                              Color(0xFF8B5CF6)),
                          minHeight: 6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // A–Z grid
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: kLetterDefs.length,
                    itemBuilder: (_, i) {
                      final def = kLetterDefs[i];
                      final result = progress[def.letter];
                      return _LetterCard(
                        def: def,
                        result: result,
                        onTap: () => context.push(
                            AppRoutes.letterTracePlay,
                            extra: def.letter),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _LetterCard extends StatelessWidget {
  const _LetterCard({
    required this.def,
    required this.result,
    required this.onTap,
  });
  final LetterTracingDef def;
  final LetterTracingResult? result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = result != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: done
              ? const Color(0xFF7C3AED).withValues(alpha: 0.8)
              : Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: done
                  ? Colors.white.withValues(alpha: 0.4)
                  : Colors.white.withValues(alpha: 0.15)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              def.letter,
              style: TextStyle(
                color: done ? Colors.white : Colors.white.withValues(alpha: 0.85),
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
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
                        : Colors.white.withValues(alpha: 0.3),
                    size: 10,
                  ),
                ),
              )
            else
              Text(
                def.wordEmoji,
                style: const TextStyle(fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Game screen ───────────────────────────────────────────────────────────────

class LetterTracingGameScreen extends ConsumerStatefulWidget {
  const LetterTracingGameScreen({super.key, required this.letter});
  final String letter;

  @override
  ConsumerState<LetterTracingGameScreen> createState() =>
      _LetterTracingGameScreenState();
}

class _LetterTracingGameScreenState
    extends ConsumerState<LetterTracingGameScreen>
    with SingleTickerProviderStateMixin {
  late LetterTracingDef _def;
  int _nextDot = 0;
  int _mistakes = 0;
  bool _complete = false;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  late FlutterTts _tts;
  late AudioPlayer _tapPlayer;
  late AudioPlayer _rewardPlayer;

  static const double _tapRadius = 36.0;

  @override
  void initState() {
    super.initState();
    _def = letterDef(widget.letter);

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut);

    _tts = FlutterTts()..setSpeechRate(0.45);
    _tapPlayer = AudioPlayer();
    _rewardPlayer = AudioPlayer();
    _initAudio();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tts.speak('Trace the letter ${_def.letter}! ${_def.letter} is for ${_def.word}!');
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

  void _onTapCanvas(Offset tapPos, Size canvasSize) {
    if (_complete) return;
    for (int i = 0; i < _def.waypoints.length; i++) {
      final dotPos = Offset(
        _def.waypoints[i].dx * canvasSize.width,
        _def.waypoints[i].dy * canvasSize.height,
      );
      if ((tapPos - dotPos).distance <= _tapRadius) {
        if (i == _nextDot) {
          HapticFeedback.lightImpact();
          _tapPlayer.seek(Duration.zero);
          _tapPlayer.play();
          setState(() => _nextDot++);
          if (_nextDot >= _def.waypoints.length) _finish();
        } else {
          _mistakes++;
          HapticFeedback.mediumImpact();
          _tts.speak('Tap dot ${_nextDot + 1}!');
        }
        return;
      }
    }
  }

  void _finish() {
    if (_complete) return;
    setState(() => _complete = true);
    final stars = calcTracingStars(_mistakes);
    ref.read(letterTracingProvider.notifier)
        .completeLetter(widget.letter, stars);
    _rewardPlayer.seek(Duration.zero);
    _rewardPlayer.play();
    _tts.speak(
        '${_def.letter}! ${_def.letter} is for ${_def.word}! ${_def.wordEmoji}');
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _showResult(stars);
    });
  }

  void _showResult(int stars) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ResultDialog(
        def: _def,
        stars: stars,
        mistakes: _mistakes,
        onNext: () {
          Navigator.of(context).pop();
          // Go to next letter in alphabet
          final currentIdx =
              kLetterDefs.indexWhere((d) => d.letter == widget.letter);
          final nextIdx = currentIdx + 1;
          if (nextIdx < kLetterDefs.length) {
            context.pushReplacement(AppRoutes.letterTracePlay,
                extra: kLetterDefs[nextIdx].letter);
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
            colors: [Color(0xFF1A1040), Color(0xFF2E1065), Color(0xFF6D28D9)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _LetterHeader(
                def: _def,
                mistakes: _mistakes,
                nextDot: _nextDot,
                total: _def.waypoints.length,
                onBack: () => context.pop(),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = constraints.biggest;
                    return GestureDetector(
                      onTapDown: (d) =>
                          _onTapCanvas(d.localPosition, size),
                      child: AnimatedBuilder(
                        animation: _pulse,
                        builder: (_, __) => CustomPaint(
                          size: size,
                          painter: _LetterDotPainter(
                            def: _def,
                            nextDot: _nextDot,
                            pulse: _pulse.value,
                            complete: _complete,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _complete
                    ? Text(
                        '${_def.letter} is for ${_def.word}! ${_def.wordEmoji}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700),
                      )
                    : Text(
                        'Tap dot ${_nextDot + 1} to trace ${_def.letter}',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 14,
                            fontWeight: FontWeight.w600),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Letter + dot painter ──────────────────────────────────────────────────────

class _LetterDotPainter extends CustomPainter {
  const _LetterDotPainter({
    required this.def,
    required this.nextDot,
    required this.pulse,
    required this.complete,
  });

  final LetterTracingDef def;
  final int nextDot;
  final double pulse;
  final bool complete;

  static const double _r = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    // ── Ghost letter (large, faded) ─────────────────────────────────────────
    final tp = TextPainter(
      text: TextSpan(
        text: def.letter,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.08),
          fontSize: size.height * 0.72,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width);
    tp.paint(
      canvas,
      Offset(
        (size.width - tp.width) / 2,
        (size.height - tp.height) / 2,
      ),
    );

    // ── Connecting lines ────────────────────────────────────────────────────
    final linePaint = Paint()
      ..color = const Color(0xFFA78BFA).withValues(alpha: 0.9)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < nextDot - 1; i++) {
      canvas.drawLine(
        Offset(def.waypoints[i].dx * size.width,
            def.waypoints[i].dy * size.height),
        Offset(def.waypoints[i + 1].dx * size.width,
            def.waypoints[i + 1].dy * size.height),
        linePaint,
      );
    }
    if (complete && def.closeShape && def.waypoints.length > 2) {
      canvas.drawLine(
        Offset(def.waypoints.last.dx * size.width,
            def.waypoints.last.dy * size.height),
        Offset(def.waypoints.first.dx * size.width,
            def.waypoints.first.dy * size.height),
        linePaint,
      );
    }

    // ── Dots ────────────────────────────────────────────────────────────────
    for (int i = 0; i < def.waypoints.length; i++) {
      final pos = Offset(
          def.waypoints[i].dx * size.width,
          def.waypoints[i].dy * size.height);
      final done = i < nextDot;
      final isNext = i == nextDot && !complete;

      if (isNext) {
        canvas.drawCircle(
          pos,
          _r + 8 + pulse * 8,
          Paint()
            ..color = const Color(0xFF8B5CF6)
                .withValues(alpha: 0.18 + pulse * 0.14),
        );
      }

      canvas.drawCircle(
        pos,
        _r,
        Paint()
          ..color = done
              ? const Color(0xFF7C3AED)
              : isNext
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.20),
      );
      canvas.drawCircle(
        pos,
        _r,
        Paint()
          ..color = done
              ? Colors.white.withValues(alpha: 0.5)
              : isNext
                  ? const Color(0xFF8B5CF6)
                  : Colors.white.withValues(alpha: 0.30)
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );

      final numPainter = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            color: done
                ? Colors.white.withValues(alpha: 0.85)
                : isNext
                    ? const Color(0xFF7C3AED)
                    : Colors.white.withValues(alpha: 0.55),
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      numPainter.paint(
          canvas, pos - Offset(numPainter.width / 2, numPainter.height / 2));
    }
  }

  @override
  bool shouldRepaint(_LetterDotPainter old) =>
      old.nextDot != nextDot || old.pulse != pulse || old.complete != complete;
}

// ── Header ────────────────────────────────────────────────────────────────────

class _LetterHeader extends StatelessWidget {
  const _LetterHeader({
    required this.def,
    required this.mistakes,
    required this.nextDot,
    required this.total,
    required this.onBack,
  });
  final LetterTracingDef def;
  final int mistakes, nextDot, total;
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
                border:
                    Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Letter Tracing ✏️',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 11)),
              Text(
                '${def.letter} is for ${def.word} ${def.wordEmoji}',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: List.generate(3, (i) {
              final filled = i < (3 - mistakes.clamp(0, 3));
              return Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Icon(
                  filled
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: filled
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
              border:
                  Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: Text(
              '$nextDot / $total',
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

// ── Result dialog ─────────────────────────────────────────────────────────────

class _ResultDialog extends StatefulWidget {
  const _ResultDialog({
    required this.def,
    required this.stars,
    required this.mistakes,
    required this.onNext,
    required this.onBack,
  });
  final LetterTracingDef def;
  final int stars, mistakes;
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
              colors: [Color(0xFF1A1040), Color(0xFF4C1D95)],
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
              // Letter badge
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3), width: 2),
                ),
                child: Center(
                  child: Text(widget.def.letter,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${widget.def.letter} is for ${widget.def.word}!',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900),
              ),
              Text(widget.def.wordEmoji,
                  style: const TextStyle(fontSize: 40)),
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
                            : Colors.white.withValues(alpha: 0.25),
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
                      '${widget.mistakes} mistake${widget.mistakes == 1 ? '' : 's'}',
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
                  label: const Text('Next Letter',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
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
                label: const Text('All Letters',
                    style: TextStyle(
                        color: Colors.white54, fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
