import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../routes/app_router.dart';
import 'abc_challenge_provider.dart';
import 'abc_provider.dart';

// ── Tile data ─────────────────────────────────────────────────────────────────

class _Tile {
  _Tile({required this.letter, required this.id});
  final String letter;
  final int id; // unique id to track each tile even if letters repeat
  bool used = false;
}

// ── Spell screen ──────────────────────────────────────────────────────────────

class AbcSpellScreen extends ConsumerStatefulWidget {
  const AbcSpellScreen({super.key, required this.letter});
  final String letter;

  @override
  ConsumerState<AbcSpellScreen> createState() => _AbcSpellScreenState();
}

class _AbcSpellScreenState extends ConsumerState<AbcSpellScreen>
    with SingleTickerProviderStateMixin {
  late AbcLetter _entry;
  late String _target; // word letters only, uppercase e.g. "XRAY"
  late List<_Tile> _tiles;
  late List<_Tile?> _answer; // answer slots, length = _target.length
  late int _timeLimit;
  late int _timeLeft;
  late Timer _timer;
  int _mistakes = 0;
  bool _done = false;
  bool _shaking = false;

  late FlutterTts _tts;
  late AudioPlayer _tapPlayer;
  late AnimationController _shakeCtrl;

  @override
  void initState() {
    super.initState();
    _entry = kAlphabet.firstWhere((e) => e.letter == widget.letter);
    _target = _entry.word.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    _timeLimit = timeLimitFor(_entry.word);
    _timeLeft = _timeLimit;
    _answer = List.filled(_target.length, null);
    _tiles = _buildTiles();

    _tts = FlutterTts()..setSpeechRate(0.45);
    _tapPlayer = AudioPlayer();
    _initAudio();

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _timer = Timer.periodic(const Duration(seconds: 1), _onTick);

    // Stop any leftover TTS from the previous screen before greeting
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _tts.stop();
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (mounted) {
        await _tts.speak(
            '${widget.letter}. ${widget.letter} is for ${_entry.word}. Spell ${_entry.word}!');
      }
    });
  }

  Future<void> _initAudio() async {
    try {
      await _tapPlayer.setAsset('assets/audio/tap-sound.mp3');
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer.cancel();
    _tts.stop();
    _tapPlayer.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  // ── Tile building ───────────────────────────────────────────────────────

  List<_Tile> _buildTiles() {
    const total = 10;
    const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final rng = math.Random();
    final needed = _target.split('');
    // Fill remaining slots with random letters (not from target to avoid confusion)
    final fillers = <String>[];
    while (needed.length + fillers.length < total) {
      final ch = alphabet[rng.nextInt(alphabet.length)];
      if (!needed.contains(ch)) fillers.add(ch);
    }
    final all = [...needed, ...fillers]..shuffle(rng);
    return [for (int i = 0; i < all.length; i++) _Tile(letter: all[i], id: i)];
  }

  // ── Timer ────────────────────────────────────────────────────────────────

  void _onTick(Timer t) {
    if (!mounted || _done) return;
    setState(() => _timeLeft--);
    if (_timeLeft <= 0) {
      t.cancel();
      _timeLeft = 0;
      _onTimeUp();
    }
  }

  void _onTimeUp() {
    if (_done) return;
    _tts.stop().then((_) => _tts.speak('Time is up! Try again!'));
    _shakeAndReset();
  }

  // ── Tile interaction ─────────────────────────────────────────────────────

  void _tapTile(_Tile tile) {
    if (_done || tile.used) return;
    final slot = _answer.indexWhere((s) => s == null);
    if (slot == -1) return;
    HapticFeedback.lightImpact();
    _tapPlayer.seek(Duration.zero);
    _tapPlayer.play();
    // Speak the letter so the child hears themselves spelling
    _tts.speak(tile.letter);
    setState(() {
      tile.used = true;
      _answer[slot] = tile;
    });
    // Wait for the letter TTS to finish before announcing result
    if (_answer.every((s) => s != null)) {
      Future.delayed(const Duration(milliseconds: 650), () {
        if (mounted && _answer.every((s) => s != null)) _checkAnswer();
      });
    }
  }

  void _tapSlot(int slot) {
    final tile = _answer[slot];
    if (tile == null || _done) return;
    HapticFeedback.selectionClick();
    setState(() {
      tile.used = false;
      _answer[slot] = null;
    });
  }

  void _checkAnswer() {
    final spelled = _answer.map((t) => t!.letter).join();
    if (spelled == _target) {
      _timer.cancel();
      _done = true;
      final stars = calcStars(_timeLimit, _timeLeft, _mistakes);
      ref.read(abcChallengeProvider.notifier).completeStage(
            widget.letter,
            stars,
            _timeLimit - _timeLeft,
          );
      _tts.stop().then((_) =>
          _tts.speak('Correct! You spelled ${_entry.word}!'));
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _showResult(stars);
      });
    } else {
      _mistakes++;
      _tts.stop().then((_) => _tts.speak('Try again!'));
      _shakeAndReset();
    }
  }

  void _shakeAndReset() {
    setState(() => _shaking = true);
    _shakeCtrl.forward(from: 0).then((_) {
      if (!mounted) return;
      setState(() {
        _shaking = false;
        // Return all tiles
        for (final slot in _answer) {
          if (slot != null) slot.used = false;
        }
        _answer = List.filled(_target.length, null);
      });
    });
  }

  void _showResult(int stars) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ResultDialog(
        entry: _entry,
        stars: stars,
        timeLeft: _timeLeft,
        timeLimit: _timeLimit,
        onNext: () {
          Navigator.of(context).pop();
          final nextIdx = ref
              .read(abcChallengeProvider.notifier)
              .nextStageIndex();
          if (nextIdx < kAlphabet.length) {
            // Replace with next stage
            context.pushReplacement(
              AppRoutes.abcSpell,
              extra: kAlphabet[nextIdx].letter,
            );
          } else {
            // All done — go back to map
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

  // ── Build ─────────────────────────────────────────────────────────────────

  double get _timerFraction => _timeLeft / _timeLimit;

  Color get _timerColor {
    if (_timerFraction > 0.5) return const Color(0xFF10B981);
    if (_timerFraction > 0.25) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1040),
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ──────────────────────────────────────────────────
            _TopBar(
              entry: _entry,
              timeLeft: _timeLeft,
              timeLimit: _timeLimit,
              timerColor: _timerColor,
            ),
            // ── Image card ───────────────────────────────────────────────
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: _ImageCard(entry: _entry),
              ),
            ),
            // ── Answer slots ─────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: _AnswerRow(
                target: _target,
                answer: _answer,
                shaking: _shaking,
                shakeCtrl: _shakeCtrl,
                onTapSlot: _tapSlot,
              ),
            ),
            // ── Tile grid ────────────────────────────────────────────────
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _TileGrid(
                  tiles: _tiles,
                  onTap: _tapTile,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Top bar ───────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.entry,
    required this.timeLeft,
    required this.timeLimit,
    required this.timerColor,
  });
  final AbcLetter entry;
  final int timeLeft;
  final int timeLimit;
  final Color timerColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white),
          ),
          // Letter badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFA78BFA), Color(0xFF7C3AED)],
              ),
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: Colors.white.withValues(alpha: 0.4)),
            ),
            child: Text(
              '${entry.letter} — ${entry.word}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const Spacer(),
          // Timer circle
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(
                  value: timeLeft / timeLimit,
                  backgroundColor: Colors.white.withValues(alpha: 0.15),
                  color: timerColor,
                  strokeWidth: 4,
                ),
              ),
              Text(
                '$timeLeft',
                style: TextStyle(
                  color: timerColor,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Image card ────────────────────────────────────────────────────────────────

class _ImageCard extends StatelessWidget {
  const _ImageCard({required this.entry});
  final AbcLetter entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(24),
        border:
            Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: entry.imagePath != null
            ? Image.asset(
                entry.imagePath!,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(entry.letter,
                      style: const TextStyle(
                          fontSize: 80, color: Colors.white)),
                ),
              )
            : Center(
                child: Text(entry.letter,
                    style: const TextStyle(
                        fontSize: 80, color: Colors.white)),
              ),
      ),
    );
  }
}

