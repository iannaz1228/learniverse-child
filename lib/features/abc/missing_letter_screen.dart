import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

import '../../shared/providers/profile_provider.dart';
import 'abc_provider.dart';

// ── Choice colors ─────────────────────────────────────────────────────────────
const _kColors = [
  Color(0xFFF97316), // orange
  Color(0xFF06B6D4), // teal
  Color(0xFFEC4899), // pink
  Color(0xFF8B5CF6), // purple
];

// ── Screen ────────────────────────────────────────────────────────────────────

class MissingLetterScreen extends ConsumerStatefulWidget {
  const MissingLetterScreen({super.key});

  @override
  ConsumerState<MissingLetterScreen> createState() =>
      _MissingLetterScreenState();
}

class _MissingLetterScreenState extends ConsumerState<MissingLetterScreen>
    with SingleTickerProviderStateMixin {
  late List<AbcLetter> _questions;
  late List<int> _blankPositions;
  late List<List<String>> _allChoices;

  int _idx = 0;
  int _correct = 0;
  String? _selected;
  bool _answered = false;
  bool _done = false;

  late FlutterTts _tts;
  late AudioPlayer _correctPlayer;
  late AudioPlayer _wrongPlayer;
  late AnimationController _shakeCtrl;
  late Animation<double> _shakeAnim;

  AbcLetter get _q => _questions[_idx];
  int get _blankPos => _blankPositions[_idx];
  List<String> get _choices => _allChoices[_idx];
  String get _correctLetter => _q.word[_blankPos].toUpperCase();

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    _questions = List<AbcLetter>.from(kAlphabet)..shuffle(rng);
    _blankPositions = [for (final q in _questions) _pickBlankPos(q, rng)];
    _allChoices = [
      for (var i = 0; i < _questions.length; i++)
        _buildChoices(_questions[i], _blankPositions[i], rng)
    ];

    _tts = FlutterTts()..setSpeechRate(0.45);

    _correctPlayer = AudioPlayer();
    _wrongPlayer = AudioPlayer();
    _correctPlayer.setAsset('assets/audio/correct.mp3').catchError((_) {});
    _wrongPlayer.setAsset('assets/audio/wrong.mp3').catchError((_) {});

    _shakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _shakeAnim = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -6.0, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _shakeCtrl, curve: Curves.easeInOut));

    Future.delayed(const Duration(milliseconds: 600), _speakPrompt);
  }

  @override
  void dispose() {
    _tts.stop();
    _correctPlayer.dispose();
    _wrongPlayer.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  int _pickBlankPos(AbcLetter letter, math.Random rng) {
    final word = letter.word;
    if (word.length <= 2) return 0;
    // Avoid blanking the first letter — too hard for young kids
    return 1 + rng.nextInt(word.length - 1);
  }

  List<String> _buildChoices(AbcLetter q, int blankPos, math.Random rng) {
    final correct = q.word[blankPos].toUpperCase();
    const allLetters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final pool = allLetters.split('').where((l) => l != correct).toList()
      ..shuffle(rng);
    final picks = pool.take(3).toList()..add(correct);
    picks.shuffle(rng);
    return picks;
  }

  void _speakPrompt() {
    if (!mounted) return;
    _tts.speak('Which letter is missing?');
  }

  void _onChoiceTap(String letter) {
    if (_answered) return;
    final isCorrect = letter == _correctLetter;

    setState(() {
      _selected = letter;
      _answered = true;
      if (isCorrect) _correct++;
    });

    HapticFeedback.mediumImpact();

    if (isCorrect) {
      _correctPlayer.seek(Duration.zero).then((_) => _correctPlayer.play());
      // Speak the full word
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) _tts.speak(_q.word);
      });
      ref.read(profileProvider.notifier).addXpAndCoins(5, 1);
    } else {
      _wrongPlayer.seek(Duration.zero).then((_) => _wrongPlayer.play());
      _shakeCtrl.forward(from: 0);
      _tts.speak('Try again!');
    }

    Future.delayed(const Duration(milliseconds: 1300), _advance);
  }

  void _advance() {
    if (!mounted) return;
    if (_idx >= _questions.length - 1) {
      setState(() => _done = true);
      _tts.speak('Amazing! You found all the missing letters!');
    } else {
      setState(() {
        _idx++;
        _selected = null;
        _answered = false;
      });
      Future.delayed(const Duration(milliseconds: 300), _speakPrompt);
    }
  }

  void _restart() {
    final rng = math.Random();
    setState(() {
      _questions = List<AbcLetter>.from(kAlphabet)..shuffle(rng);
      _blankPositions = [for (final q in _questions) _pickBlankPos(q, rng)];
      _allChoices = [
        for (var i = 0; i < _questions.length; i++)
          _buildChoices(_questions[i], _blankPositions[i], rng)
      ];
      _idx = 0;
      _correct = 0;
      _selected = null;
      _answered = false;
      _done = false;
    });
    Future.delayed(const Duration(milliseconds: 400), _speakPrompt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0533), Color(0xFF2D1B69), Color(0xFF4C1D95)],
          ),
        ),
        child: SafeArea(child: _done ? _buildResult() : _buildGame()),
      ),
    );
  }

  // ── Game ──────────────────────────────────────────────────────────────────

  Widget _buildGame() {
    final progress = (_idx + 1) / _questions.length;

    return Column(
      children: [
        _buildHeader(progress),
        const SizedBox(height: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                // Image
                Expanded(
                  flex: 4,
                  child: _WordImageCard(letter: _q),
                ),

                const SizedBox(height: 20),

                Text(
                  'Which letter is missing?',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 14),

                // Word display with blank
                AnimatedBuilder(
                  animation: _shakeAnim,
                  builder: (_, child) => Transform.translate(
                    offset: Offset(_shakeAnim.value, 0),
                    child: child,
                  ),
                  child: _WordDisplay(
                    word: _q.word,
                    blankPos: _blankPos,
                    answered: _answered,
                    correctLetter: _correctLetter,
                    selected: _selected,
                  ),
                ),

                const SizedBox(height: 24),

                // 2×2 letter choices
                Expanded(
                  flex: 3,
                  child: GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 2.8,
                    physics: const NeverScrollableScrollPhysics(),
                    children: List.generate(_choices.length, (i) {
                      final letter = _choices[i];
                      return _LetterButton(
                        letter: letter,
                        color: _kColors[i],
                        state: _answered
                            ? (letter == _correctLetter
                                ? _BtnState.correct
                                : letter == _selected
                                    ? _BtnState.wrong
                                    : _BtnState.dim)
                            : _BtnState.idle,
                        onTap: () => _onChoiceTap(letter),
                      );
                    }),
                  ),
                ),

                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(double progress) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Missing Letter',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_idx + 1} / ${_questions.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    valueColor:
                        const AlwaysStoppedAnimation(Color(0xFFA78BFA)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Result ────────────────────────────────────────────────────────────────

  Widget _buildResult() {
    final pct = _correct / _questions.length;
    final stars = pct >= 0.9 ? 3 : pct >= 0.7 ? 2 : 1;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            const Text(
              'All Done!',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              '$_correct / ${_questions.length} correct',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75), fontSize: 16),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text('⭐',
                      style: TextStyle(
                          fontSize: i < stars ? 44 : 28,
                          color: i < stars
                              ? Colors.amber
                              : Colors.white.withValues(alpha: 0.25))),
                ),
              ),
            ),
            const SizedBox(height: 36),
            _ResultBtn(
              label: 'Play Again',
              icon: Icons.replay_rounded,
              color: const Color(0xFF7C3AED),
              onTap: _restart,
            ),
            const SizedBox(height: 14),
            _ResultBtn(
              label: 'Back to ABC',
              icon: Icons.arrow_back_rounded,
              color: Colors.white.withValues(alpha: 0.15),
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Word image card ───────────────────────────────────────────────────────────

class _WordImageCard extends StatelessWidget {
  const _WordImageCard({required this.letter});
  final AbcLetter letter;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: letter.imagePath != null
            ? Image.asset(letter.imagePath!, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Center(
                    child: Text(letter.letter,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 80,
                            fontWeight: FontWeight.w900))))
            : Center(
                child: Text(letter.letter,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 80,
                        fontWeight: FontWeight.w900))),
      ),
    );
  }
}

