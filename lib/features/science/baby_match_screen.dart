import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../shared/providers/profile_provider.dart';

// ── Pair data ─────────────────────────────────────────────────────────────────

class _PairDef {
  const _PairDef({
    required this.parentId,
    required this.parentName,
    required this.babyId,
    required this.babyName,
  });

  final String parentId;
  final String parentName;
  final String babyId;
  final String babyName;

  String get parentImg => 'assets/images/animals/$parentId.jpg';
  String get babyImg   => 'assets/images/animals/$babyId.jpg';
}

const _kPairs = <_PairDef>[
  _PairDef(parentId: 'bear',     parentName: 'Bear',      babyId: 'bearcub',        babyName: 'Bear Cub'),
  _PairDef(parentId: 'deer',     parentName: 'Deer',      babyId: 'deerfoal',       babyName: 'Fawn'),
  _PairDef(parentId: 'hippo',    parentName: 'Hippo',     babyId: 'hippocalf',      babyName: 'Hippo Calf'),
  _PairDef(parentId: 'horse',    parentName: 'Horse',     babyId: 'horsefoal',      babyName: 'Foal'),
  _PairDef(parentId: 'lion',     parentName: 'Lion',      babyId: 'lioncub',        babyName: 'Lion Cub'),
  _PairDef(parentId: 'moose',    parentName: 'Moose',     babyId: 'moosecalf',      babyName: 'Moose Calf'),
  _PairDef(parentId: 'owl',      parentName: 'Owl',       babyId: 'owlet',          babyName: 'Owlet'),
  _PairDef(parentId: 'ox',       parentName: 'Ox',        babyId: 'oxcalf',         babyName: 'Ox Calf'),
  _PairDef(parentId: 'dog',      parentName: 'Dog',       babyId: 'puppy',          babyName: 'Puppy'),
  _PairDef(parentId: 'wildboar', parentName: 'Wild Boar', babyId: 'wildboarpiglet', babyName: 'Piglet'),
];

// 10 visually distinct line colors — one per pair
const _kLineColors = [
  Color(0xFFEF4444), // red
  Color(0xFFF97316), // orange
  Color(0xFFEAB308), // yellow
  Color(0xFF22C55E), // green
  Color(0xFF06B6D4), // cyan
  Color(0xFF3B82F6), // blue
  Color(0xFF8B5CF6), // purple
  Color(0xFFEC4899), // pink
  Color(0xFF14B8A6), // teal
  Color(0xFFF59E0B), // amber
];

const _kPairsPerRound = 5;

// ── Screen ────────────────────────────────────────────────────────────────────

class BabyMatchScreen extends ConsumerStatefulWidget {
  const BabyMatchScreen({super.key});

  @override
  ConsumerState<BabyMatchScreen> createState() => _BabyMatchScreenState();
}

