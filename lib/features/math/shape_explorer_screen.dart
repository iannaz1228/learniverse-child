import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'shape_provider.dart';

// ── Shape data ────────────────────────────────────────────────────────────────

enum _ShapeType {
  circle, square, triangle, rectangle, oval, star, heart, diamond,
  hexagon, pentagon, octagon, heptagon, decagon, trapezoid, parallelogram, cross,
}

class _ShapeDef {
  const _ShapeDef({
    required this.id,
    required this.name,
    required this.type,
    required this.color,
    required this.facts,
  });
  final String id;
  final String name;
  final _ShapeType type;
  final Color color;
  final List<String> facts;

  String get imagePath => 'assets/images/shapes/$id.png';
}

const _kShapes = <_ShapeDef>[
  _ShapeDef(
    id: 'circle', name: 'Circle', type: _ShapeType.circle,
    color: Color(0xFFEF4444),
    facts: [
      'A circle has no corners or edges!',
      'Every point on the edge is the same distance from the center.',
      'Wheels, clocks, and coins are all circles.',
      'Pi (π ≈ 3.14) is the magic number of every circle.',
    ],
  ),
  _ShapeDef(
    id: 'square', name: 'Square', type: _ShapeType.square,
    color: Color(0xFF3B82F6),
    facts: [
      'A square has 4 perfectly equal sides.',
      'All 4 corners are right angles (90°).',
      'A chessboard is made of 64 squares!',
      'A square is a special kind of rectangle.',
    ],
  ),
  _ShapeDef(
    id: 'triangle', name: 'Triangle', type: _ShapeType.triangle,
    color: Color(0xFF22C55E),
    facts: [
      'A triangle has exactly 3 sides and 3 corners.',
      'Pyramids are built from triangle faces!',
      'Triangles are the strongest shape in engineering.',
      'A slice of pizza is shaped like a triangle.',
    ],
  ),
  _ShapeDef(
    id: 'rectangle', name: 'Rectangle', type: _ShapeType.rectangle,
    color: Color(0xFFF97316),
    facts: [
      'A rectangle has 4 sides and 4 corners.',
      'Opposite sides are always equal in length.',
      'Doors, books, and screens are rectangles.',
      'A square is a rectangle where all sides are equal.',
    ],
  ),
  _ShapeDef(
    id: 'oval', name: 'Oval', type: _ShapeType.oval,
    color: Color(0xFF8B5CF6),
    facts: [
      'An oval looks like a stretched-out circle.',
      'Eggs are oval shaped!',
      'It has no corners or straight edges.',
      'A rugby ball is a perfect oval shape.',
    ],
  ),
  _ShapeDef(
    id: 'star', name: 'Star', type: _ShapeType.star,
    color: Color(0xFFEAB308),
    facts: [
      'A star shape has 5 sharp points.',
      'Starfish look exactly like this shape!',
      'Stars in the sky are actually giant balls of fire.',
      'The star symbol appears on many country flags.',
    ],
  ),
  _ShapeDef(
    id: 'heart', name: 'Heart', type: _ShapeType.heart,
    color: Color(0xFFEC4899),
    facts: [
      'The heart shape is a symbol of love and care.',
      'Your real heart pumps blood to every part of your body.',
      'Your heart beats about 100,000 times every day!',
      'Heart shapes appear on playing cards.',
    ],
  ),
  _ShapeDef(
    id: 'diamond', name: 'Diamond', type: _ShapeType.diamond,
    color: Color(0xFF06B6D4),
    facts: [
      'A diamond shape has 4 equal sides.',
      'It looks like a square tilted on its corner.',
      'Baseball fields are laid out in a diamond shape.',
      'Real diamonds are the hardest natural material on Earth.',
    ],
  ),
  _ShapeDef(
    id: 'hexagon', name: 'Hexagon', type: _ShapeType.hexagon,
    color: Color(0xFFEAB308),
    facts: [
      'A hexagon has exactly 6 sides and 6 corners.',
      'Honeybees build their honeycombs in hexagon shapes!',
      'Hexagons fit together perfectly with no gaps.',
      'A snowflake always has a hexagonal pattern.',
    ],
  ),
  _ShapeDef(
    id: 'pentagon', name: 'Pentagon', type: _ShapeType.pentagon,
    color: Color(0xFF94A3B8),
    facts: [
      'A pentagon has 5 sides and 5 corners.',
      'The famous Pentagon building in the USA is shaped like one!',
      'All interior angles of a regular pentagon add up to 540°.',
      'Soccer balls are made of pentagons and hexagons.',
    ],
  ),
  _ShapeDef(
    id: 'octagon', name: 'Octagon', type: _ShapeType.octagon,
    color: Color(0xFF8B5CF6),
    facts: [
      'An octagon has 8 sides and 8 corners.',
      'Stop signs are octagon shaped!',
      'The word octagon comes from the Greek word for eight.',
      'A spider has 8 legs — just like an octagon has 8 sides.',
    ],
  ),
  _ShapeDef(
    id: 'heptagon', name: 'Heptagon', type: _ShapeType.heptagon,
    color: Color(0xFF1D4ED8),
    facts: [
      'A heptagon has 7 sides and 7 corners.',
      'The 50p and 20p UK coins are heptagon shaped!',
      'Heptagon comes from the Greek word for seven.',
      'All interior angles of a heptagon add up to 900°.',
    ],
  ),
  _ShapeDef(
    id: 'decagon', name: 'Decagon', type: _ShapeType.decagon,
    color: Color(0xFFD946EF),
    facts: [
      'A decagon has 10 sides and 10 corners.',
      'Deca means ten — like decade (10 years)!',
      'All interior angles of a decagon add up to 1440°.',
      'Some coins around the world have decagon shapes.',
    ],
  ),
  _ShapeDef(
    id: 'trapezoid', name: 'Trapezoid', type: _ShapeType.trapezoid,
    color: Color(0xFF6B7280),
    facts: [
      'A trapezoid has 4 sides with one pair of parallel sides.',
      'The top and bottom sides are parallel but different lengths.',
      'Buckets and lamp shades are trapezoid shaped!',
      'In the UK it is called a trapezium.',
    ],
  ),
  _ShapeDef(
    id: 'parallelogram', name: 'Parallelogram', type: _ShapeType.parallelogram,
    color: Color(0xFFF97316),
    facts: [
      'A parallelogram has 2 pairs of parallel sides.',
      'Opposite sides are equal in length.',
      'If you push a rectangle sideways you get a parallelogram!',
      'Rhombuses and rectangles are special parallelograms.',
    ],
  ),
  _ShapeDef(
    id: 'cross', name: 'Cross', type: _ShapeType.cross,
    color: Color(0xFFEF4444),
    facts: [
      'A cross shape is made of two rectangles overlapping.',
      'The Red Cross symbol helps people in emergencies.',
      'A plus sign (+) is the same as a cross shape.',
      'Cross shapes appear on many country flags like Switzerland.',
    ],
  ),
];

