import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

import 'package:go_router/go_router.dart';

import '../../routes/app_router.dart';
import 'math_provider.dart';

// ── Main screen ─────────────────────────────────────────────────────────────

class MathScreen extends ConsumerStatefulWidget {
  const MathScreen({super.key});

  @override
  ConsumerState<MathScreen> createState() => _MathScreenState();
}

class _MathScreenState extends ConsumerState<MathScreen>
    with TickerProviderStateMixin {
  static const _questions = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];

  int _currentIndex = 0;
  final Set<int> _tappedFish = {};
  bool _showCelebration = false;
  bool _allDone = false;
  bool _showVideoPlayer = false;
  bool _busy = false;

  final GlobalKey _boxKey = GlobalKey();
  final List<GlobalKey> _fishKeys = List.generate(10, (_) => GlobalKey());
  final List<_FlyingFishData> _flyingFish = [];

  late FlutterTts _tts;
  late AudioPlayer _popPlayer;
  late AudioPlayer _rewardPlayer;

  int get _target => _questions[_currentIndex];

  @override
  void initState() {
    super.initState();
    _tts = FlutterTts();
    _tts.setSpeechRate(0.45);

    _popPlayer = AudioPlayer();
    _rewardPlayer = AudioPlayer();
    _initAudio();

    WidgetsBinding.instance.addPostFrameCallback((_) => _speakPrompt());
  }

  Future<void> _initAudio() async {
    try {
      await _popPlayer.setAsset('assets/audio/bublepopsound.mp3');
      await _rewardPlayer.setAsset('assets/audio/rewards-sound.mp3');
    } catch (_) {}
  }

  @override
  void dispose() {
    _tts.stop();
    _popPlayer.dispose();
    _rewardPlayer.dispose();
    super.dispose();
  }

  Future<void> _speakPrompt() async {
    final word = kNumberWords[_target] ?? '$_target';
    await _tts.speak('Put $_target fish in the box! $_target is $word!');
  }

  void _onBubblePop() {
    _popPlayer.seek(Duration.zero);
    _popPlayer.play();
  }

  void _tapFish(int i) {
    if (_busy || _tappedFish.contains(i)) return;
    HapticFeedback.lightImpact();
    _startFlyAnimation(i);
    setState(() => _tappedFish.add(i));
    final count = _tappedFish.length;
    final word = kNumberWords[count] ?? '$count';
    _tts.speak(word);
    if (count == _target) _onAllFished();
  }

  void _startFlyAnimation(int i) {
    if (i >= _fishKeys.length) return;
    final fishCtx = _fishKeys[i].currentContext;
    final boxCtx = _boxKey.currentContext;
    if (fishCtx == null || boxCtx == null) return;
    final fishBox = fishCtx.findRenderObject() as RenderBox?;
    final boxBox = boxCtx.findRenderObject() as RenderBox?;
    if (fishBox == null || boxBox == null) return;

    final from = fishBox.localToGlobal(
      Offset(fishBox.size.width / 2, fishBox.size.height / 2),
    );
    final to = boxBox.localToGlobal(
      Offset(boxBox.size.width / 2, boxBox.size.height / 2),
    );
    final fishSize = fishBox.size.width;
    final ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    final data = _FlyingFishData(
      imagePath: kFishImages[i % kFishImages.length],
      size: fishSize,
      from: from,
      to: to,
      ctrl: ctrl,
    );
    setState(() => _flyingFish.add(data));
    ctrl.forward().then((_) {
      if (mounted) {
        setState(() {
          _flyingFish.remove(data);
          ctrl.dispose();
        });
      }
    });
  }

  void _clearFlyingFish() {
    for (final fly in _flyingFish) {
      fly.ctrl
        ..stop()
        ..dispose();
    }
    _flyingFish.clear();
  }

  void _onAllFished() {
    if (_busy) return;
    _busy = true;
    ref.read(mathProgressProvider.notifier).markCompleted(_target);

    // Reward sound fires immediately; TTS follows after a short gap
    _rewardPlayer.seek(Duration.zero);
    _rewardPlayer.play();
    final word = kNumberWords[_target] ?? '$_target';
    Future.delayed(const Duration(milliseconds: 700), () {
      _tts.speak('Amazing! You counted to $_target! $word!');
    });

    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _showCelebration = true);
    });
  }

  void _nextQuestion() {
    _clearFlyingFish();
    if (_currentIndex == _questions.length - 1) {
      _tts.speak('Amazing! You finished all the numbers! You are a star!');
      setState(() {
        _showCelebration = false;
        _tappedFish.clear();
        _busy = false;
        _allDone = true;
      });
      return;
    }
    setState(() {
      _showCelebration = false;
      _tappedFish.clear();
      _busy = false;
      _currentIndex++;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakPrompt());
  }

  void _playAgain() {
    _clearFlyingFish();
    setState(() {
      _allDone = false;
      _showVideoPlayer = false;
      _currentIndex = 0;
      _tappedFish.clear();
      _busy = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakPrompt());
  }

  @override
  Widget build(BuildContext context) {
    final completed = ref.watch(mathProgressProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Ocean background
          Image.asset(
            'assets/images/math/underthesee_bg.jpg',
            fit: BoxFit.cover,
          ),
          // 2. Subtle dark tint
          Container(color: Colors.black.withValues(alpha: 0.18)),
          // 3. Bubbles (behind game UI, pass pop-sound callback)
          _BubbleLayer(onPop: _onBubblePop),
          // 4. Game UI
          SafeArea(
            child: Column(
              children: [
                _MathAppBar(
                  completed: completed.length,
                  total: _questions.length,
                ),
                _ProgressDots(
                  questions: _questions,
                  completed: completed,
                  currentIndex: _currentIndex,
                ),
                const SizedBox(height: 6),
                _NumberPrompt(target: _target),
                Expanded(
                  child: _FishPlayArea(
                    target: _target,
                    tappedFish: _tappedFish,
                    onTapFish: _tapFish,
                    fishKeys: _fishKeys,
                  ),
                ),
                _BoxSection(
                  inBox: _tappedFish.length,
                  target: _target,
                  boxKey: _boxKey,
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          // 5. Flying fish overlay
          for (final fly in _flyingFish) _FlyingFishWidget(data: fly),
          // 6. Per-number celebration overlay
          if (_showCelebration)
            _CelebrationOverlay(
              target: _target,
              onContinue: _nextQuestion,
            ),
          // 7. All-done reward screen (all 10 numbers completed)
          if (_allDone && !_showVideoPlayer)
            _AllDoneOverlay(
              onPlayVideo: () => setState(() => _showVideoPlayer = true),
              onPlayAgain: _playAgain,
              onExit: () => Navigator.of(context).pop(),
            ),
          // 7. Full-screen counting video
          if (_showVideoPlayer)
            _CountingVideoPlayer(
              onClose: () => setState(() => _showVideoPlayer = false),
            ),
        ],
      ),
    );
  }
}

// ── App bar ──────────────────────────────────────────────────────────────────

class _MathAppBar extends StatelessWidget {
  const _MathAppBar({required this.completed, required this.total});
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
            ),
          ),
          const Text(
            'Math Magic 🐠',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
              border:
                  Border.all(color: Colors.white.withValues(alpha: 0.4)),
            ),
            child: Text(
              '$completed / $total ⭐',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _MathAdventureBtn(onTap: () => context.push(AppRoutes.mathMap)),
        ],
      ),
    );
  }
}

