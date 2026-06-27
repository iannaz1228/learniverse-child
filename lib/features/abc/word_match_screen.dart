import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

import '../../shared/providers/profile_provider.dart';
import 'abc_provider.dart';

// ── Choice button colors ───────────────────────────────────────────────────────
const _kChoiceColors = [
  Color(0xFF06B6D4), // teal
  Color(0xFFF97316), // orange
  Color(0xFF8B5CF6), // purple
  Color(0xFF10B981), // green
];

// ── Screen ────────────────────────────────────────────────────────────────────

class WordMatchScreen extends ConsumerStatefulWidget {
  const WordMatchScreen({super.key});

  @override
  ConsumerState<WordMatchScreen> createState() => _WordMatchScreenState();
}

class _WordMatchScreenState extends ConsumerState<WordMatchScreen>
    with SingleTickerProviderStateMixin {
  late List<AbcLetter> _questions;
  late List<List<String>> _allChoices;

  int _idx = 0;
  int _correct = 0;
  String? _selected;
  bool _answered = false;
  bool _done = false;

  late FlutterTts _tts;
  late AudioPlayer _correctPlayer;
  late AudioPlayer _wrongPlayer;

  late AnimationController _bounceCtrl;
  late Animation<double> _bounceAnim;

  AbcLetter get _q => _questions[_idx];
  List<String> get _choices => _allChoices[_idx];

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    _questions = List<AbcLetter>.from(kAlphabet)..shuffle(rng);
    _allChoices = [for (final q in _questions) _buildChoices(q, rng)];

    _tts = FlutterTts()
      ..setSpeechRate(0.45)
      ..setVolume(1.0);

    _correctPlayer = AudioPlayer();
    _wrongPlayer = AudioPlayer();
    _correctPlayer
        .setAsset('assets/audio/correct.mp3')
        .catchError((_) {});
    _wrongPlayer
        .setAsset('assets/audio/wrong.mp3')
        .catchError((_) {});

    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _bounceAnim = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _bounceCtrl, curve: Curves.elasticOut),
    );

    // Speak first question after a short delay
    Future.delayed(const Duration(milliseconds: 600), _speakQuestion);
  }

  @override
  void dispose() {
    _tts.stop();
    _correctPlayer.dispose();
    _wrongPlayer.dispose();
    _bounceCtrl.dispose();
    super.dispose();
  }

  List<String> _buildChoices(AbcLetter q, math.Random rng) {
    final others = kAlphabet
        .where((l) => l.letter != q.letter)
        .toList()
      ..shuffle(rng);
    final picks = others.take(3).map((l) => l.word).toList();
    picks.add(q.word);
    picks.shuffle(rng);
    return picks;
  }

  void _speakQuestion() {
    if (!mounted) return;
    _tts.speak('What is this?');
  }

  void _onChoiceTap(String word) {
    if (_answered) return;
    final isCorrect = word == _q.word;

    setState(() {
      _selected = word;
      _answered = true;
      if (isCorrect) _correct++;
    });

    HapticFeedback.mediumImpact();

    if (isCorrect) {
      _correctPlayer.seek(Duration.zero).then((_) => _correctPlayer.play());
      _bounceCtrl.forward(from: 0);
      _tts.speak(_q.word);
      ref.read(profileProvider.notifier).addXpAndCoins(5, 1);
    } else {
      _wrongPlayer.seek(Duration.zero).then((_) => _wrongPlayer.play());
      _tts.speak('Try again!');
    }

    Future.delayed(const Duration(milliseconds: 1200), _advance);
  }

  void _advance() {
    if (!mounted) return;
    if (_idx >= _questions.length - 1) {
      setState(() => _done = true);
      _tts.speak('Amazing! You matched all the words!');
    } else {
      setState(() {
        _idx++;
        _selected = null;
        _answered = false;
      });
      Future.delayed(const Duration(milliseconds: 300), _speakQuestion);
    }
  }

  void _restart() {
    final rng = math.Random();
    setState(() {
      _questions = List<AbcLetter>.from(kAlphabet)..shuffle(rng);
      _allChoices = [for (final q in _questions) _buildChoices(q, rng)];
      _idx = 0;
      _correct = 0;
      _selected = null;
      _answered = false;
      _done = false;
    });
    Future.delayed(const Duration(milliseconds: 400), _speakQuestion);
  }

  @override
  Widget build(BuildContext context) {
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
          child: _done ? _buildResult() : _buildGame(),
        ),
      ),
    );
  }

  // ── Game ──────────────────────────────────────────────────────────────────

  Widget _buildGame() {
    final progress = (_idx + 1) / _questions.length;

    return Column(
      children: [
        _buildHeader(progress),
        const SizedBox(height: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                // Image card
                Expanded(
                  flex: 5,
                  child: ScaleTransition(
                    scale: _bounceAnim,
                    child: _ImageCard(letter: _q),
                  ),
                ),

                const SizedBox(height: 20),

                // "What is this?" label
                Text(
                  'What is this?',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),

                const SizedBox(height: 16),

                // 2×2 choice grid
                Expanded(
                  flex: 4,
                  child: GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 2.6,
                    physics: const NeverScrollableScrollPhysics(),
                    children: List.generate(_choices.length, (i) {
                      final word = _choices[i];
                      return _ChoiceButton(
                        word: word,
                        color: _kChoiceColors[i],
                        state: _answered
                            ? (word == _q.word
                                ? _ChoiceState.correct
                                : word == _selected
                                    ? _ChoiceState.wrong
                                    : _ChoiceState.dim)
                            : _ChoiceState.idle,
                        onTap: () => _onChoiceTap(word),
                      );
                    }),
                  ),
                ),

                const SizedBox(height: 12),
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
                    Text(
                      'Word Match',
                      style: const TextStyle(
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
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF818CF8)),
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
    final stars = pct >= 0.9
        ? 3
        : pct >= 0.7
            ? 2
            : 1;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            const Text(
              'Round Complete!',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$_correct / ${_questions.length} correct',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '⭐',
                    style: TextStyle(
                      fontSize: i < stars ? 44 : 28,
                      color: i < stars
                          ? Colors.amber
                          : Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 36),
            _ResultButton(
              label: 'Play Again',
              icon: Icons.replay_rounded,
              color: const Color(0xFF6366F1),
              onTap: _restart,
            ),
            const SizedBox(height: 14),
            _ResultButton(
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

// ── Image card ────────────────────────────────────────────────────────────────

class _ImageCard extends StatelessWidget {
  const _ImageCard({required this.letter});
  final AbcLetter letter;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.20),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: letter.imagePath != null
            ? Image.asset(
                letter.imagePath!,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => _letterFallback(),
              )
            : _letterFallback(),
      ),
    );
  }

  Widget _letterFallback() {
    return Center(
      child: Text(
        letter.letter,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 96,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

// ── Choice button ─────────────────────────────────────────────────────────────

enum _ChoiceState { idle, correct, wrong, dim }

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.word,
    required this.color,
    required this.state,
    required this.onTap,
  });

  final String word;
  final Color color;
  final _ChoiceState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = switch (state) {
      _ChoiceState.correct => const Color(0xFF22C55E),
      _ChoiceState.wrong => const Color(0xFFEF4444),
      _ChoiceState.dim => Colors.white.withValues(alpha: 0.06),
      _ChoiceState.idle => color,
    };

    final icon = switch (state) {
      _ChoiceState.correct => '✓',
      _ChoiceState.wrong => '✗',
      _ => null,
    };

    return GestureDetector(
      onTap: state == _ChoiceState.idle ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: state == _ChoiceState.idle
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.40),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Text(
                icon,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              word,
              style: TextStyle(
                color: state == _ChoiceState.dim
                    ? Colors.white.withValues(alpha: 0.35)
                    : Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Result button ─────────────────────────────────────────────────────────────

class _ResultButton extends StatelessWidget {
  const _ResultButton({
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
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