class _BabyMatchScreenState extends ConsumerState<BabyMatchScreen>
    with SingleTickerProviderStateMixin {
  late List<_PairDef> _allPairs;
  int _round = 0;
  bool _done = false;

  late List<_PairDef> _roundPairs;
  late List<_PairDef> _shuffledBabies;
  late Map<String, Color> _pairColors;

  final Map<String, String> _matched = {};
  String? _selectedParentId;
  String? _wrongParentId;
  String? _wrongBabyId;

  Offset? _dragStart;
  Offset? _dragCurrent;

  final _stackKey = GlobalKey();
  // Keys point to the connector dots for precise line endpoints
  final Map<String, GlobalKey> _parentDotKeys = {};
  final Map<String, GlobalKey> _babyDotKeys = {};

  late FlutterTts _tts;
  late AnimationController _shakeCtrl;
  late Animation<double> _shakeAnim;

  int _score = 0;

  @override
  void initState() {
    super.initState();
    _allPairs = List<_PairDef>.from(_kPairs)..shuffle(math.Random());
    _tts = FlutterTts()..setSpeechRate(0.48);
    _shakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _shakeAnim = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -6.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -6.0, end: 6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6.0, end: 0.0), weight: 1),
    ]).animate(_shakeCtrl);
    _setupRound(0);
  }

  @override
  void dispose() {
    _tts.stop();
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _setupRound(int round) {
    final start = round * _kPairsPerRound;
    _round = round;
    _roundPairs = _allPairs.sublist(start, start + _kPairsPerRound);
    _shuffledBabies = List<_PairDef>.from(_roundPairs)..shuffle(math.Random());
    _pairColors = {
      for (var i = 0; i < _roundPairs.length; i++)
        _roundPairs[i].parentId: _kLineColors[start + i],
    };
    _matched.clear();
    _selectedParentId = null;
    _wrongParentId = null;
    _wrongBabyId = null;
    _dragStart = null;
    _dragCurrent = null;

    for (final p in _roundPairs) {
      _parentDotKeys[p.parentId] = GlobalKey();
      _babyDotKeys[p.babyId] = GlobalKey();
    }
  }

  // ── Interaction ──────────────────────────────────────────────────────────────

  void _onParentTap(_PairDef pair) {
    if (_matched.containsKey(pair.parentId)) return;
    setState(() {
      _selectedParentId =
          _selectedParentId == pair.parentId ? null : pair.parentId;
      _dragStart = _centerOf(_parentDotKeys[pair.parentId]);
      _dragCurrent = null;
    });
    HapticFeedback.lightImpact();
    _tts.speak(pair.parentName);
  }

  void _onBabyTap(_PairDef baby) {
    if (_selectedParentId == null) return;
    final parentPair =
        _roundPairs.firstWhere((p) => p.parentId == _selectedParentId);
    final isCorrect = parentPair.babyId == baby.babyId;

    if (isCorrect) {
      HapticFeedback.mediumImpact();
      setState(() {
        _matched[_selectedParentId!] = baby.babyId;
        _selectedParentId = null;
        _dragStart = null;
        _dragCurrent = null;
        _score++;
      });
      _tts.speak('${baby.babyName}! Great match!');
      if (_matched.length == _roundPairs.length) {
        Future.delayed(const Duration(milliseconds: 700), _onRoundComplete);
      }
    } else {
      setState(() {
        _wrongParentId = _selectedParentId;
        _wrongBabyId = baby.babyId;
      });
      _shakeCtrl.forward(from: 0);
      HapticFeedback.heavyImpact();
      _tts.speak('Try again!');
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() {
            _wrongParentId = null;
            _wrongBabyId = null;
            _selectedParentId = null;
            _dragStart = null;
            _dragCurrent = null;
          });
        }
      });
    }
  }

  void _onRoundComplete() {
    ref.read(profileProvider.notifier).addXpAndCoins(15, 4);
    if (_round == 0 && _allPairs.length > _kPairsPerRound) {
      setState(() => _setupRound(1));
      _tts.speak('Amazing! Round 2 — can you match them all?');
    } else {
      setState(() => _done = true);
      _tts.speak('Fantastic! You matched all the babies!');
    }
  }

  void _restart() {
    setState(() {
      _allPairs = List<_PairDef>.from(_kPairs)..shuffle(math.Random());
      _done = false;
      _score = 0;
      _setupRound(0);
    });
  }

  // ── Position helpers ─────────────────────────────────────────────────────────

  Offset? _centerOf(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final stackBox =
        _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null) return null;
    final global = box.localToGlobal(box.size.center(Offset.zero));
    return stackBox.globalToLocal(global);
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0C1A0C),
              Color(0xFF1A2E1A),
              Color(0xFF14532D),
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
    final totalRounds = (_allPairs.length / _kPairsPerRound).ceil();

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
                      'Baby Match 🍼',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Round ${_round + 1} of $totalRounds  •  ${_matched.length}/${_roundPairs.length} matched',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _matched.length / _roundPairs.length,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF4ADE80)),
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Text(
            'Tap a parent, then tap its baby!',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.60),
              fontSize: 12,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),

        // Game area
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
            child: Stack(
              key: _stackKey,
              children: [
                // Two columns
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Left: parents
                    Expanded(
                      child: Column(
                        children: _roundPairs
                            .map((p) => Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 4),
                                    child: _ParentCard(
                                      pair: p,
                                      color: _pairColors[p.parentId]!,
                                      isSelected:
                                          _selectedParentId == p.parentId,
                                      isMatched:
                                          _matched.containsKey(p.parentId),
                                      isWrong: _wrongParentId == p.parentId,
                                      dotKey: _parentDotKeys[p.parentId]!,
                                      onTap: () => _onParentTap(p),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ),

                    const SizedBox(width: 4),

                    // Right: babies (shuffled)
                    Expanded(
                      child: AnimatedBuilder(
                        animation: _shakeAnim,
                        builder: (_, child) => Transform.translate(
                          offset: Offset(_shakeAnim.value, 0),
                          child: child,
                        ),
                        child: Column(
                          children: _shuffledBabies
                              .map((b) => Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 4),
                                      child: _BabyCard(
                                        pair: b,
                                        matchedColor: _matched.entries
                                            .where((e) => e.value == b.babyId)
                                            .map((e) => _pairColors[e.key]!)
                                            .firstOrNull,
                                        isWrong: _wrongBabyId == b.babyId,
                                        dotKey: _babyDotKeys[b.babyId]!,
                                        onTap: () => _onBabyTap(b),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                ),

                // Lines overlay
                IgnorePointer(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _LinesPainter(
                      roundPairs: _roundPairs,
                      matched: _matched,
                      pairColors: _pairColors,
                      parentDotKeys: _parentDotKeys,
                      babyDotKeys: _babyDotKeys,
                      stackKey: _stackKey,
                      selectedParentId: _selectedParentId,
                      dragCurrent: _dragCurrent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResult() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🎊', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            const Text(
              'All Matched!',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              'You matched $_score / ${_kPairs.length} pairs!',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75), fontSize: 16),
            ),
            const SizedBox(height: 24),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('⭐', style: TextStyle(fontSize: 44)),
                Text('⭐', style: TextStyle(fontSize: 44)),
                Text('⭐', style: TextStyle(fontSize: 44)),
              ],
            ),
            const SizedBox(height: 36),
            _Btn(
              label: 'Play Again',
              icon: Icons.replay_rounded,
              color: const Color(0xFF15803D),
              onTap: _restart,
            ),
            const SizedBox(height: 14),
            _Btn(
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
}

// ── Parent card (image top, name bottom, dot on RIGHT edge) ───────────────────

class _ParentCard extends StatelessWidget {
  const _ParentCard({
    required this.pair,
    required this.color,
    required this.isSelected,
    required this.isMatched,
    required this.isWrong,
    required this.dotKey,
    required this.onTap,
  });

  final _PairDef pair;
  final Color color;
  final bool isSelected;
  final bool isMatched;
  final bool isWrong;
  final GlobalKey dotKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = isMatched
        ? color
        : isSelected
            ? color
            : isWrong
                ? const Color(0xFFEF4444)
                : Colors.white.withValues(alpha: 0.15);

    return GestureDetector(
      onTap: isMatched ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isMatched
              ? color.withValues(alpha: 0.18)
              : isSelected
                  ? color.withValues(alpha: 0.22)
                  : Colors.white.withValues(alpha: 0.07),
          border: Border.all(
            color: borderColor,
            width: isSelected || isMatched ? 2.5 : 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.40),
                    blurRadius: 12,
                    spreadRadius: 1,
                  )
                ]
              : [],
        ),
        child: Row(
          children: [
            // Card content: image top, name bottom
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Image
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 6, 4, 3),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.30),
                          child: Image.asset(
                            pair.parentImg,
                            fit: BoxFit.contain,
                            width: double.infinity,
                            height: double.infinity,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.pets, color: Colors.white54),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Name
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 0, 4, 5),
                    child: Text(
                      pair.parentName,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isMatched
                            ? color
                            : Colors.white
                                .withValues(alpha: isSelected ? 1.0 : 0.85),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Right-edge connector dot
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Container(
                key: dotKey,
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isMatched ? color : color.withValues(alpha: 0.75),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.40), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                        color: color.withValues(alpha: 0.55), blurRadius: 5)
                  ],
                ),
                child: isMatched
                    ? const Icon(Icons.check, color: Colors.white, size: 10)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Baby card (dot on LEFT edge, image top, name bottom) ─────────────────────