// ── Word display with blank ───────────────────────────────────────────────────

class _WordDisplay extends StatelessWidget {
  const _WordDisplay({
    required this.word,
    required this.blankPos,
    required this.answered,
    required this.correctLetter,
    required this.selected,
  });

  final String word;
  final int blankPos;
  final bool answered;
  final String correctLetter;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(word.length, (i) {
        final isBlank = i == blankPos;
        final letter = word[i].toUpperCase();

        Color boxColor;
        String display;

        if (isBlank) {
          if (!answered) {
            boxColor = Colors.white.withValues(alpha: 0.18);
            display = '?';
          } else if (selected == correctLetter) {
            boxColor = const Color(0xFF22C55E);
            display = correctLetter;
          } else {
            boxColor = const Color(0xFFEF4444);
            display = correctLetter;
          }
        } else {
          boxColor = Colors.white.withValues(alpha: 0.12);
          display = letter;
        }

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: 38,
          height: 46,
          decoration: BoxDecoration(
            color: boxColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isBlank
                  ? Colors.white.withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.20),
              width: isBlank ? 2 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            display,
            style: TextStyle(
              color: isBlank && !answered
                  ? Colors.white.withValues(alpha: 0.60)
                  : Colors.white,
              fontSize: isBlank ? 22 : 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        );
      }),
    );
  }
}

// ── Letter choice button ──────────────────────────────────────────────────────

enum _BtnState { idle, correct, wrong, dim }

class _LetterButton extends StatelessWidget {
  const _LetterButton({
    required this.letter,
    required this.color,
    required this.state,
    required this.onTap,
  });

  final String letter;
  final Color color;
  final _BtnState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = switch (state) {
      _BtnState.correct => const Color(0xFF22C55E),
      _BtnState.wrong => const Color(0xFFEF4444),
      _BtnState.dim => Colors.white.withValues(alpha: 0.06),
      _BtnState.idle => color,
    };

    final icon = switch (state) {
      _BtnState.correct => '✓  ',
      _BtnState.wrong => '✗  ',
      _ => '',
    };

    return GestureDetector(
      onTap: state == _BtnState.idle ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: state == _BtnState.idle
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.40),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        alignment: Alignment.center,
        child: Text(
          '$icon$letter',
          style: TextStyle(
            color: state == _BtnState.dim
                ? Colors.white.withValues(alpha: 0.30)
                : Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

// ── Result button ─────────────────────────────────────────────────────────────

class _ResultBtn extends StatelessWidget {
  const _ResultBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }
}
