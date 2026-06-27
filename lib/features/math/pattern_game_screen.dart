import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../shared/providers/profile_provider.dart';

// ── Pattern data — uses animal images ─────────────────────────────────────────

class _PatternDef {
  const _PatternDef(this.unit);
  final List<String> unit; // animal IDs (repeating unit)

  String get answer => unit[5 % unit.length];
  List<String> get shown => List.generate(5, (i) => unit[i % unit.length]);

  static String imgPath(String id) => 'assets/images/animals/$id.jpg';
  static String label(String id) =>
      id[0].toUpperCase() + id.substring(1).replaceAll('_', ' ');
}

const _kPatterns = <_PatternDef>[
  // AB
  _PatternDef(['bear', 'lion']),
  _PatternDef(['owl', 'penguin']),
  _PatternDef(['tiger', 'wolf']),
  _PatternDef(['dolphin', 'whale']),
  _PatternDef(['panda', 'koala']),
  _PatternDef(['deer', 'moose']),
  _PatternDef(['rhino', 'hippo']),
  // ABC
  _PatternDef(['bear', 'lion', 'tiger']),
  _PatternDef(['owl', 'penguin', 'parrot']),
  _PatternDef(['wolf', 'panda', 'koala']),
  _PatternDef(['dolphin', 'whale', 'shark']),
  _PatternDef(['deer', 'moose', 'horse']),
  // AAB
  _PatternDef(['bear', 'bear', 'lion']),
  _PatternDef(['owl', 'owl', 'penguin']),
  _PatternDef(['tiger', 'tiger', 'wolf']),
];

const _kTotalQuestions = 15;

// ── Screen ────────────────────────────────────────────────────────────────────

class PatternGameScreen extends ConsumerStatefulWidget {
  const PatternGameScreen({super.key});

  @override
  ConsumerState<PatternGameScreen> createState() => _PatternGameScreenState();
}

class _PatternGameScreenState extends ConsumerState<PatternGameScreen> {
  late List<_PatternDef> _questions;
  int _qIdx = 0;
  int _score = 0;
  bool _done = false;

  String? _selectedAnswer;
  bool? _lastCorrect;

  late FlutterTts _tts;

