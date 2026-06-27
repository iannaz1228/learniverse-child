import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../shared/providers/profile_provider.dart';

// ── Round data — one ABC image per round ──────────────────────────────────────

class _Item {
  const _Item(this.id, this.label, this.plural);
  final String id;     // abc image filename (no extension)
  final String label;
  final String plural;
  String get path => 'assets/images/abc/$id.png';
}

const _kItems = <_Item>[
  _Item('apple',     'Apple',     'apples'),
  _Item('banana',    'Banana',    'bananas'),
  _Item('corn',      'Corn',      'corns'),
  _Item('dog',       'Dog',       'dogs'),
  _Item('hat',       'Hat',       'hats'),
  _Item('juice',     'Juice',     'juices'),
  _Item('lamb',      'Lamb',      'lambs'),
  _Item('octopus',   'Octopus',   'octopuses'),
  _Item('pizza',     'Pizza',     'pizzas'),
  _Item('umbrella',  'Umbrella',  'umbrellas'),
];

enum _Phase { counting, answering }

// ── Screen ────────────────────────────────────────────────────────────────────

class CountingTapScreen extends ConsumerStatefulWidget {
  const CountingTapScreen({super.key});

  @override
  ConsumerState<CountingTapScreen> createState() => _CountingTapScreenState();
}

class _CountingTapScreenState extends ConsumerState<CountingTapScreen> {
  int _round = 0; // 0–9  → count = round + 1
  int _score = 0;
  bool _done = false;

  late _Item _item;
  late int _count;
  late List<Offset> _relPositions; // fractional [0,1]
  final Set<int> _tapped = {};
  _Phase _phase = _Phase.counting;
  late List<int> _choices;
  int? _pickedAnswer;
  bool? _pickCorrect;

  late FlutterTts _tts;

