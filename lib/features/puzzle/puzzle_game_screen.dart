import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../routes/app_router.dart';
import 'puzzle_provider.dart';

// ── Game screen ───────────────────────────────────────────────────────────────

class PuzzleGameScreen extends ConsumerStatefulWidget {
  const PuzzleGameScreen({super.key, required this.stageIdx});
  final int stageIdx;

  @override
  ConsumerState<PuzzleGameScreen> createState() => _PuzzleGameScreenState();
}

class _PuzzleGameScreenState extends ConsumerState<PuzzleGameScreen>
    with SingleTickerProviderStateMixin {
  late PuzzleStageDef _def;
  late int _n;
  late int _pieceCount;
  late List<int> _tray;
  late Map<int, int> _board;   // slotId → pieceId (correct placements only)
  late Set<int> _flashSlots;   // red-flash on wrong drop

  int _mistakes = 0;
  bool _complete = false;

  late FlutterTts _tts;
  late AudioPlayer _tapPlayer;
  late AudioPlayer _rewardPlayer;

  @override
  void initState() {
    super.initState();
    _def = puzzleStageDef(widget.stageIdx);
    _n = _def.gridSize;
    _pieceCount = _n * _n;

    final allPieces = List<int>.generate(_pieceCount, (i) => i);
    final rng = math.Random(widget.stageIdx * 37 + 11);
    allPieces.shuffle(rng);
    _tray = allPieces;
    _board = {};
    _flashSlots = {};

    _tts = FlutterTts()..setSpeechRate(0.45);
    _tapPlayer = AudioPlayer();
    _rewardPlayer = AudioPlayer();
    _initAudio();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tts.speak('Put the pieces together! Build ${_def.label}!');
    });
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
    super.dispose();
  }

  // ── Piece rendering ─────────────────────────────────────────────────────────

  Widget _buildPiece(int pieceId, double pieceSize, {double opacity = 1.0}) {
    final row = pieceId ~/ _n;
    final col = pieceId % _n;
    // Alignment maps (row,col) → Alignment(-1..1, -1..1) so each corner/edge
    // of the large image aligns to the matching corner/edge of the small cell.
    final ax = _n == 1 ? 0.0 : -1.0 + col * 2.0 / (_n - 1);
    final ay = _n == 1 ? 0.0 : -1.0 + row * 2.0 / (_n - 1);
    return Opacity(
      opacity: opacity,
      child: SizedBox(
        width: pieceSize,
        height: pieceSize,
        child: ClipRect(
          // OverflowBox breaks the tight-constraint chain so the Image renders
          // at the full grid size (pieceSize * _n) instead of just pieceSize.
          child: OverflowBox(
            alignment: Alignment(ax, ay),
            minWidth: pieceSize * _n,
            maxWidth: pieceSize * _n,
            minHeight: pieceSize * _n,
            maxHeight: pieceSize * _n,
            child: Image.asset(
              _def.imagePath,
              width: pieceSize * _n,
              height: pieceSize * _n,
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    );
  }

  // ── Drop handler ────────────────────────────────────────────────────────────

  void _onPiecePlaced(int slotId, int pieceId) {
    if (pieceId != slotId) {
      // Wrong placement
      _mistakes++;
      HapticFeedback.mediumImpact();
      _tts.speak('Try again!');
      setState(() => _flashSlots.add(slotId));
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) setState(() => _flashSlots.remove(slotId));
      });
      return;
    }
    // Correct placement
    HapticFeedback.lightImpact();
    _tapPlayer.seek(Duration.zero);
    _tapPlayer.play();
    _tts.speak('Great!');
    setState(() {
      _tray.remove(pieceId);
      _board[slotId] = pieceId;
    });
    if (_board.length == _pieceCount) _finish();
  }

  void _finish() {
    if (_complete) return;
    setState(() => _complete = true);
    final stars = calcPuzzleStars(_mistakes);
    ref.read(puzzleChallengeProvider.notifier).completeStage(widget.stageIdx, stars);
    _rewardPlayer.seek(Duration.zero);
    _rewardPlayer.play();
    final msg = stars == 3
        ? 'Amazing! Perfect puzzle!'
        : stars == 2
            ? 'Well done!'
            : 'Good try!';
    _tts.speak(msg);
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _showResult(stars);
    });
  }

  void _showResult(int stars) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ResultDialog(
        stageIdx: widget.stageIdx,
        def: _def,
        stars: stars,
        mistakes: _mistakes,
        onNext: () {
          Navigator.of(context).pop();
          final nextIdx =
              ref.read(puzzleChallengeProvider.notifier).nextStageIndex();
          if (nextIdx < kPuzzleStageCount) {
            context.pushReplacement(AppRoutes.puzzleGame, extra: nextIdx);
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

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final pieceSize = (sw * 0.90) / _n;
    final boardSize = pieceSize * _n;
    final trayPieceSize = pieceSize * 0.82;
    final chapter = puzzleChapterFor(widget.stageIdx);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF451A03), Color(0xFF78350F), Color(0xFFF97316)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _PuzzleGameHeader(
                chapter: chapter,
                def: _def,
                mistakes: _mistakes,
                placed: _board.length,
                total: _pieceCount,
                onBack: () => context.pop(),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildBoard(boardSize, pieceSize),
                    _buildTray(trayPieceSize),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Board ───────────────────────────────────────────────────────────────────

  Widget _buildBoard(double boardSize, double pieceSize) {
    return Center(
      child: Container(
        width: boardSize,
        height: boardSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: _n,
            ),
            itemCount: _pieceCount,
            itemBuilder: (_, slotId) => _buildSlot(slotId, pieceSize),
          ),
        ),
      ),
    );
  }

  Widget _buildSlot(int slotId, double pieceSize) {
    final placedPieceId = _board[slotId];
    final isFlashing = _flashSlots.contains(slotId);

    return DragTarget<int>(
      onWillAcceptWithDetails: (details) => !_board.containsKey(slotId),
      onAcceptWithDetails: (details) => _onPiecePlaced(slotId, details.data),
      builder: (context, candidates, _) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            border: Border.all(
              color: isFlashing
                  ? const Color(0xFFEF4444)
                  : candidates.isNotEmpty
                      ? Colors.white.withValues(alpha: 0.8)
                      : Colors.white.withValues(alpha: 0.25),
              width: isFlashing || candidates.isNotEmpty ? 2.5 : 1.0,
            ),
            color: isFlashing
                ? const Color(0xFFEF4444).withValues(alpha: 0.25)
                : candidates.isNotEmpty
                    ? Colors.white.withValues(alpha: 0.2)
                    : Colors.transparent,
          ),
          child: placedPieceId != null
              ? _buildPiece(placedPieceId, pieceSize)
              : _buildPiece(slotId, pieceSize, opacity: 0.20),
        );
      },
    );
  }

  // ── Tray ────────────────────────────────────────────────────────────────────

  Widget _buildTray(double pieceSize) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            _tray.isEmpty ? '🎉 All placed!' : 'Drag a piece up ↑',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 13,
                fontWeight: FontWeight.w600,
                shadows: const [Shadow(color: Colors.black38, blurRadius: 4)]),
          ),
        ),
        if (_tray.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '👆👆 Use two fingers to scroll',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 11),
            ),
          ),
        SizedBox(
          height: pieceSize + 16,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: _tray
                .map((pieceId) => _buildDraggablePiece(pieceId, pieceSize))
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDraggablePiece(int pieceId, double pieceSize) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Draggable<int>(
        data: pieceId,
        childWhenDragging: Opacity(
          opacity: 0.35,
          child: _buildPiece(pieceId, pieceSize),
        ),
        feedback: Material(
          color: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: _buildPiece(pieceId, pieceSize),
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.55), width: 1.5),
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: _buildPiece(pieceId, pieceSize),
        ),
      ),
    );
  }
}