// ── Go Adventure button (pulsing + tooltip) ───────────────────────────────────

class _MathAdventureBtn extends StatefulWidget {
  const _MathAdventureBtn({required this.onTap});
  final VoidCallback onTap;
  @override
  State<_MathAdventureBtn> createState() => _MathAdventureBtnState();
}

class _MathAdventureBtnState extends State<_MathAdventureBtn>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _glow = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Tap to enter the Math challenge map and earn stars!',
      preferBelow: false,
      triggerMode: TooltipTriggerMode.longPress,
      decoration: BoxDecoration(
        color: const Color(0xFF0C2340),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      textStyle: const TextStyle(color: Colors.white, fontSize: 13),
      child: AnimatedBuilder(
        animation: _glow,
        builder: (_, child) => Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.white
                    .withValues(alpha: 0.12 + _glow.value * 0.22),
                blurRadius: 6 + _glow.value * 10,
                spreadRadius: _glow.value * 2,
              ),
            ],
          ),
          child: child,
        ),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.explore_rounded, size: 14, color: Colors.white),
                SizedBox(width: 5),
                Text('Go Adventure',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
                SizedBox(width: 4),
                // Amber dot — visual hint that this is interactive
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFFFBBF24),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: Color(0xFFFBBF24),
                          blurRadius: 4,
                          spreadRadius: 1),
                    ],
                  ),
                  child: SizedBox(width: 7, height: 7),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Progress dots (1–10) ─────────────────────────────────────────────────────

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({
    required this.questions,
    required this.completed,
    required this.currentIndex,
  });
  final List<int> questions;
  final Set<int> completed;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (int i = 0; i < questions.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              width: i == currentIndex ? 30 : 22,
              height: 22,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                color: completed.contains(questions[i])
                    ? const Color(0xFF10B981)
                    : i == currentIndex
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.25),
                border: i == currentIndex
                    ? Border.all(color: Colors.white, width: 2)
                    : null,
                boxShadow: i == currentIndex
                    ? [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.4),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  '${questions[i]}',
                  style: TextStyle(
                    color: i == currentIndex
                        ? const Color(0xFF1E3A5F)
                        : Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Number prompt card ───────────────────────────────────────────────────────

class _NumberPrompt extends StatelessWidget {
  const _NumberPrompt({required this.target});
  final int target;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF0369A1).withValues(alpha: 0.88),
              const Color(0xFF0EA5E9).withValues(alpha: 0.88),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: Colors.white.withValues(alpha: 0.4), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$target',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 68,
                fontWeight: FontWeight.bold,
                height: 1.0,
                shadows: [Shadow(color: Colors.black38, blurRadius: 8)],
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Put',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 15),
                ),
                Text(
                  '$target fish',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'in the box!',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 15),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Fish play area ───────────────────────────────────────────────────────────