  @override
  void initState() {
    super.initState();
    _tts = FlutterTts()..setSpeechRate(0.48);
    _setupRound(0);
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  void _setupRound(int round) {
    final rng = math.Random(round * 1337 + 42);
    _round = round;
    _count = round + 1;
    _item = _kItems[round % _kItems.length];
    _relPositions = _generatePositions(_count, rng);
    _tapped.clear();
    _phase = _Phase.counting;
    _choices = _buildChoices(_count, rng);
    _pickedAnswer = null;
    _pickCorrect = null;
  }

  List<Offset> _generatePositions(int n, math.Random rng) {
    const minDist = 0.20;
    final out = <Offset>[];
    int attempts = 0;
    while (out.length < n && attempts < 600) {
      final x = rng.nextDouble() * 0.78 + 0.11;
      final y = rng.nextDouble() * 0.72 + 0.12;
      final p = Offset(x, y);
      if (out.every((q) => (p - q).distance >= minDist)) out.add(p);
      attempts++;
    }
    // fallback: fill remaining without distance check
    while (out.length < n) {
      out.add(Offset(
        rng.nextDouble() * 0.78 + 0.11,
        rng.nextDouble() * 0.72 + 0.12,
      ));
    }
    return out;
  }

  List<int> _buildChoices(int correct, math.Random rng) {
    final pool = <int>{};
    for (int d = 1; d <= 4; d++) {
      if (correct - d >= 1) pool.add(correct - d);
      if (correct + d <= 10) pool.add(correct + d);
    }
    final others = pool.toList()..shuffle(rng);
    final result = [correct, ...others.take(3)];
    result.shuffle(rng);
    return result;
  }

  void _onObjectTap(int idx) {
    if (_phase != _Phase.counting) return;
    if (_tapped.contains(idx)) return;
    setState(() => _tapped.add(idx));
    HapticFeedback.lightImpact();
    _tts.speak('${_tapped.length}');
    if (_tapped.length == _count) {
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) setState(() => _phase = _Phase.answering);
        _tts.speak('How many ${_item.plural}?');
      });
    }
  }

  void _onAnswer(int choice) {
    if (_pickedAnswer != null) return; // debounce
    final correct = choice == _count;
    setState(() {
      _pickedAnswer = choice;
      _pickCorrect = correct;
    });
    if (correct) {
      HapticFeedback.mediumImpact();
      ref.read(profileProvider.notifier).recordLesson(5, 1);
      _tts.speak('Correct! $choice ${_item.plural}!');
      setState(() => _score++);
      Future.delayed(const Duration(milliseconds: 900), _nextRound);
    } else {
      HapticFeedback.heavyImpact();
      _tts.speak('Try again!');
      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        setState(() {
          _pickedAnswer = null;
          _pickCorrect = null;
          _tapped.clear();
          _phase = _Phase.counting;
        });
      });
    }
  }

  void _nextRound() {
    if (_round >= 9) {
      setState(() => _done = true);
      _tts.speak('Amazing! You finished all the rounds!');
    } else {
      setState(() => _setupRound(_round + 1));
      _tts.speak('Round ${_round + 1}!');
    }
  }

  void _restart() {
    setState(() {
      _score = 0;
      _done = false;
      _setupRound(0);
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
              Color(0xFF1C0A00),
              Color(0xFF78350F),
              Color(0xFFB45309),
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
                      'Counting Tap 🔢',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Round ${_round + 1} / 10  •  Score: $_score',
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
              value: (_round + 1) / 10,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: const AlwaysStoppedAnimation(Color(0xFFFBBF24)),
            ),
          ),
        ),

        // Instruction
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(
              _phase == _Phase.counting
                  ? 'Tap each ${_item.label.toLowerCase()}!'
                  : 'How many ${_item.plural}?',
              key: ValueKey(_phase),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),

        // Canvas
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LayoutBuilder(
              builder: (_, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                return Stack(
                  children: [
                    for (int i = 0; i < _count; i++)
                      Positioned(
                        left: _relPositions[i].dx * w - 28,
                        top: _relPositions[i].dy * h - 28,
                        child: _ObjectWidget(
                          imagePath: _item.path,
                          isTapped: _tapped.contains(i),
                          onTap: () => _onObjectTap(i),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),

        // Answer buttons (appear in answering phase)
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          child: _phase == _Phase.answering
              ? _buildAnswerButtons()
              : const SizedBox.shrink(),
        ),

        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildAnswerButtons() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Row(
        children: _choices.map((n) {
          final isPicked = _pickedAnswer == n;
          final isCorrect = isPicked && (_pickCorrect ?? false);
          final isWrong = isPicked && !(_pickCorrect ?? true);
          final bg = isCorrect
              ? const Color(0xFF22C55E).withValues(alpha: 0.25)
              : isWrong
                  ? const Color(0xFFEF4444).withValues(alpha: 0.25)
                  : Colors.white.withValues(alpha: 0.15);
          final border = isCorrect
              ? const Color(0xFF22C55E)
              : isWrong
                  ? const Color(0xFFEF4444)
                  : Colors.white.withValues(alpha: 0.35);

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: GestureDetector(
                onTap: _pickedAnswer == null ? () => _onAnswer(n) : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 72,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: border, width: isPicked ? 2.5 : 1.5),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$n',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (isCorrect) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.check_circle_rounded,
                              color: Color(0xFF22C55E), size: 20),
                        ] else if (isWrong) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.cancel_rounded,
                              color: Color(0xFFEF4444), size: 20),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildResult() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            const Text(
              'Well done!',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              'You got $_score / 10 correct!',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75), fontSize: 16),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_score >= 4) const Text('⭐', style: TextStyle(fontSize: 44)),
                if (_score >= 7) const Text('⭐', style: TextStyle(fontSize: 44)),
                if (_score >= 10) const Text('⭐', style: TextStyle(fontSize: 44)),
              ],
            ),
            const SizedBox(height: 36),
            _buildBtn(
              label: 'Play Again',
              icon: Icons.replay_rounded,
              color: const Color(0xFF92400E),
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

// ── Object widget ─────────────────────────────────────────────────────────────

class _ObjectWidget extends StatefulWidget {
  const _ObjectWidget({
    required this.imagePath,
    required this.isTapped,
    required this.onTap,
  });
  final String imagePath;
  final bool isTapped;
  final VoidCallback onTap;

  @override
  State<_ObjectWidget> createState() => _ObjectWidgetState();
}

class _ObjectWidgetState extends State<_ObjectWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 200));
    _scale = Tween(begin: 1.0, end: 0.80)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(_ObjectWidget old) {
    super.didUpdateWidget(old);
    if (widget.isTapped && !old.isTapped) {
      _ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.isTapped ? null : widget.onTap,
      child: ScaleTransition(
        scale: _scale,
        child: SizedBox(
          width: 56,
          height: 56,
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  widget.imagePath,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.image, color: Colors.white54, size: 40),
                ),
              ),
              if (widget.isTapped)
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E).withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: Colors.white, size: 30),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