  @override
  void initState() {
    super.initState();
    _tts = FlutterTts()..setSpeechRate(0.48);
    final shuffled = List<_PatternDef>.from(_kPatterns)
      ..shuffle(math.Random());
    _questions = shuffled.take(_kTotalQuestions).toList();
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  _PatternDef get _current => _questions[_qIdx];

  List<String> _buildChoices(_PatternDef pattern, math.Random rng) {
    final answer = pattern.answer;
    final choices = <String>{answer};

    // Add unique elements from the unit (excluding duplicates like in AAB)
    for (final e in pattern.unit.toSet()) {
      if (e != answer) choices.add(e);
      if (choices.length >= 3) break;
    }

    // Fill remaining from other animals if still short (all confirmed in assets)
    const extras = [
      'crocodile', 'leopard', 'rhino', 'flamingo', 'ostrich',
      'ox', 'wildboar', 'cheetah', 'hyena', 'parrot',
    ];
    for (final e in extras) {
      if (choices.length >= 3) break;
      if (!choices.contains(e)) choices.add(e);
    }

    return (choices.toList()..shuffle(rng)).take(3).toList();
  }

  void _onChoice(String choice) {
    if (_lastCorrect != null) return; // debounce

    final correct = choice == _current.answer;
    setState(() {
      _selectedAnswer = choice;
      _lastCorrect = correct;
    });

    HapticFeedback.lightImpact();

    if (correct) {
      _score++;
      ref.read(profileProvider.notifier).recordLesson(5, 1);
      _tts.speak('${_PatternDef.label(choice)}! Correct!');
    } else {
      _tts.speak('Try again!');
    }

    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      if (_qIdx >= _kTotalQuestions - 1) {
        setState(() => _done = true);
        _tts.speak('Fantastic! You finished all patterns!');
      } else {
        setState(() {
          _qIdx++;
          _selectedAnswer = null;
          _lastCorrect = null;
        });
      }
    });
  }

  void _restart() {
    final shuffled = List<_PatternDef>.from(_kPatterns)..shuffle(math.Random());
    setState(() {
      _questions = shuffled.take(_kTotalQuestions).toList();
      _qIdx = 0;
      _score = 0;
      _done = false;
      _selectedAnswer = null;
      _lastCorrect = null;
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF042F2E),
              Color(0xFF0F766E),
              Color(0xFF134E4A),
            ],
          ),
        ),
        child: SafeArea(
          child: _done ? _buildResult() : _buildGame(),
        ),
      ),
    );
  }

  Widget _buildGame() {
    final rng = math.Random(_qIdx * 997 + 13);
    final choices = _buildChoices(_current, rng);

    return Column(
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pattern Game 🔁',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '${_qIdx + 1} / $_kTotalQuestions  •  Score: $_score',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Progress bar
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (_qIdx + 1) / _kTotalQuestions,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF2DD4BF)),
            ),
          ),
        ),

        const Spacer(),

        // Instruction
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'What comes next?',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.80),
              fontSize: 16,
              fontWeight: FontWeight.w600,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Pattern row
        _PatternRow(
          pattern: _current,
          answeredId: _lastCorrect == true ? _selectedAnswer : null,
        ),

        const Spacer(),

        // Answer choices
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: choices.map((c) {
              Color? borderColor;
              Color bg = Colors.white.withValues(alpha: 0.10);

              if (_selectedAnswer == c) {
                final correct = _lastCorrect ?? false;
                borderColor = correct
                    ? const Color(0xFF22C55E)
                    : const Color(0xFFEF4444);
                bg = (correct
                        ? const Color(0xFF22C55E)
                        : const Color(0xFFEF4444))
                    .withValues(alpha: 0.20);
              }

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: GestureDetector(
                    onTap: _lastCorrect == null ? () => _onChoice(c) : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: borderColor ??
                              Colors.white.withValues(alpha: 0.25),
                          width: borderColor != null ? 2.5 : 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              _PatternDef.imgPath(c),
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const SizedBox(
                                  width: 60,
                                  height: 60,
                                  child: Icon(Icons.pets,
                                      color: Colors.white54, size: 40)),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _PatternDef.label(c),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.90),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const Spacer(),
      ],
    );
  }

  Widget _buildResult() {
    final stars = _score >= 12 ? 3 : _score >= 8 ? 2 : 1;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🎊', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            const Text(
              'Pattern Master!',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              '$_score / $_kTotalQuestions correct',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75), fontSize: 16),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                  stars, (_) => const Text('⭐', style: TextStyle(fontSize: 44))),
            ),
            const SizedBox(height: 36),
            _buildBtn(
              label: 'Play Again',
              icon: Icons.replay_rounded,
              color: const Color(0xFF0F766E),
              onTap: _restart,
            ),
            const SizedBox(height: 14),
            _buildBtn(
              label: 'Back',
              icon: Icons.arrow_back_rounded,
              color: Colors.white.withValues(alpha: 0.15),
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBtn({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration:
              BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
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

// ── Pattern row widget ────────────────────────────────────────────────────────

class _PatternRow extends StatelessWidget {
  const _PatternRow({required this.pattern, this.answeredId});
  final _PatternDef pattern;
  final String? answeredId;

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    // 6 boxes: 5 shown + 1 '?' — fit within screen with spacing
    final boxSize = ((screenW - 40 - 5 * 6) / 6).clamp(40.0, 58.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 5 shown elements
          ...pattern.shown.asMap().entries.map((e) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: _PatternBox(
                  animalId: e.value,
                  size: boxSize,
                ),
              )),
          // '?' box — shows answer image when correct
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: boxSize,
            height: boxSize,
            decoration: BoxDecoration(
              color: answeredId != null
                  ? const Color(0xFF22C55E).withValues(alpha: 0.15)
                  : Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: answeredId != null
                    ? const Color(0xFF22C55E)
                    : const Color(0xFF2DD4BF).withValues(alpha: 0.70),
                width: 2,
              ),
            ),
            child: answeredId != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          _PatternDef.imgPath(answeredId!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                              Icons.pets,
                              color: Colors.white54),
                        ),
                        Container(
                          color: const Color(0xFF22C55E)
                              .withValues(alpha: 0.30),
                          child: const Center(
                            child: Icon(Icons.check_rounded,
                                color: Colors.white, size: 22),
                          ),
                        ),
                      ],
                    ),
                  )
                : Center(
                    child: Text(
                      '?',
                      style: TextStyle(
                        color: const Color(0xFF2DD4BF),
                        fontSize: boxSize * 0.45,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PatternBox extends StatelessWidget {
  const _PatternBox({required this.animalId, required this.size});
  final String animalId;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Image.asset(
          _PatternDef.imgPath(animalId),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.pets, color: Colors.white54),
        ),
      ),
    );
  }
}
