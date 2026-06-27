import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'quiz_provider.dart';
import 'quiz_questions.dart';

class WeeklyQuizScreen extends ConsumerStatefulWidget {
  const WeeklyQuizScreen({super.key});

  @override
  ConsumerState<WeeklyQuizScreen> createState() => _WeeklyQuizScreenState();
}

class _WeeklyQuizScreenState extends ConsumerState<WeeklyQuizScreen>
    with TickerProviderStateMixin {
  late final List<QuizQuestion> _questions;
  late final FlutterTts _tts;

  int _current = 0;
  int _correct = 0;
  int? _selectedIdx;
  bool _answered = false;
  bool _done = false;

  late AnimationController _questionCtrl;
  late Animation<double> _questionFade;
  late AnimationController _optionCtrl;

  @override
  void initState() {
    super.initState();
    _questions = ref.read(weeklyQuestionsProvider);

    _questionCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _questionFade =
        CurvedAnimation(parent: _questionCtrl, curve: Curves.easeIn);

    _optionCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));

    _tts = FlutterTts();
    _tts.setSpeechRate(0.45);
    _tts.setPitch(1.1);

    _loadQuestion();
  }

  @override
  void dispose() {
    _tts.stop();
    _questionCtrl.dispose();
    _optionCtrl.dispose();
    super.dispose();
  }

  void _loadQuestion() {
    _questionCtrl.forward(from: 0);
    _optionCtrl.forward(from: 0);
    final q = _questions[_current];
    Future.delayed(const Duration(milliseconds: 300),
        () { if (mounted) _tts.speak(q.question); });
  }

  void _onOptionTap(int idx) {
    if (_answered) return;
    HapticFeedback.lightImpact();
    final correct = idx == _questions[_current].correctIndex;
    if (correct) _correct++;
    setState(() {
      _selectedIdx = idx;
      _answered = true;
    });
    if (correct) {
      _tts.speak('Correct! Well done!');
    } else {
      _tts.speak(
          'The answer is ${_questions[_current].options[_questions[_current].correctIndex]}');
    }
    Future.delayed(const Duration(milliseconds: 1800), _nextOrFinish);
  }

  void _nextOrFinish() {
    if (!mounted) return;
    if (_current + 1 >= _questions.length) {
      ref.read(weeklyQuizProvider.notifier).completeWeekly(_correct);
      setState(() => _done = true);
    } else {
      setState(() {
        _current++;
        _selectedIdx = null;
        _answered = false;
      });
      _loadQuestion();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0C1A0F), Color(0xFF14532D), Color(0xFF065F46)],
          ),
        ),
        child: SafeArea(
          child: _done ? _buildResult() : _buildQuiz(),
        ),
      ),
    );
  }

  // ── Quiz ───────────────────────────────────────────────────────────────────

  Widget _buildQuiz() {
    final q = _questions[_current];
    return Column(
      children: [
        _buildHeader(),
        _buildProgressBar(),
        const SizedBox(height: 12),
        Expanded(
          child: FadeTransition(
            opacity: _questionFade,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _buildQuestionCard(q),
                  const SizedBox(height: 20),
                  _buildOptions(q),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              _tts.stop();
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.close_rounded, color: Colors.white70),
          ),
          const Text('📚', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          const Text(
            'Weekly Quiz',
            style: TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => _tts.speak(_questions[_current].question),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.volume_up_rounded,
                  color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${_current + 1} of ${_questions.length}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                '$_correct correct',
                style: const TextStyle(
                    color: Color(0xFF34D399),
                    fontSize: 12,
                    fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (_current + 1) / _questions.length,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              valueColor:
                  const AlwaysStoppedAnimation(Color(0xFF34D399)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(QuizQuestion q) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          if (q.imagePath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                q.imagePath!,
                height: 150,
                width: double.infinity,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Text(
                  q.emoji ?? '❓',
                  style: const TextStyle(fontSize: 72),
                ),
              ),
            )
          else
            Text(q.emoji ?? '❓', style: const TextStyle(fontSize: 72)),
          const SizedBox(height: 16),
          Text(
            q.question,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptions(QuizQuestion q) {
    return Column(
      children: List.generate(q.options.length, (i) {
        return AnimatedBuilder(
          animation: _optionCtrl,
          builder: (_, child) {
            final delay = i * 0.12;
            final t =
                ((_optionCtrl.value - delay) / (1 - delay)).clamp(0.0, 1.0);
            return Transform.translate(
              offset: Offset(0, 30 * (1 - t)),
              child: Opacity(opacity: t, child: child),
            );
          },
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _WeeklyOptionButton(
              text: q.options[i],
              state: _answered
                  ? (i == q.correctIndex
                      ? _WOptionState.correct
                      : i == _selectedIdx
                          ? _WOptionState.wrong
                          : _WOptionState.neutral)
                  : _WOptionState.idle,
              onTap: () => _onOptionTap(i),
            ),
          ),
        );
      }),
    );
  }

  // ── Result ─────────────────────────────────────────────────────────────────

  Widget _buildResult() {
    final state = ref.watch(weeklyQuizProvider);
    final pct = _correct / _questions.length;
    final isPerfect = _correct == _questions.length;

    final emoji = isPerfect ? '🏆' : pct >= 0.75 ? '⭐' : pct >= 0.5 ? '💪' : '📚';
    final message = isPerfect
        ? 'Perfect! You aced the week!'
        : pct >= 0.75
            ? 'Excellent work this week!'
            : pct >= 0.5
                ? 'Good effort! Keep learning!'
                : 'Keep studying, you\'ll improve!';

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 72)),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$_correct',
                        style: const TextStyle(
                          color: Color(0xFF34D399),
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        ' / ${_questions.length}',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 28),
                      ),
                    ],
                  ),
                  const Text('correct answers',
                      style: TextStyle(color: Colors.white54, fontSize: 13)),
                  const SizedBox(height: 10),
                  if (state.bestScore > 0)
                    Text(
                      'Personal best: ${state.bestScore}/${_questions.length}',
                      style: const TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.w700,
                          fontSize: 13),
                    ),
                  if (isPerfect) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.amber.withValues(alpha: 0.4)),
                      ),
                      child: const Text(
                        '🏅 Perfect Week badge earned!',
                        style: TextStyle(
                            color: Colors.amber,
                            fontWeight: FontWeight.w800,
                            fontSize: 13),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done!',
                  style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Option button (green theme) ───────────────────────────────────────────────

enum _WOptionState { idle, correct, wrong, neutral }

class _WeeklyOptionButton extends StatelessWidget {
  const _WeeklyOptionButton({
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String text;
  final _WOptionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color border;
    final Color textColor;
    final Widget? trailingIcon;

    switch (state) {
      case _WOptionState.correct:
        bg = const Color(0xFF065F46).withValues(alpha: 0.85);
        border = const Color(0xFF34D399);
        textColor = const Color(0xFF34D399);
        trailingIcon = const Icon(Icons.check_circle_rounded,
            color: Color(0xFF34D399), size: 22);
      case _WOptionState.wrong:
        bg = const Color(0xFF7F1D1D).withValues(alpha: 0.85);
        border = const Color(0xFFEF4444);
        textColor = const Color(0xFFFCA5A5);
        trailingIcon = const Icon(Icons.cancel_rounded,
            color: Color(0xFFEF4444), size: 22);
      case _WOptionState.neutral:
        bg = Colors.white.withValues(alpha: 0.04);
        border = Colors.white.withValues(alpha: 0.08);
        textColor = Colors.white38;
        trailingIcon = null;
      case _WOptionState.idle:
        bg = Colors.white.withValues(alpha: 0.08);
        border = Colors.white.withValues(alpha: 0.18);
        textColor = Colors.white;
        trailingIcon = null;
    }

    return GestureDetector(
      onTap: state == _WOptionState.idle ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (trailingIcon != null) trailingIcon,
          ],
        ),
      ),
    );
  }
}