// ── Answer row ────────────────────────────────────────────────────────────────

class _AnswerRow extends StatelessWidget {
  const _AnswerRow({
    required this.target,
    required this.answer,
    required this.shaking,
    required this.shakeCtrl,
    required this.onTapSlot,
  });
  final String target;
  final List<_Tile?> answer;
  final bool shaking;
  final AnimationController shakeCtrl;
  final void Function(int) onTapSlot;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: shakeCtrl,
      builder: (_, child) {
        final shake = shaking
            ? math.sin(shakeCtrl.value * math.pi * 5) * 8
            : 0.0;
        return Transform.translate(
          offset: Offset(shake, 0),
          child: child,
        );
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (int i = 0; i < target.length; i++)
            GestureDetector(
              onTap: () => onTapSlot(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: target.length > 7 ? 36 : 44,
                height: target.length > 7 ? 44 : 54,
                decoration: BoxDecoration(
                  color: answer[i] != null
                      ? const Color(0xFF7C3AED)
                      : Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: answer[i] != null
                        ? Colors.white.withValues(alpha: 0.5)
                        : Colors.white.withValues(alpha: 0.25),
                    width: 2,
                  ),
                  boxShadow: answer[i] != null
                      ? [
                          BoxShadow(
                            color: const Color(0xFF7C3AED)
                                .withValues(alpha: 0.5),
                            blurRadius: 8,
                          )
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    answer[i]?.letter ?? '',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: target.length > 7 ? 18 : 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Tile grid ─────────────────────────────────────────────────────────────────

class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.tiles, required this.onTap});
  final List<_Tile> tiles;
  final void Function(_Tile) onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      // Strict 5|5 layout — compute tile width from available space
      const perRow = 5;
      const gaps = (perRow - 1) * 8.0;
      final tileW = (constraints.maxWidth - gaps) / perRow;
      final tileH = tileW + 4;

      Widget buildTile(_Tile tile) => GestureDetector(
            onTap: tile.used ? null : () => onTap(tile),
            child: AnimatedOpacity(
              opacity: tile.used ? 0.25 : 1.0,
              duration: const Duration(milliseconds: 150),
              child: SizedBox(
                width: tileW,
                height: tileH,
                child: Container(
                  decoration: BoxDecoration(
                    color: tile.used
                        ? Colors.white.withValues(alpha: 0.05)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: tile.used
                          ? Colors.white.withValues(alpha: 0.1)
                          : const Color(0xFFCBD5E1),
                      width: 1.5,
                    ),
                    boxShadow: tile.used
                        ? []
                        : [
                            const BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 4,
                              offset: Offset(0, 3),
                            ),
                            const BoxShadow(
                              color: Colors.white,
                              blurRadius: 0,
                              offset: Offset(0, -2),
                              spreadRadius: -1,
                            ),
                          ],
                  ),
                  child: Center(
                    child: Text(
                      tile.letter,
                      style: TextStyle(
                        color: tile.used
                            ? Colors.white.withValues(alpha: 0.2)
                            : const Color(0xFF1E293B),
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1 — tiles 0–4
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < 5; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                buildTile(tiles[i]),
              ],
            ],
          ),
          const SizedBox(height: 8),
          // Row 2 — tiles 5–9
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 5; i < 10; i++) ...[
                if (i > 5) const SizedBox(width: 8),
                buildTile(tiles[i]),
              ],
            ],
          ),
        ],
      );
    });
  }
}