class _FishPlayArea extends StatelessWidget {
  const _FishPlayArea({
    required this.target,
    required this.tappedFish,
    required this.onTapFish,
    this.fishKeys,
  });
  final int target;
  final Set<int> tappedFish;
  final void Function(int) onTapFish;
  final List<GlobalKey>? fishKeys;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: LayoutBuilder(builder: (context, constraints) {
        // At most 5 per row; first row gets ceil(n/2) for ≥6 fish
        final rowCount = target <= 5 ? 1 : 2;
        final firstRowCount = rowCount == 1 ? target : (target + 1) ~/ 2;
        final secondRowCount = target - firstRowCount;
        final spacing = (firstRowCount - 1) * 10.0;
        final containerInnerW = constraints.maxWidth - 32; // 16px padding each side
        final fishSize = ((containerInnerW - spacing) / firstRowCount)
            .clamp(48.0, 92.0);

        Widget fishItem(int i) => _FishItem(
              key: ValueKey('fish_${target}_$i'),
              index: i,
              imagePath: kFishImages[i % kFishImages.length],
              tapped: tappedFish.contains(i),
              size: fishSize,
              onTap: () => onTapFish(i),
              posKey: (fishKeys != null && i < fishKeys!.length)
                  ? fishKeys![i]
                  : null,
            );

        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int i = 0; i < firstRowCount; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    fishItem(i),
                  ],
                ],
              ),
              if (secondRowCount > 0) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = firstRowCount; i < target; i++) ...[
                      if (i > firstRowCount) const SizedBox(width: 10),
                      fishItem(i),
                    ],
                  ],
                ),
              ],
            ],
          ),
        );
      }),
    );
  }
}

// Each fish hovers up-down and shrinks away when tapped
class _FishItem extends StatefulWidget {
  const _FishItem({
    super.key,
    required this.index,
    required this.imagePath,
    required this.tapped,
    required this.size,
    required this.onTap,
    this.posKey,
  });
  final int index;
  final String imagePath;
  final bool tapped;
  final double size;
  final VoidCallback onTap;
  final GlobalKey? posKey;

  @override
  State<_FishItem> createState() => _FishItemState();
}

