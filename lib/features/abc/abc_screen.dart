import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../routes/app_router.dart';
import '../../shared/services/tts_service.dart';
import 'abc_provider.dart';

class AbcScreen extends ConsumerStatefulWidget {
  const AbcScreen({super.key});

  @override
  ConsumerState<AbcScreen> createState() => _AbcScreenState();
}

class _AbcScreenState extends ConsumerState<AbcScreen> {
  AbcLetter? _selected;
  bool _showVideo = false;

  void _openVideo() {
    ref.read(ttsProvider).stop();
    setState(() => _showVideo = true);
  }

  void _closeVideo() => setState(() => _showVideo = false);

  void _onTap(AbcLetter letter) {
    setState(() => _selected = letter);
    ref.read(abcProgressProvider.notifier).markLearned(letter.letter);
    ref.read(ttsProvider).speak('${letter.letter} is for ${letter.word}. ${letter.word}!');
  }

  void _dismiss() {
    ref.read(ttsProvider).stop();
    setState(() => _selected = null);
  }

  void _next(int currentIdx) {
    ref.read(ttsProvider).stop();
    final next = (currentIdx + 1) % kAlphabet.length;
    _onTap(kAlphabet[next]);
  }

  @override
  Widget build(BuildContext context) {
    final learned = ref.watch(abcProgressProvider);

    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Stack(
        children: [
          // ── Main grid ─────────────────────────────────────────
          CustomScrollView(
            slivers: [
              _AbcAppBar(learned: learned),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.82,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) {
                      final entry = kAlphabet[i];
                      return _LetterGridCard(
                        entry: entry,
                        isLearned: learned.contains(entry.letter),
                        onTap: () => _onTap(entry),
                      );
                    },
                    childCount: kAlphabet.length,
                  ),
                ),
              ),
              // ── ABC Song video ─────────────────────────────────
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                sliver: SliverToBoxAdapter(
                  child: _AbcSongCard(onPlay: _openVideo),
                ),
              ),
            ],
          ),
          // ── Letter detail overlay ──────────────────────────────
          if (_selected != null)
            _LetterModal(
              entry: _selected!,
              currentIdx: kAlphabet.indexOf(_selected!),
              onClose: _dismiss,
              onNext: _next,
            ),
          // ── ABC Song video overlay ─────────────────────────────
          if (_showVideo)
            _AbcVideoPlayer(onClose: _closeVideo),
        ],
      ),
    );
  }
}

// ── App bar ──────────────────────────────────────────────────────────────────

class _AbcAppBar extends StatelessWidget {
  const _AbcAppBar({required this.learned});

  final Set<String> learned;