// ── Result dialog ─────────────────────────────────────────────────────────────

class _ResultDialog extends StatefulWidget {
  const _ResultDialog({
    required this.entry,
    required this.stars,
    required this.timeLeft,
    required this.timeLimit,
    required this.onNext,
    required this.onMap,
  });
  final AbcLetter entry;
  final int stars;
  final int timeLeft;
  final int timeLimit;
  final VoidCallback onNext;
  final VoidCallback onMap;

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
      vsync: this,
      duration: const Duration(milliseconds: 600),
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
    final timeTaken = widget.timeLimit - widget.timeLeft;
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
              colors: [Color(0xFF3B0764), Color(0xFF1E3A5F)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.3), width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 30,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Image thumbnail
              SizedBox(
                height: 80,
                child: widget.entry.imagePath != null
                    ? Image.asset(widget.entry.imagePath!, fit: BoxFit.contain)
                    : Text(widget.entry.letter,
                        style: const TextStyle(
                            fontSize: 60, color: Colors.white)),
              ),
              const SizedBox(height: 10),
              Text(
                widget.entry.word.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 6,
                ),
              ),
              const SizedBox(height: 16),
              // Stars
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  3,
                  (i) => TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: i < widget.stars ? 1.0 : 0.0),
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
                            : Colors.white.withValues(alpha: 0.3),
                        size: 42,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Time
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.timer_rounded,
                        color: Colors.white70, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      '${timeTaken}s',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(width: 12),
                    const Text('🌟',
                        style: TextStyle(fontSize: 14)),
                    Text(
                      ' +${widget.stars == 3 ? 15 : widget.stars == 2 ? 10 : 5} XP',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Next stage button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: widget.onNext,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Next Stage',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 4,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: widget.onMap,
                icon: const Icon(Icons.map_rounded,
                    color: Colors.white60, size: 18),
                label: const Text('Back to Map',
                    style:
                        TextStyle(color: Colors.white60, fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