class _FishItemState extends State<_FishItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _hover;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      // Stagger starting phase so fish don't all bob together
      value: (widget.index * 0.29) % 1.0,
    )..repeat(reverse: true);

    _hover = Tween<double>(begin: -7.0, end: 7.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void didUpdateWidget(covariant _FishItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tapped && !oldWidget.tapped) _ctrl.stop();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.tapped ? null : widget.onTap,
      child: Visibility(
        visible: !widget.tapped,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: AnimatedBuilder(
          animation: _hover,
          builder: (_, child) => Transform.translate(
            offset: Offset(0, _hover.value),
            child: child,
          ),
          child: SizedBox(
            key: widget.posKey,
            width: widget.size,
            height: widget.size,
            child: Image.asset(
              widget.imagePath,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.set_meal_rounded,
                color: Colors.white70,
                size: 40,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Box section ──────────────────────────────────────────────────────────────

class _BoxSection extends StatelessWidget {
  const _BoxSection({
    required this.inBox,
    required this.target,
    this.boxKey,
  });
  final int inBox;
  final int target;
  final GlobalKey? boxKey;

  @override
  Widget build(BuildContext context) {
    final done = inBox == target;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          decoration: BoxDecoration(
            color: done
                ? const Color(0xFF10B981).withValues(alpha: 0.9)
                : Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: done
                  ? const Color(0xFF10B981)
                  : Colors.white.withValues(alpha: 0.4),
              width: 1.5,
            ),
          ),
          child: Text(
            done ? '$inBox / $target  ✓' : '$inBox / $target',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
              shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          key: boxKey,
          height: 90,
          child: Image.asset(
            'assets/images/math/box.jpg',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber, width: 2),
              ),
              child: const Icon(Icons.inbox_rounded,
                  color: Colors.amber, size: 48),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Celebration overlay ──────────────────────────────────────────────────────

class _CelebrationOverlay extends StatefulWidget {
  const _CelebrationOverlay({
    required this.target,
    required this.onContinue,
  });
  final int target;
  final VoidCallback onContinue;

  @override
  State<_CelebrationOverlay> createState() => _CelebrationOverlayState();
}

class _CelebrationOverlayState extends State<_CelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _fade;
  late List<_SparkleParticle> _sparkles;

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    _sparkles = List.generate(16, (_) => _SparkleParticle(rng));
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut);
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    Future.delayed(const Duration(milliseconds: 2800), () {
      if (mounted) widget.onContinue();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final word = kNumberWords[widget.target] ?? '${widget.target}';
    return GestureDetector(
      onTap: widget.onContinue,
      child: Container(
        color: Colors.black.withValues(alpha: 0.55),
        child: LayoutBuilder(builder: (context, constraints) {
          final cx = constraints.maxWidth / 2;
          final cy = constraints.maxHeight / 2;
          return AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) => Stack(
              children: [
                for (final s in _sparkles)
                  Positioned(
                    left: cx + s.dx * _ctrl.value * 170 - s.size / 2,
                    top: cy + s.dy * _ctrl.value * 170 - s.size / 2,
                    child: Opacity(
                      opacity:
                          (1.0 - _ctrl.value * 1.2).clamp(0.0, 1.0),
                      child: Text(
                        s.emoji,
                        style: TextStyle(fontSize: s.size),
                      ),
                    ),
                  ),
                Center(
                  child: ScaleTransition(
                    scale: _scale,
                    child: FadeTransition(
                      opacity: _fade,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 32),
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF0369A1),
                              Color(0xFF7C3AED),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.5),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.45),
                              blurRadius: 30,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🎉',
                                style: TextStyle(fontSize: 52)),
                            const SizedBox(height: 6),
                            const Text(
                              'Amazing!',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'You counted to ${widget.target}!',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              word.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.yellowAccent,
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 5,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('🌟 +5 XP   ',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15)),
                                  Image.asset(
                                    'assets/images/icons/coin-icon.png',
                                    width: 16,
                                    height: 16,
                                  ),
                                  const Text(' +2',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Tap to continue →',
                              style: TextStyle(
                                color:
                                    Colors.white.withValues(alpha: 0.55),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _SparkleParticle {
  _SparkleParticle(math.Random rng)
      : dx = rng.nextDouble() * 2 - 1,
        dy = rng.nextDouble() * 2 - 1,
        size = 16.0 + rng.nextDouble() * 20.0,
        emoji = _emojis[rng.nextInt(_emojis.length)];

  final double dx;
  final double dy;
  final double size;
  final String emoji;

  static const _emojis = [
    '⭐', '✨', '🌟', '💫', '🐠', '🐟', '🫧', '🎉'
  ];
}

// ── Bubble layer ─────────────────────────────────────────────────────────────

class _BubbleData {
  _BubbleData({
    required this.x,
    required this.phase,
    required this.speed,
    required this.size,
  });

  factory _BubbleData.random(math.Random rng) => _BubbleData(
        x: rng.nextDouble(),
        phase: rng.nextDouble(),
        speed: 0.035 + rng.nextDouble() * 0.07,
        size: 12.0 + rng.nextDouble() * 24.0,
      );

  double x;
  double phase; // 0 = bottom, 1 = top
  double speed;
  double size;

  bool popped = false;
  double popScale = 1.0;
  double popOpacity = 0.0;

  bool get shouldRespawn => popped && popOpacity <= 0;

  void update(double dt) {
    if (popped) {
      popScale += dt * 4.0;
      popOpacity -= dt * 4.0;
    } else {
      phase += dt * speed;
      if (phase >= 1.0) phase = 0.0;
    }
  }
}

class _BubbleLayer extends StatefulWidget {
  const _BubbleLayer({this.onPop});
  final VoidCallback? onPop;

  @override
  State<_BubbleLayer> createState() => _BubbleLayerState();
}

class _BubbleLayerState extends State<_BubbleLayer>
    with SingleTickerProviderStateMixin {
  static const _count = 20;
  late final List<_BubbleData> _bubbles;
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    _bubbles = List.generate(_count, (_) => _BubbleData.random(rng));
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    if (!mounted) return;
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0 || dt > 0.5) return;
    final rng = math.Random();
    for (final b in _bubbles) {
      b.update(dt);
      if (b.shouldRespawn) {
        b.x = rng.nextDouble();
        b.phase = 0.0;
        b.speed = 0.035 + rng.nextDouble() * 0.07;
        b.size = 12.0 + rng.nextDouble() * 24.0;
        b.popped = false;
        b.popScale = 1.0;
        b.popOpacity = 0.0;
      }
    }
    setState(() {});
  }

  void _popBubble(int i) {
    HapticFeedback.selectionClick();
    widget.onPop?.call();
    setState(() {
      _bubbles[i].popped = true;
      _bubbles[i].popScale = 1.0;
      _bubbles[i].popOpacity = 1.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final h = constraints.maxHeight;
      return Stack(
        children: [
          for (int i = 0; i < _bubbles.length; i++)
            _buildBubble(i, w, h),
        ],
      );
    });
  }

  Widget _buildBubble(int i, double w, double h) {
    final b = _bubbles[i];
    final cx = b.x * w;
    final cy = h + b.size - (b.phase * (h + b.size * 2));

    if (b.popped) {
      final opacity = b.popOpacity.clamp(0.0, 1.0);
      final scale = b.popScale;
      final d = b.size * 2 * scale;
      return Positioned(
        left: cx - b.size * scale,
        top: cy - b.size * scale,
        width: d,
        height: d,
        child: IgnorePointer(
          child: Opacity(
            opacity: opacity,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.9),
                  width: math.max(0.5, 2.2 / scale),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Positioned(
      left: cx - b.size,
      top: cy - b.size,
      child: GestureDetector(
        onTap: () => _popBubble(i),
        child: _BubbleCircle(size: b.size),
      ),
    );
  }
}

class _BubbleCircle extends StatelessWidget {
  const _BubbleCircle({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size * 2,
      height: size * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.38, -0.38),
          radius: 1.0,
          colors: [
            Colors.white.withValues(alpha: 0.55),
            Colors.lightBlue.withValues(alpha: 0.07),
            Colors.transparent,
          ],
          stops: const [0.0, 0.4, 1.0],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.5),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.15),
            blurRadius: 4,
          ),
        ],
      ),
    );
  }
}

// ── All-done reward overlay ──────────────────────────────────────────────────

class _AllDoneOverlay extends StatefulWidget {
  const _AllDoneOverlay({
    required this.onPlayVideo,
    required this.onPlayAgain,
    required this.onExit,
  });
  final VoidCallback onPlayVideo;
  final VoidCallback onPlayAgain;
  final VoidCallback onExit;

  @override
  State<_AllDoneOverlay> createState() => _AllDoneOverlayState();
}

class _AllDoneOverlayState extends State<_AllDoneOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late List<_SparkleParticle> _sparkles;

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    _sparkles = List.generate(24, (_) => _SparkleParticle(rng));
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.75),
      child: LayoutBuilder(builder: (context, constraints) {
        final cx = constraints.maxWidth / 2;
        final cy = constraints.maxHeight / 2;
        return AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) => Stack(
            children: [
              // Sparkle burst — bigger and denser than per-number celebration
              for (final s in _sparkles)
                Positioned(
                  left: cx + s.dx * _ctrl.value * 220 - s.size / 2,
                  top: cy + s.dy * _ctrl.value * 220 - s.size / 2,
                  child: Opacity(
                    opacity: (1.0 - _ctrl.value * 0.9).clamp(0.0, 1.0),
                    child: Text(
                      s.emoji,
                      style: TextStyle(fontSize: s.size),
                    ),
                  ),
                ),
              // Card
              Center(
                child: ScaleTransition(
                  scale: _scale,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF065F46), Color(0xFF0369A1)],
                      ),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.5),
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 40,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🏆', style: TextStyle(fontSize: 64)),
                        const SizedBox(height: 8),
                        const Text(
                          'You Did It!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'You counted all the way to 10!',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        // Primary CTA — watch the video
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: widget.onPlayVideo,
                            icon: const Text('🎬',
                                style: TextStyle(fontSize: 22)),
                            label: const Text(
                              'Watch Counting Video!',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF59E0B),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                              elevation: 6,
                              shadowColor: const Color(0xFFF59E0B)
                                  .withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Secondary row — play again | exit home
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton.icon(
                              onPressed: widget.onPlayAgain,
                              icon: const Icon(Icons.replay_rounded,
                                  color: Colors.white70, size: 18),
                              label: const Text(
                                'Play Again',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 14),
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 20,
                              color: Colors.white24,
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 4),
                            ),
                            TextButton.icon(
                              onPressed: widget.onExit,
                              icon: const Icon(Icons.home_rounded,
                                  color: Colors.white70, size: 18),
                              label: const Text(
                                'Go Home',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

// ── Full-screen counting video player ────────────────────────────────────────

class _CountingVideoPlayer extends StatefulWidget {
  const _CountingVideoPlayer({required this.onClose});
  final VoidCallback onClose;

  @override
  State<_CountingVideoPlayer> createState() => _CountingVideoPlayerState();
}

class _CountingVideoPlayerState extends State<_CountingVideoPlayer> {
  late VideoPlayerController _ctrl;
  bool _initialized = false;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _ctrl = VideoPlayerController.asset('assets/video/123-video.mp4')
      ..initialize().then((_) {
        if (mounted) {
          setState(() => _initialized = true);
          _ctrl.setVolume(1.0);
          _ctrl.play();
        }
      });
    _ctrl.addListener(_onVideoUpdate);
  }

  void _onVideoUpdate() {
    if (!mounted) return;
    setState(() {});
    if (_ctrl.value.position >= _ctrl.value.duration &&
        _ctrl.value.duration > Duration.zero) {
      _close();
    }
  }

  void _close() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    widget.onClose();
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onVideoUpdate);
    _ctrl.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final pos = _ctrl.value.position;
    final dur = _ctrl.value.duration;
    final progress = (dur.inMilliseconds > 0 && _initialized)
        ? (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return GestureDetector(
      onTap: () => setState(() => _showControls = !_showControls),
      child: Container(
        color: Colors.black,
        child: Stack(
          children: [
            // Video
            if (_initialized)
              Center(
                child: AspectRatio(
                  aspectRatio: _ctrl.value.aspectRatio,
                  child: VideoPlayer(_ctrl),
                ),
              )
            else
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            // Controls overlay
            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 250),
              child: IgnorePointer(
                ignoring: !_showControls,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black54,
                        Colors.transparent,
                        Colors.black54,
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      children: [
                        // Top bar
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: _close,
                                icon: const Icon(Icons.close_rounded,
                                    color: Colors.white, size: 28),
                              ),
                              const Expanded(
                                child: Text(
                                  '123 Counting Video 🔢',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(width: 48),
                            ],
                          ),
                        ),
                        const Spacer(),
                        // Bottom controls
                        Padding(
                          padding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Seek slider
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 7),
                                  overlayShape: const RoundSliderOverlayShape(
                                      overlayRadius: 14),
                                  trackHeight: 3,
                                  activeTrackColor: const Color(0xFFF59E0B),
                                  inactiveTrackColor:
                                      Colors.white.withValues(alpha: 0.3),
                                  thumbColor: Colors.white,
                                ),
                                child: Slider(
                                  value: progress,
                                  onChanged: (v) {
                                    final ms =
                                        (v * dur.inMilliseconds).round();
                                    _ctrl.seekTo(
                                        Duration(milliseconds: ms));
                                  },
                                ),
                              ),
                              // Time + controls row
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _fmt(pos),
                                    style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12),
                                  ),
                                  const Spacer(),
                                  // -10s
                                  IconButton(
                                    onPressed: () => _ctrl.seekTo(
                                        pos - const Duration(seconds: 10)),
                                    icon: const Icon(Icons.replay_10_rounded,
                                        color: Colors.white, size: 28),
                                  ),
                                  // Play/Pause
                                  IconButton(
                                    onPressed: () => _ctrl.value.isPlaying
                                        ? _ctrl.pause()
                                        : _ctrl.play(),
                                    icon: Icon(
                                      _ctrl.value.isPlaying
                                          ? Icons.pause_circle_filled_rounded
                                          : Icons.play_circle_filled_rounded,
                                      color: Colors.white,
                                      size: 44,
                                    ),
                                  ),
                                  // +10s
                                  IconButton(
                                    onPressed: () => _ctrl.seekTo(
                                        pos + const Duration(seconds: 10)),
                                    icon: const Icon(Icons.forward_10_rounded,
                                        color: Colors.white, size: 28),
                                  ),
                                  const Spacer(),
                                  Text(
                                    _fmt(dur),
                                    style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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

// ── Flying fish animation data ───────────────────────────────────────────────

class _FlyingFishData {
  _FlyingFishData({
    required this.imagePath,
    required this.size,
    required this.from,
    required this.to,
    required this.ctrl,
  });
  final String imagePath;
  final double size;
  final Offset from;
  final Offset to;
  final AnimationController ctrl;
}

// Renders a single fish flying from its tap position to the box via a bezier arc.
class _FlyingFishWidget extends StatelessWidget {
  const _FlyingFishWidget({required this.data});
  final _FlyingFishData data;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: data.ctrl,
      builder: (context, _) {
        final t = data.ctrl.value;
        // Quadratic bezier — control point arcs upward between fish and box
        final cpX = (data.from.dx + data.to.dx) / 2 + 30;
        final cpY = math.min(data.from.dy, data.to.dy) - 110;
        final x = (1 - t) * (1 - t) * data.from.dx +
            2 * (1 - t) * t * cpX +
            t * t * data.to.dx;
        final y = (1 - t) * (1 - t) * data.from.dy +
            2 * (1 - t) * t * cpY +
            t * t * data.to.dy;
        final scale = 1.0 - t * 0.72;
        final opacity =
            t < 0.72 ? 1.0 : (1.0 - (t - 0.72) / 0.28).clamp(0.0, 1.0);
        final s = data.size * scale;
        return Positioned(
          left: x - s / 2,
          top: y - s / 2,
          child: IgnorePointer(
            child: Opacity(
              opacity: opacity,
              child: SizedBox(
                width: s,
                height: s,
                child: Image.asset(data.imagePath, fit: BoxFit.contain),
              ),
            ),
          ),
        );
      },
    );
  }
}