class _BabyCard extends StatelessWidget {
  const _BabyCard({
    required this.pair,
    required this.matchedColor,
    required this.isWrong,
    required this.dotKey,
    required this.onTap,
  });

  final _PairDef pair;
  final Color? matchedColor;
  final bool isWrong;
  final GlobalKey dotKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isMatched = matchedColor != null;
    final borderColor = isMatched
        ? matchedColor!
        : isWrong
            ? const Color(0xFFEF4444)
            : Colors.white.withValues(alpha: 0.15);

    final dotColor = isMatched
        ? matchedColor!
        : isWrong
            ? const Color(0xFFEF4444)
            : Colors.white.withValues(alpha: 0.30);

    return GestureDetector(
      onTap: isMatched ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isMatched
              ? matchedColor!.withValues(alpha: 0.18)
              : isWrong
                  ? const Color(0xFFEF4444).withValues(alpha: 0.15)
                  : Colors.white.withValues(alpha: 0.07),
          border: Border.all(
            color: borderColor,
            width: isMatched ? 2.5 : 1.2,
          ),
          boxShadow: isMatched
              ? [
                  BoxShadow(
                    color: matchedColor!.withValues(alpha: 0.35),
                    blurRadius: 10,
                  )
                ]
              : [],
        ),
        child: Row(
          children: [
            // Left-edge connector dot
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Container(
                key: dotKey,
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dotColor,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.40), width: 1.5),
                  boxShadow: isMatched
                      ? [
                          BoxShadow(
                              color: matchedColor!.withValues(alpha: 0.55),
                              blurRadius: 5)
                        ]
                      : [],
                ),
                child: isMatched
                    ? const Icon(Icons.check, color: Colors.white, size: 10)
                    : null,
              ),
            ),
            // Card content: image top, name bottom
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 6, 6, 3),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.30),
                          child: Image.asset(
                            pair.babyImg,
                            fit: BoxFit.contain,
                            width: double.infinity,
                            height: double.infinity,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.child_care, color: Colors.white54),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 6, 5),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: isMatched
                          ? Text(
                              pair.babyName,
                              key: const ValueKey('name'),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: matchedColor!,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : Text(
                              '???',
                              key: const ValueKey('hidden'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.30),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                              ),
                            ),
                    ),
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