  @override
  Widget build(BuildContext context) {
    final pct = learned.length / 26;
    return SliverAppBar(
      expandedHeight: 110,
      pinned: true,
      backgroundColor: AppTheme.purple,
      foregroundColor: Colors.white,
      title: const Text(
        'ABC Adventures',
        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: _GoAdventureBtn(
            tooltip: 'Tap to enter the A–Z challenge map and earn stars!',
            onTap: () => context.push(AppRoutes.abcMap),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.purpleDark, AppTheme.purple],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 80, 20, 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${learned.length} / 26 letters learned',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12),
                    ),
                    Text(
                      '${(pct * 100).round()}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 8,
                    backgroundColor: Colors.white24,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppTheme.sun),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Go Adventure button (pulsing glow + tooltip) ─────────────────────────────

class _GoAdventureBtn extends StatefulWidget {
  const _GoAdventureBtn({required this.tooltip, required this.onTap});
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_GoAdventureBtn> createState() => _GoAdventureBtnState();
}

class _GoAdventureBtnState extends State<_GoAdventureBtn>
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
      message: widget.tooltip,
      preferBelow: false,
      triggerMode: TooltipTriggerMode.longPress,
      decoration: BoxDecoration(
        color: const Color(0xFF3B0764),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      textStyle:
          const TextStyle(color: Colors.white, fontSize: 13),
      child: AnimatedBuilder(
        animation: _glow,
        builder: (_, child) => Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.white
                    .withValues(alpha: 0.15 + _glow.value * 0.25),
                blurRadius: 8 + _glow.value * 10,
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
              border:
                  Border.all(color: Colors.white.withValues(alpha: 0.6)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.explore_rounded, size: 15, color: Colors.white),
                SizedBox(width: 5),
                Text(
                  'Go Adventure',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(width: 4),
                // Small pulsing dot indicator
                _PulseDot(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PulseDot extends StatelessWidget {
  const _PulseDot();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: const BoxDecoration(
        color: Color(0xFFFBBF24),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
              color: Color(0xFFFBBF24), blurRadius: 4, spreadRadius: 1),
        ],
      ),
    );
  }
}

// ── Grid card ────────────────────────────────────────────────────────────────

class _LetterGridCard extends StatelessWidget {
  const _LetterGridCard({
    required this.entry,
    required this.isLearned,
    required this.onTap,
  });

  final AbcLetter entry;
  final bool isLearned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorPair = kLetterColors[entry.letter.codeUnitAt(0) % kLetterColors.length];
    final top = Color(colorPair[0]);
    final bottom = Color(colorPair[1]);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isLearned ? [top, bottom] : [top.withValues(alpha: 0.6), bottom.withValues(alpha: 0.6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: bottom.withValues(alpha: isLearned ? 0.5 : 0.25),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Learned checkmark
            if (isLearned)
              Positioned(
                top: 5,
                right: 5,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Colors.white24,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: Colors.white, size: 11),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Letter
                  Text(
                    entry.letter,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Image
                  Expanded(
                    child: entry.imagePath != null
                        ? Image.asset(
                            entry.imagePath!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Text(
                              _fallbackEmoji(entry.letter),
                              style: const TextStyle(fontSize: 28),
                              textAlign: TextAlign.center,
                            ),
                          )
                        : Center(
                            child: Text(
                              _fallbackEmoji(entry.letter),
                              style: const TextStyle(fontSize: 28),
                            ),
                          ),
                  ),
                  const SizedBox(height: 2),
                  // Word
                  Text(
                    entry.word,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Letter detail modal overlay ──────────────────────────────────────────────

class _LetterModal extends StatefulWidget {
  const _LetterModal({
    required this.entry,
    required this.currentIdx,
    required this.onClose,
    required this.onNext,
  });

  final AbcLetter entry;
  final int currentIdx;
  final VoidCallback onClose;
  final void Function(int) onNext;

  @override
  State<_LetterModal> createState() => _LetterModalState();
}

class _LetterModalState extends State<_LetterModal>
    with TickerProviderStateMixin {
  late AnimationController _enterCtrl;
  late AnimationController _sparkleCtrl;
  late Animation<double> _scale;
  late Animation<double> _fade;

  final _random = math.Random();
  late final List<_SparkleData> _sparkles;

  @override
  void initState() {
    super.initState();

    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _sparkleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _enterCtrl, curve: Curves.elasticOut),
    );
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _enterCtrl, curve: const Interval(0, 0.4)),
    );

    _sparkles = List.generate(16, (i) {
      final angle = (i / 16) * 2 * math.pi + _random.nextDouble() * 0.4;
      return _SparkleData(
        angle: angle,
        distance: 80 + _random.nextDouble() * 60,
        size: 8 + _random.nextDouble() * 14,
        emoji: ['⭐', '✨', '🌟', '💫'][_random.nextInt(4)],
      );
    });

    _enterCtrl.forward().then((_) => _sparkleCtrl.forward());
  }

  @override
  void didUpdateWidget(_LetterModal old) {
    super.didUpdateWidget(old);
    if (old.entry.letter != widget.entry.letter) {
      _enterCtrl.reset();
      _sparkleCtrl.reset();
      _enterCtrl.forward().then((_) => _sparkleCtrl.forward());
    }
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    _sparkleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorPair =
        kLetterColors[widget.entry.letter.codeUnitAt(0) % kLetterColors.length];
    final bgColor = Color(colorPair[1]);
    final size = MediaQuery.of(context).size;

    return FadeTransition(
      opacity: _fade,
      child: GestureDetector(
        onTap: widget.onClose,
        child: Container(
          color: Colors.black.withValues(alpha: 0.65),
          child: Center(
            child: GestureDetector(
              onTap: () {}, // absorb taps on the card
              child: ScaleTransition(
                scale: _scale,
                child: Container(
                  width: size.width * 0.82,
                  constraints: const BoxConstraints(maxWidth: 340),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(colorPair[0]), Color(colorPair[1])],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: bgColor.withValues(alpha: 0.5),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // ── Sparkles ──────────────────────────
                      ..._sparkles.map((s) => _SparkleWidget(
                            data: s,
                            animation: _sparkleCtrl,
                          )),

                      // ── Card content ──────────────────────
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Big letter
                            Text(
                              widget.entry.letter,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 80,
                                fontWeight: FontWeight.w900,
                                height: 1,
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Image
                            Container(
                              width: 160,
                              height: 160,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              padding: const EdgeInsets.all(12),
                              child: widget.entry.imagePath != null
                                  ? Image.asset(
                                      widget.entry.imagePath!,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => Center(
                                        child: Text(
                                          _fallbackEmoji(widget.entry.letter),
                                          style: const TextStyle(fontSize: 80),
                                        ),
                                      ),
                                    )
                                  : Center(
                                      child: Text(
                                        _fallbackEmoji(widget.entry.letter),
                                        style: const TextStyle(fontSize: 80),
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 16),
                            // "A is for Apple"
                            Text(
                              '${widget.entry.letter} is for',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              widget.entry.word,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 24),
                            // Action buttons
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: widget.onClose,
                                    icon: const Icon(Icons.close_rounded),
                                    label: const Text('Close'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white24,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(0, 52),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      elevation: 0,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () =>
                                        widget.onNext(widget.currentIdx),
                                    icon: const Icon(Icons.arrow_forward_rounded),
                                    label: const Text('Next'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: bgColor,
                                      minimumSize: const Size(0, 52),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      elevation: 0,
                                    ),
                                  ),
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
        ),
      ),
    );
  }
}

// ── Sparkle particle ─────────────────────────────────────────────────────────

class _SparkleData {
  const _SparkleData({
    required this.angle,
    required this.distance,
    required this.size,
    required this.emoji,
  });

  final double angle;
  final double distance;
  final double size;
  final String emoji;
}

class _SparkleWidget extends StatelessWidget {
  const _SparkleWidget({required this.data, required this.animation});

  final _SparkleData data;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, __) {
        final t = Curves.easeOut.transform(animation.value);
        final dist = data.distance * t;
        final opacity = (1 - t).clamp(0.0, 1.0);
        final dx = math.cos(data.angle) * dist;
        final dy = math.sin(data.angle) * dist;

        return Positioned(
          left: 160 + dx - data.size / 2, // centered on card (approx)
          top: 160 + dy - data.size / 2,
          child: Opacity(
            opacity: opacity,
            child: Text(
              data.emoji,
              style: TextStyle(fontSize: data.size),
            ),
          ),
        );
      },
    );
  }
}

// ── ABC Song card (tap to open video) ────────────────────────────────────────

class _AbcSongCard extends StatelessWidget {
  const _AbcSongCard({required this.onPlay});

  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPlay,
      child: Container(
        height: 110,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E1B4B), Color(0xFF4338CA), Color(0xFF7C3AED)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppTheme.purple.withValues(alpha: 0.45),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Decorative stars
            const Positioned(top: 12, right: 50,
                child: Text('⭐', style: TextStyle(fontSize: 14))),
            const Positioned(top: 30, right: 20,
                child: Text('✨', style: TextStyle(fontSize: 10))),
            const Positioned(bottom: 16, right: 44,
                child: Text('🌟', style: TextStyle(fontSize: 12))),
            // Character
            const Positioned(right: 0, bottom: 0,
                child: Text('🎤', style: TextStyle(fontSize: 56))),
            // Text + button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 90, 0),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Center(
                      child: Text('🎵', style: TextStyle(fontSize: 26)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ABC Song',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w900)),
                        SizedBox(height: 4),
                        Text('Tap to watch & sing along!',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.sun,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.sun.withValues(alpha: 0.5),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.play_arrow_rounded,
                        color: Colors.white, size: 28),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Full-screen ABC video player overlay ─────────────────────────────────────

class _AbcVideoPlayer extends StatefulWidget {
  const _AbcVideoPlayer({required this.onClose});

  final VoidCallback onClose;

  @override
  State<_AbcVideoPlayer> createState() => _AbcVideoPlayerState();
}

class _AbcVideoPlayerState extends State<_AbcVideoPlayer> {
  late VideoPlayerController _ctrl;
  bool _initialized = false;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    // Go landscape for the video
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _ctrl = VideoPlayerController.asset('assets/video/abc_song.mp4')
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
    // Auto-close when done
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
    final progress =
        (dur.inMilliseconds > 0 && _initialized)
            ? (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0)
            : 0.0;

    return GestureDetector(
      onTap: () => setState(() => _showControls = !_showControls),
      child: Container(
        color: Colors.black,
        child: Stack(
          children: [
            // ── Video ──────────────────────────────────────────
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
            // ── Controls overlay ───────────────────────────────
            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 250),
              child: IgnorePointer(
                ignoring: !_showControls,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.black54, Colors.transparent, Colors.black54],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      children: [
                        // ── Top bar ──────────────────────────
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
                                  'ABC Song 🎵',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(width: 48), // balance close btn
                            ],
                          ),
                        ),
                        const Spacer(),
                        // ── Bottom controls ──────────────────
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Column(
                            children: [
                              // Seek bar
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 8),
                                  overlayShape: const RoundSliderOverlayShape(
                                      overlayRadius: 16),
                                  activeTrackColor: AppTheme.sun,
                                  inactiveTrackColor: Colors.white30,
                                  thumbColor: AppTheme.sun,
                                  overlayColor:
                                      AppTheme.sun.withValues(alpha: 0.3),
                                  trackHeight: 4,
                                ),
                                child: Slider(
                                  value: progress,
                                  onChanged: _initialized
                                      ? (v) => _ctrl.seekTo(Duration(
                                          milliseconds:
                                              (dur.inMilliseconds * v)
                                                  .round()))
                                      : null,
                                ),
                              ),
                              // Time + play/pause
                              Row(
                                children: [
                                  Text(
                                    _fmt(pos),
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 12),
                                  ),
                                  const Spacer(),
                                  // Rewind 10s
                                  IconButton(
                                    onPressed: () => _ctrl.seekTo(
                                        Duration(
                                            seconds:
                                                (pos.inSeconds - 10).clamp(0, dur.inSeconds))),
                                    icon: const Icon(Icons.replay_10_rounded,
                                        color: Colors.white, size: 28),
                                  ),
                                  // Play / Pause
                                  GestureDetector(
                                    onTap: () => _ctrl.value.isPlaying
                                        ? _ctrl.pause()
                                        : _ctrl.play(),
                                    child: Container(
                                      width: 56,
                                      height: 56,
                                      decoration: const BoxDecoration(
                                        color: AppTheme.sun,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        _ctrl.value.isPlaying
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                        color: Colors.white,
                                        size: 32,
                                      ),
                                    ),
                                  ),
                                  // Forward 10s
                                  IconButton(
                                    onPressed: () => _ctrl.seekTo(
                                        Duration(
                                            seconds:
                                                (pos.inSeconds + 10).clamp(0, dur.inSeconds))),
                                    icon: const Icon(Icons.forward_10_rounded,
                                        color: Colors.white, size: 28),
                                  ),
                                  const Spacer(),
                                  Text(
                                    _fmt(dur),
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 12),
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

// ── Helpers ──────────────────────────────────────────────────────────────────

String _fallbackEmoji(String letter) {
  const map = {
    'A': '🍎', 'B': '🍌', 'C': '🌽', 'D': '🐶', 'E': '🥦',
    'F': '🦋', 'G': '✨', 'H': '🎩', 'I': '🏔️', 'J': '🧃',
    'K': '🫖', 'L': '🐑', 'M': '✏️', 'N': '📓', 'O': '🐙',
    'P': '🍕', 'Q': '👑', 'R': '🐓', 'S': '🐍', 'T': '📞',
    'U': '☂️', 'V': '🏺', 'W': '💧', 'X': '☢️', 'Y': '🐃',
    'Z': '🦓',
  };
  return map[letter] ?? '❓';
}