// ── Screen ────────────────────────────────────────────────────────────────────

class ShapeExplorerScreen extends ConsumerStatefulWidget {
  const ShapeExplorerScreen({super.key});

  @override
  ConsumerState<ShapeExplorerScreen> createState() =>
      _ShapeExplorerScreenState();
}

class _ShapeExplorerScreenState extends ConsumerState<ShapeExplorerScreen> {
  late final FlutterTts _tts;

  @override
  void initState() {
    super.initState();
    _tts = FlutterTts()..setSpeechRate(0.48);
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  void _onTap(_ShapeDef shape) {
    ref.read(shapeProvider.notifier).discover(shape.id);
    // panel initState speaks the name — don't double-call here
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ShapePanel(shape: shape, tts: _tts),
    );
  }

  @override
  Widget build(BuildContext context) {
    final discovered = ref.watch(shapeProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0A2E), Color(0xFF2D1060), Color(0xFF1A1040)],
          ),
        ),
        child: SafeArea(
          child: Column(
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
                            'Shape Explorer 🔷',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              shadows: [
                                Shadow(color: Colors.black54, blurRadius: 6)
                              ],
                            ),
                          ),
                          Text(
                            '${discovered.length} / ${_kShapes.length} shapes discovered',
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

              const SizedBox(height: 8),

              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: _kShapes.length,
                  itemBuilder: (_, i) {
                    final s = _kShapes[i];
                    return _ShapeCard(
                      shape: s,
                      isDiscovered: discovered.contains(s.id),
                      onTap: () => _onTap(s),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Shape card ────────────────────────────────────────────────────────────────

class _ShapeCard extends StatefulWidget {
  const _ShapeCard({
    required this.shape,
    required this.isDiscovered,
    required this.onTap,
  });
  final _ShapeDef shape;
  final bool isDiscovered;
  final VoidCallback onTap;

  @override
  State<_ShapeCard> createState() => _ShapeCardState();
}

class _ShapeCardState extends State<_ShapeCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _pulse = Tween(begin: 0.85, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.shape;
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, __) => Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: s.color.withValues(alpha: 0.10),
            border: Border.all(
              color: widget.isDiscovered
                  ? s.color
                  : s.color.withValues(alpha: 0.30),
              width: widget.isDiscovered ? 2.5 : 1.5,
            ),
            boxShadow: widget.isDiscovered
                ? [
                    BoxShadow(
                      color: s.color.withValues(
                          alpha: 0.20 + _pulse.value * 0.18),
                      blurRadius: 10 + _pulse.value * 10,
                      spreadRadius: 1,
                    )
                  ]
                : [],
          ),
          child: Stack(
            children: [
              Center(
                child: SizedBox(
                  width: 80,
                  height: 80,
                  child: Opacity(
                    opacity: widget.isDiscovered ? 1.0 : 0.50,
                    child: Image.asset(
                      s.imagePath,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => CustomPaint(
                        painter: ShapePainter(
                          type: s.type,
                          color: s.color,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Text(
                  s.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: widget.isDiscovered
                        ? s.color
                        : Colors.white.withValues(alpha: 0.65),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (widget.isDiscovered)
                const Positioned(
                  top: 8,
                  right: 8,
                  child: Text('⭐', style: TextStyle(fontSize: 16)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Shape info panel ──────────────────────────────────────────────────────────

class _ShapePanel extends StatefulWidget {
  const _ShapePanel({required this.shape, required this.tts});
  final _ShapeDef shape;
  final FlutterTts tts;

  @override
  State<_ShapePanel> createState() => _ShapePanelState();
}

class _ShapePanelState extends State<_ShapePanel> {
  int _factIdx = 0;

  @override
  void initState() {
    super.initState();
    Future.delayed(
        const Duration(milliseconds: 200), () => widget.tts.speak(widget.shape.name));
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    final shapeH = (screenH * 0.25).clamp(140.0, 210.0);
    final s = widget.shape;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1040),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: s.color.withValues(alpha: 0.40), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Shape display
              SizedBox(
                height: shapeH,
                child: Center(
                  child: SizedBox(
                    width: shapeH * 0.75,
                    height: shapeH * 0.75,
                    child: Image.asset(
                      s.imagePath,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => CustomPaint(
                        painter: ShapePainter(type: s.type, color: s.color),
                      ),
                    ),
                  ),
                ),
              ),

              // Name
              Text(
                s.name,
                style: TextStyle(
                  color: s.color,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 12),

              // Fact card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: s.color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: s.color.withValues(alpha: 0.28)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        s.facts[_factIdx],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: _factIdx > 0
                                ? () => setState(() => _factIdx--)
                                : null,
                            icon: Icon(Icons.chevron_left_rounded,
                                color: _factIdx > 0
                                    ? s.color
                                    : Colors.white24,
                                size: 28),
                          ),
                          Row(
                            children: List.generate(
                              s.facts.length,
                              (i) => AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                width: i == _factIdx ? 14 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: i == _factIdx
                                      ? s.color
                                      : Colors.white.withValues(alpha: 0.28),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _factIdx < s.facts.length - 1
                                ? () {
                                    setState(() => _factIdx++);
                                    widget.tts.speak(s.facts[_factIdx]);
                                  }
                                : null,
                            icon: Icon(Icons.chevron_right_rounded,
                                color: _factIdx < s.facts.length - 1
                                    ? s.color
                                    : Colors.white24,
                                size: 28),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Read aloud button
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: GestureDetector(
                  onTap: () => widget.tts.speak(s.facts[_factIdx]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: s.color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                      border:
                          Border.all(color: s.color.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.volume_up_rounded, color: s.color, size: 20),
                        const SizedBox(width: 8),
                        Text('Read Aloud',
                            style: TextStyle(
                                color: s.color,
                                fontWeight: FontWeight.w700,
                                fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Shape painter (also used by pattern_game) ─────────────────────────────────

class ShapePainter extends CustomPainter {
  const ShapePainter({required this.type, required this.color});
  final _ShapeType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = color..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.82;

    Path? path;

    switch (type) {
      case _ShapeType.circle:
        canvas.drawCircle(c, r, fill);
        canvas.drawCircle(c, r, stroke);
        return;
      case _ShapeType.square:
        final rect = Rect.fromCenter(center: c, width: r * 2, height: r * 2);
        canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(4)), fill);
        canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(4)), stroke);
        return;
      case _ShapeType.rectangle:
        final rect =
            Rect.fromCenter(center: c, width: r * 2.2, height: r * 1.3);
        canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(4)), fill);
        canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(4)), stroke);
        return;
      case _ShapeType.oval:
        final rect =
            Rect.fromCenter(center: c, width: r * 2.2, height: r * 1.4);
        canvas.drawOval(rect, fill);
        canvas.drawOval(rect, stroke);
        return;
      case _ShapeType.triangle:
        path = Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r * 0.866, c.dy + r * 0.5)
          ..lineTo(c.dx - r * 0.866, c.dy + r * 0.5)
          ..close();
      case _ShapeType.star:
        path = _starPath(c, r, r * 0.42);
      case _ShapeType.heart:
        path = _heartPath(c, r);
      case _ShapeType.diamond:
        path = Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r * 0.65, c.dy)
          ..lineTo(c.dx, c.dy + r)
          ..lineTo(c.dx - r * 0.65, c.dy)
          ..close();
      case _ShapeType.hexagon:
        path = _regularPolygonPath(c, r, 6, -math.pi / 6);
      case _ShapeType.pentagon:
        path = _regularPolygonPath(c, r, 5, -math.pi / 2);
      case _ShapeType.octagon:
        path = _regularPolygonPath(c, r, 8, -math.pi / 8);
      case _ShapeType.heptagon:
        path = _regularPolygonPath(c, r, 7, -math.pi / 2);
      case _ShapeType.decagon:
        path = _regularPolygonPath(c, r, 10, -math.pi / 10);
      case _ShapeType.trapezoid:
        path = Path()
          ..moveTo(c.dx - r * 0.55, c.dy - r * 0.55)
          ..lineTo(c.dx + r * 0.55, c.dy - r * 0.55)
          ..lineTo(c.dx + r * 0.90, c.dy + r * 0.60)
          ..lineTo(c.dx - r * 0.90, c.dy + r * 0.60)
          ..close();
      case _ShapeType.parallelogram:
        path = Path()
          ..moveTo(c.dx - r * 0.55, c.dy - r * 0.50)
          ..lineTo(c.dx + r * 0.90, c.dy - r * 0.50)
          ..lineTo(c.dx + r * 0.55, c.dy + r * 0.50)
          ..lineTo(c.dx - r * 0.90, c.dy + r * 0.50)
          ..close();
      case _ShapeType.cross:
        const t = 0.30; // arm thickness fraction
        path = Path()
          ..moveTo(c.dx - r * t, c.dy - r)
          ..lineTo(c.dx + r * t, c.dy - r)
          ..lineTo(c.dx + r * t, c.dy - r * t)
          ..lineTo(c.dx + r,     c.dy - r * t)
          ..lineTo(c.dx + r,     c.dy + r * t)
          ..lineTo(c.dx + r * t, c.dy + r * t)
          ..lineTo(c.dx + r * t, c.dy + r)
          ..lineTo(c.dx - r * t, c.dy + r)
          ..lineTo(c.dx - r * t, c.dy + r * t)
          ..lineTo(c.dx - r,     c.dy + r * t)
          ..lineTo(c.dx - r,     c.dy - r * t)
          ..lineTo(c.dx - r * t, c.dy - r * t)
          ..close();
    }

    if (path != null) {
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    }
  }

  Path _regularPolygonPath(Offset c, double r, int sides, double startAngle) {
    final path = Path();
    for (int i = 0; i < sides; i++) {
      final angle = startAngle + i * 2 * math.pi / sides;
      final x = c.dx + r * math.cos(angle);
      final y = c.dy + r * math.sin(angle);
      if (i == 0) { path.moveTo(x, y); } else { path.lineTo(x, y); }
    }
    return path..close();
  }

  Path _starPath(Offset c, double outer, double inner) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final angle = (i * math.pi / 5) - math.pi / 2;
      final rad = i.isEven ? outer : inner;
      final x = c.dx + rad * math.cos(angle);
      final y = c.dy + rad * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  Path _heartPath(Offset c, double r) {
    final path = Path();
    final s = r * 0.9;

    // Start at bottom tip
    path.moveTo(c.dx, c.dy + s);

    // Left lobe: bottom → top-left → notch-left
    path.cubicTo(
      c.dx - s * 2.2, c.dy + s * 0.4,
      c.dx - s * 2.2, c.dy - s * 0.9,
      c.dx - s * 0.8, c.dy - s * 0.6,
    );

    // Notch: notch-left → top-dip → notch-right
    path.cubicTo(
      c.dx - s * 0.3, c.dy - s * 1.15,
      c.dx + s * 0.3, c.dy - s * 1.15,
      c.dx + s * 0.8, c.dy - s * 0.6,
    );

    // Right lobe: notch-right → top-right → bottom
    path.cubicTo(
      c.dx + s * 2.2, c.dy - s * 0.9,
      c.dx + s * 2.2, c.dy + s * 0.4,
      c.dx, c.dy + s,
    );

    return path..close();
  }

  @override
  bool shouldRepaint(ShapePainter old) =>
      old.type != type || old.color != color;
}