// ── Lines painter ─────────────────────────────────────────────────────────────

class _LinesPainter extends CustomPainter {
  const _LinesPainter({
    required this.roundPairs,
    required this.matched,
    required this.pairColors,
    required this.parentDotKeys,
    required this.babyDotKeys,
    required this.stackKey,
    required this.selectedParentId,
    required this.dragCurrent,
  });

  final List<_PairDef> roundPairs;
  final Map<String, String> matched;
  final Map<String, Color> pairColors;
  final Map<String, GlobalKey> parentDotKeys;
  final Map<String, GlobalKey> babyDotKeys;
  final GlobalKey stackKey;
  final String? selectedParentId;
  final Offset? dragCurrent;

  @override
  void paint(Canvas canvas, Size size) {
    final stackBox =
        stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null) return;

    for (final pair in roundPairs) {
      if (!matched.containsKey(pair.parentId)) continue;
      final from = _localCenter(parentDotKeys[pair.parentId], stackBox);
      final to   = _localCenter(babyDotKeys[pair.babyId], stackBox);
      if (from == null || to == null) continue;

      _drawLine(canvas, from, to, pairColors[pair.parentId]!, width: 3.5);
    }
  }

  void _drawLine(Canvas canvas, Offset from, Offset to, Color color,
      {double width = 3.0}) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final mid = Offset((from.dx + to.dx) / 2, (from.dy + to.dy) / 2);
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(mid.dx, mid.dy - 20, to.dx, to.dy);

    // Glow
    canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.25)
          ..strokeWidth = width + 6
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawPath(path, paint);
  }

  Offset? _localCenter(GlobalKey? key, RenderBox stackBox) {
    final box = key?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final global = box.localToGlobal(box.size.center(Offset.zero));
    return stackBox.globalToLocal(global);
  }

  @override
  bool shouldRepaint(_LinesPainter old) =>
      old.matched.length != matched.length ||
      old.selectedParentId != selectedParentId ||
      old.dragCurrent != dragCurrent;
}

// ── Button ────────────────────────────────────────────────────────────────────

class _Btn extends StatelessWidget {
  const _Btn({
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
              color: color, borderRadius: BorderRadius.circular(18)),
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