// ── Game header ───────────────────────────────────────────────────────────────

class _PuzzleGameHeader extends StatelessWidget {
  const _PuzzleGameHeader({
    required this.chapter,
    required this.def,
    required this.mistakes,
    required this.placed,
    required this.total,
    required this.onBack,
  });
  final PuzzleChapterDef chapter;
  final PuzzleStageDef def;
  final int mistakes, placed, total;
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
                def.label,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
            ],
          ),
          const Spacer(),
          // Puzzle-piece lives
          Row(
            children: List.generate(3, (i) {
              final filled = i < (3 - mistakes.clamp(0, 3));
              return Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Icon(
                  filled
                      ? Icons.extension_rounded
                      : Icons.extension_outlined,
                  color: filled
                      ? const Color(0xFFF97316)
                      : Colors.white.withValues(alpha: 0.3),
                  size: 20,
                ),
              );
            }),
          ),
          const SizedBox(width: 10),
          // Progress pill: placed / total pieces
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Text(
              '$placed / $total',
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

// ── Result dialog ─────────────────────────────────────────────────────────────

class _ResultDialog extends StatefulWidget {
  const _ResultDialog({
    required this.stageIdx,
    required this.def,
    required this.stars,
    required this.mistakes,
    required this.onNext,
    required this.onMap,
  });
  final int stageIdx, stars, mistakes;
  final PuzzleStageDef def;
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
    final chapter = puzzleChapterFor(widget.stageIdx);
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
              colors: [Color(0xFF451A03), Color(0xFF7C2D12)],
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
              // Stage badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${chapter.emoji} ${chapter.name} · ${widget.def.label}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
              const SizedBox(height: 16),
              // Reaction emoji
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
              // Animated stars
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  return TweenAnimationBuilder<double>(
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
                            : Colors.white.withValues(alpha: 0.25),
                        size: 44,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              // XP reward
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🌟', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Text('+$xp XP',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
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
                    backgroundColor: const Color(0xFFF97316),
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
                    style: TextStyle(color: Colors.white54, fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
