import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../routes/app_router.dart';
import 'math_challenge_provider.dart';
import 'math_provider.dart';

// ── Bubble colors (one per answer slot) ──────────────────────────────────────
const _bubbleColors = [
  Color(0xFF06B6D4), // teal
  Color(0xFFF97316), // orange
  Color(0xFF8B5CF6), // purple
  Color(0xFF10B981), // green
];

// ── Quiz screen ───────────────────────────────────────────────────────────────

class MathQuizScreen extends ConsumerStatefulWidget {
  const MathQuizScreen({super.key, required this.stageIdx});
  final int stageIdx;

  @override
  ConsumerState<MathQuizScreen> createState() => _MathQuizScreenState();
}

class _MathQuizScreenState extends ConsumerState<MathQuizScreen>
    with SingleTickerProviderStateMixin {
  late List<MathQuestion> _questions;
  late List<List<int>> _choices;
  int _qIdx = 0;
  int _mistakes = 0;
  int? _selectedAnswer;
  bool _answered = false;
  bool _shaking = false;
  bool _pendingAdvance = false;

  late FlutterTts _tts;
  late AudioPlayer _tapPlayer;
  late AudioPlayer _rewardPlayer;
  late AnimationController _shakeCtrl;
  late Animation<double> _shakeAnim;

  MathQuestion get _q => _questions[_qIdx];
  List<int> get _currentChoices => _choices[_qIdx];

  @override
  void initState() {
    super.initState();
    _questions = questionsForStage(widget.stageIdx);
    final rng = math.Random(widget.stageIdx * 99 + 13);
    _choices = [for (final q in _questions) buildChoices(q.answer, rng)];

    _tts = FlutterTts()..setSpeechRate(0.45);
    _tts.setCompletionHandler(() {
      if (mounted && _pendingAdvance) {
        _pendingAdvance = false;
        _nextQuestion();
      }
    });
    _tapPlayer = AudioPlayer();
    _rewardPlayer = AudioPlayer();
    _initAudio();

    _shakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 380));
    _shakeAnim = Tween<double>(begin: 0, end: 1).animate(_shakeCtrl);

    WidgetsBinding.instance.addPostFrameCallback((_) => _speakQuestion());
  }

  Future<void> _initAudio() async {
    try {
      await _tapPlayer.setAsset('assets/audio/tap-sound.mp3');
      await _rewardPlayer.setAsset('assets/audio/rewards-sound.mp3');
    } catch (_) {}
  }

  @override
  void dispose() {
    _tts.stop();
    _tapPlayer.dispose();
    _rewardPlayer.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _speakQuestion() {
    final q = _q;
    final opWord = switch (q.op) {
      MathOp.add      => 'plus',
      MathOp.subtract => 'minus',
      MathOp.multiply => 'times',
      MathOp.divide   => 'divided by',
    };
    _tts.speak('What is ${q.a} $opWord ${q.b}?');
  }

  void _onChoiceTap(int choiceIdx) {
    if (_answered) return;
    HapticFeedback.lightImpact();
    _tapPlayer.seek(Duration.zero);
    _tapPlayer.play();

    final chosen = _currentChoices[choiceIdx];
    setState(() {
      _selectedAnswer = choiceIdx;
      _answered = true;
    });

    if (chosen == _q.answer) {
      _pendingAdvance = true;
      _tts.speak('Correct! Great job!');
    } else {
      _mistakes++;
      HapticFeedback.mediumImpact();
      _tts.speak('Try again!');
      _shakeCtrl.forward(from: 0).then((_) {
        if (!mounted) return;
        setState(() {
          _shaking = false;
          _answered = false;
          _selectedAnswer = null;
        });
      });
      setState(() => _shaking = true);
    }
  }

  void _nextQuestion() {
    if (!mounted) return;
    if (_qIdx >= _questions.length - 1) {
      _finish();
    } else {
      setState(() {
        _qIdx++;
        _answered = false;
        _selectedAnswer = null;
      });
      _speakQuestion();
    }
  }

  void _finish() {
    final stars = calcMathStars(_mistakes);
    ref.read(mathChallengeProvider.notifier).completeStage(widget.stageIdx, stars);
    _rewardPlayer.seek(Duration.zero);
    _rewardPlayer.play();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _showResult(stars);
    });
  }

  void _showResult(int stars) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ResultDialog(
        stageIdx: widget.stageIdx,
        stars: stars,
        mistakes: _mistakes,
        onNext: () {
          Navigator.of(context).pop();
          final nextIdx =
              ref.read(mathChallengeProvider.notifier).nextStageIndex();
          if (nextIdx < kMathStageCount) {
            context.pushReplacement(AppRoutes.mathQuiz, extra: nextIdx);
          } else {
            context.pop();
          }
        },
        onMap: () {
          Navigator.of(context).pop();
          context.pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chapter = kMathChapters.firstWhere(
        (c) => widget.stageIdx >= c.startIdx && widget.stageIdx <= c.endIdx);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/underseabg.png', fit: BoxFit.cover),
          Container(color: Colors.black.withValues(alpha: 0.35)),
          const _FloatingFish(),
          SafeArea(
            child: Column(
              children: [
                _QuizHeader(
                  chapter: chapter,
                  stageIdx: widget.stageIdx,
                  qIdx: _qIdx,
                  total: _questions.length,
                  mistakes: _mistakes,
                  onBack: () => context.pop(),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _EquationCard(
                        question: _q,
                        shaking: _shaking,
                        shakeAnim: _shakeAnim,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: _AnswerGrid(
                    choices: _currentChoices,
                    correctAnswer: _q.answer,
                    selectedIdx: _selectedAnswer,
                    answered: _answered,
                    onTap: _onChoiceTap,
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

// ── Header ────────────────────────────────────────────────────────────────────

class _QuizHeader extends StatelessWidget {
  const _QuizHeader({
    required this.chapter,
    required this.stageIdx,
    required this.qIdx,
    required this.total,
    required this.mistakes,
    required this.onBack,
  });
  final MathChapterDef chapter;
  final int stageIdx, qIdx, total, mistakes;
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
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${chapter.emoji} ${chapter.name}',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7), fontSize: 11),
              ),
              Text(
                stageTitle(stageIdx),
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
            ],
          ),
          const Spacer(),
          // Hearts (lives)
          Row(
            children: List.generate(3, (i) {
              final filled = i < (3 - mistakes.clamp(0, 3));
              return Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Icon(
                  filled ? Icons.favorite_rounded : Icons.favorite_border_rounded,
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
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Text(
              '${qIdx + 1} / $total',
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

// ── Equation card ─────────────────────────────────────────────────────────────

class _EquationCard extends StatelessWidget {
  const _EquationCard({
    required this.question,
    required this.shaking,
    required this.shakeAnim,
  });
  final MathQuestion question;
  final bool shaking;
  final Animation<double> shakeAnim;

  bool get _showFish =>
      (question.op == MathOp.add || question.op == MathOp.subtract) &&
      question.a <= 8 &&
      question.b <= 8;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: shakeAnim,
      builder: (_, child) {
        final dx =
            shaking ? math.sin(shakeAnim.value * math.pi * 5) * 10 : 0.0;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_showFish) ...[
              _FishRow(count: question.a),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  question.symbol,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 30,
                      fontWeight: FontWeight.bold),
                ),
              ),
              _FishRow(count: question.b),
              const SizedBox(height: 18),
            ],
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${question.a}  ${question.symbol}  ${question.b}  =  ?',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  shadows: [Shadow(color: Colors.black45, blurRadius: 8)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FishRow extends StatelessWidget {
  const _FishRow({required this.count});
  final int count;
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 2,
      alignment: WrapAlignment.center,
      children: List.generate(
        count.clamp(0, 8),
        (i) => Image.asset(kFishImages[i % kFishImages.length],
            width: 52, height: 52),
      ),
    );
  }
}

// ── Answer grid ───────────────────────────────────────────────────────────────

class _AnswerGrid extends StatelessWidget {
  const _AnswerGrid({
    required this.choices,
    required this.correctAnswer,
    required this.selectedIdx,
    required this.answered,
    required this.onTap,
  });
  final List<int> choices;
  final int correctAnswer;
  final int? selectedIdx;
  final bool answered;
  final void Function(int) onTap;

  Widget _choice(int i) => _BubbleChoice(
        value: choices[i],
        color: _bubbleColors[i],
        index: i,
        isCorrect: choices[i] == correctAnswer,
        isSelected: selectedIdx == i,
        answered: answered,
        onTap: () => onTap(i),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 76,
          child: Row(
            children: [
              Expanded(child: _choice(0)),
              const SizedBox(width: 12),
              Expanded(child: _choice(1)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 76,
          child: Row(
            children: [
              Expanded(child: _choice(2)),
              const SizedBox(width: 12),
              Expanded(child: _choice(3)),
            ],
          ),
        ),
      ],
    );
  }
}

class _BubbleChoice extends StatefulWidget {
  const _BubbleChoice({
    required this.value,
    required this.color,
    required this.index,
    required this.isCorrect,
    required this.isSelected,
    required this.answered,
    required this.onTap,
  });
  final int value;
  final Color color;
  final int index;
  final bool isCorrect, isSelected, answered;
  final VoidCallback onTap;

  @override
  State<_BubbleChoice> createState() => _BubbleChoiceState();
}

class _BubbleChoiceState extends State<_BubbleChoice>
    with TickerProviderStateMixin {
  late AnimationController _pressCtrl;
  late Animation<double> _pressScale;
  late AnimationController _idleCtrl;
  late Animation<double> _idleScale;
  late Animation<double> _idleGlow;

  @override
  void initState() {
    super.initState();

    _pressCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 140));
    _pressScale = Tween<double>(begin: 1.0, end: 0.87)
        .animate(CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOut));

    _idleCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1900))
      ..repeat(reverse: true);
    _idleCtrl.value = (widget.index * 0.26) % 1.0;
    _idleScale = Tween<double>(begin: 1.0, end: 1.05)
        .animate(CurvedAnimation(parent: _idleCtrl, curve: Curves.easeInOut));
    _idleGlow = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _idleCtrl, curve: Curves.easeInOut));
  }

  @override
  void didUpdateWidget(covariant _BubbleChoice old) {
    super.didUpdateWidget(old);
    if (widget.answered && !old.answered) _idleCtrl.stop();
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    _idleCtrl.dispose();
    super.dispose();
  }

  Color get _bg {
    if (!widget.answered) return widget.color;
    if (widget.isCorrect) return const Color(0xFF10B981);
    if (widget.isSelected) return const Color(0xFFEF4444);
    return widget.color.withValues(alpha: 0.28);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _pressCtrl.forward(),
      onTapUp: (_) {
        _pressCtrl.reverse();
        if (!widget.answered) widget.onTap();
      },
      onTapCancel: () => _pressCtrl.reverse(),
      child: AnimatedBuilder(
        animation: Listenable.merge([_pressCtrl, _idleCtrl]),
        builder: (_, __) {
          final scale = _pressScale.value * _idleScale.value;
          final glow = widget.answered ? 0.0 : _idleGlow.value;
          return Transform.scale(
            scale: scale,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(_bg, Colors.white, 0.18)!,
                    _bg,
                    Color.lerp(_bg, Colors.black, 0.22)!,
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
                border: Border.all(
                  color: widget.answered && widget.isCorrect
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.40),
                  width: widget.answered && widget.isCorrect ? 2.5 : 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _bg.withValues(alpha: 0.30 + glow * 0.40),
                    blurRadius: 10 + glow * 16,
                    spreadRadius: glow * 4,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.10),
                    blurRadius: 3,
                    offset: const Offset(-1, -1),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Shine streak top-left
                  Positioned(
                    top: 8,
                    left: 12,
                    child: Container(
                      width: 30,
                      height: 9,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  // Number
                  Text(
                    '${widget.value}',
                    style: TextStyle(
                      color: widget.answered &&
                              !widget.isCorrect &&
                              !widget.isSelected
                          ? Colors.white.withValues(alpha: 0.30)
                          : Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      shadows: const [
                        Shadow(color: Colors.black45, blurRadius: 6),
                      ],
                    ),
                  ),
                  // Correct tick
                  if (widget.answered && widget.isCorrect)
                    Positioned(
                      bottom: 8,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                            color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.check_rounded,
                            color: Color(0xFF10B981), size: 12),
                      ),
                    ),
                  // Wrong X
                  if (widget.answered && widget.isSelected && !widget.isCorrect)
                    Positioned(
                      bottom: 8,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                            color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.close_rounded,
                            color: Color(0xFFEF4444), size: 12),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Floating fish ─────────────────────────────────────────────────────────────

class _FloatingFish extends StatefulWidget {
  const _FloatingFish();
  @override
  State<_FloatingFish> createState() => _FloatingFishState();
}

class _FloatingFishState extends State<_FloatingFish>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late List<_FishData> _fish;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(42);
    _fish = List.generate(
      6,
      (i) => _FishData(
        x: rng.nextDouble(),
        y: 0.1 + rng.nextDouble() * 0.7,
        phase: rng.nextDouble() * math.pi * 2,
        fishIdx: i % kFishImages.length,
        size: 28.0 + rng.nextDouble() * 18,
        flipped: rng.nextBool(),
      ),
    );
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 4))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t = _ctrl.value * math.pi * 2;
        return Stack(
          children: _fish.map((f) {
            final dy = math.sin(t + f.phase) * 8;
            return Positioned(
              left: f.x * size.width - f.size / 2,
              top: f.y * size.height + dy,
              child: Opacity(
                opacity: 0.18,
                child: Transform.flip(
                  flipX: f.flipped,
                  child: Image.asset(kFishImages[f.fishIdx],
                      width: f.size, height: f.size),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _FishData {
  const _FishData({
    required this.x,
    required this.y,
    required this.phase,
    required this.fishIdx,
    required this.size,
    required this.flipped,
  });
  final double x, y, phase, size;
  final int fishIdx;
  final bool flipped;
}

// ── Result dialog ─────────────────────────────────────────────────────────────

class _ResultDialog extends StatefulWidget {
  const _ResultDialog({
    required this.stageIdx,
    required this.stars,
    required this.mistakes,
    required this.onNext,
    required this.onMap,
  });
  final int stageIdx, stars, mistakes;
  final VoidCallback onNext, onMap;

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
    final chapter = kMathChapters.firstWhere(
        (c) => widget.stageIdx >= c.startIdx && widget.stageIdx <= c.endIdx);
    final xp = widget.stars == 3 ? 15 : widget.stars == 2 ? 10 : 5;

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
              colors: [Color(0xFF0C2340), Color(0xFF0A3D4A)],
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
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${chapter.emoji} ${chapter.name} · ${stageTitle(widget.stageIdx)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.stars == 3 ? '🎉' : widget.stars == 2 ? '👍' : '💪',
                style: const TextStyle(fontSize: 56),
              ),
              const SizedBox(height: 8),
              Text(
                widget.stars == 3
                    ? 'Perfect!'
                    : widget.stars == 2
                        ? 'Well done!'
                        : 'Good try!',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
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
                    Text(
                      '+$xp XP',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16),
                    ),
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
                  label: const Text('Next Stage',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF06B6D4),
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
                onPressed: widget.onMap,
                icon: const Icon(Icons.map_rounded,
                    color: Colors.white54, size: 18),
                label: const Text('Back to Map',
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
