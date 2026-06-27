import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'space_provider.dart';

// ── Planet data ───────────────────────────────────────────────────────────────

class _PlanetDef {
  const _PlanetDef({
    required this.id,
    required this.name,
    required this.emoji,
    required this.baseColor,
    required this.highlightColor,
    required this.shadowColor,
    required this.glowColor,
    required this.panelColor,
    required this.orbitFraction,
    required this.sizeFraction,
    required this.periodSec,
    required this.startAngle,
    required this.facts,
    required this.distanceAU,
    required this.moons,
    required this.tempRange,
    required this.sizeVsEarth,
  });

  final String id;
  final String name;
  final String emoji;
  final Color baseColor;
  final Color highlightColor;
  final Color shadowColor;
  final Color glowColor;
  final Color panelColor;
  final double orbitFraction;
  final double sizeFraction;
  final double periodSec;
  final double startAngle;
  final List<String> facts;
  final double distanceAU;
  final int moons;
  final String tempRange;
  final String sizeVsEarth;
}

// ── Comet data ────────────────────────────────────────────────────────────────

class _CometDef {
  const _CometDef({
    required this.id,
    required this.name,
    required this.emoji,
    required this.semiMajorFraction,
    required this.eccentricity,
    required this.tilt,
    required this.periodSec,
    required this.startAngle,
    required this.tailColor,
    required this.glowColor,
    required this.facts,
  });

  final String id;
  final String name;
  final String emoji;
  final double semiMajorFraction;
  final double eccentricity;
  final double tilt;
  final double periodSec;
  final double startAngle;
  final Color tailColor;
  final Color glowColor;
  final List<String> facts;
}

// ── Sun ───────────────────────────────────────────────────────────────────────

const _kSun = _PlanetDef(
  id: 'sun', name: 'The Sun', emoji: '☀️',
  baseColor: Color(0xFFFFAA00), highlightColor: Color(0xFFFFEE88),
  shadowColor: Color(0xFFCC4400), glowColor: Color(0xFFFFAA00),
  panelColor: Color(0xFF7A3800),
  orbitFraction: 0, sizeFraction: 0.08, periodSec: 1, startAngle: 0,
  distanceAU: 0, moons: 0, tempRange: '5,500°C surface', sizeVsEarth: '109×',
  facts: [
    'The Sun is our star — it gives us light and warmth!',
    'One million Earths could fit inside the Sun!',
    'Sunlight takes 8 minutes to reach Earth!',
    'The Sun is made of very hot gas called plasma!',
  ],
);

// ── Planets ───────────────────────────────────────────────────────────────────

const _kAllPlanets = <_PlanetDef>[
  _PlanetDef(
    id: 'mercury', name: 'Mercury', emoji: '🪨',
    baseColor: Color(0xFFAA9988), highlightColor: Color(0xFFD8CFC0),
    shadowColor: Color(0xFF4A3A2A), glowColor: Color(0xFFAA9988),
    panelColor: Color(0xFF352820),
    orbitFraction: 0.18, sizeFraction: 0.022, periodSec: 4.0, startAngle: 0.8,
    distanceAU: 0.39, moons: 0, tempRange: '-180 to 430°C', sizeVsEarth: '0.38×',
    facts: [
      'Mercury is the closest planet to the Sun!',
      'Mercury is smaller than Earth\'s Moon!',
      'One year on Mercury is just 88 Earth days!',
      'Mercury has no air and no moons!',
    ],
  ),
  _PlanetDef(
    id: 'venus', name: 'Venus', emoji: '🌕',
    baseColor: Color(0xFFE8A840), highlightColor: Color(0xFFFFF0A0),
    shadowColor: Color(0xFF705010), glowColor: Color(0xFFE8A840),
    panelColor: Color(0xFF523800),
    orbitFraction: 0.27, sizeFraction: 0.033, periodSec: 6.5, startAngle: 2.1,
    distanceAU: 0.72, moons: 0, tempRange: '~465°C', sizeVsEarth: '0.95×',
    facts: [
      'Venus is the hottest planet at over 460°C!',
      'Venus spins the opposite way to most planets!',
      'A day on Venus is longer than its whole year!',
      'Venus is sometimes called Earth\'s twin!',
    ],
  ),
  _PlanetDef(
    id: 'earth', name: 'Earth', emoji: '🌍',
    baseColor: Color(0xFF2266CC), highlightColor: Color(0xFF88BBFF),
    shadowColor: Color(0xFF001155), glowColor: Color(0xFF4488FF),
    panelColor: Color(0xFF081A44),
    orbitFraction: 0.36, sizeFraction: 0.036, periodSec: 9.0, startAngle: 4.2,
    distanceAU: 1.0, moons: 1, tempRange: '-89 to 58°C', sizeVsEarth: '1×',
    facts: [
      'Earth is the only planet with life we know of!',
      '71% of Earth\'s surface is covered by water!',
      'Earth has one Moon that lights up the night sky!',
      'Earth travels around the Sun at 107,000 km/h!',
    ],
  ),
  _PlanetDef(
    id: 'mars', name: 'Mars', emoji: '🔴',
    baseColor: Color(0xFFCC4422), highlightColor: Color(0xFFFF9977),
    shadowColor: Color(0xFF661100), glowColor: Color(0xFFCC4422),
    panelColor: Color(0xFF420E00),
    orbitFraction: 0.45, sizeFraction: 0.028, periodSec: 12.0, startAngle: 1.0,
    distanceAU: 1.52, moons: 2, tempRange: '-125 to 20°C', sizeVsEarth: '0.53×',
    facts: [
      'Mars is called the Red Planet because of its rusty soil!',
      'Mars has the tallest volcano in the solar system!',
      'Mars has two tiny moons called Phobos and Deimos!',
      'Robots called rovers have explored Mars!',
    ],
  ),
  _PlanetDef(
    id: 'jupiter', name: 'Jupiter', emoji: '🟠',
    baseColor: Color(0xFFC88844), highlightColor: Color(0xFFFFDDAA),
    shadowColor: Color(0xFF663311), glowColor: Color(0xFFCC8844),
    panelColor: Color(0xFF3E1E08),
    orbitFraction: 0.58, sizeFraction: 0.058, periodSec: 16.0, startAngle: 3.5,
    distanceAU: 5.2, moons: 95, tempRange: '-110°C clouds', sizeVsEarth: '11×',
    facts: [
      'Jupiter is the biggest planet — all others fit inside it!',
      'Jupiter has a giant storm called the Great Red Spot!',
      'Jupiter has at least 95 moons!',
      'Jupiter is made of gas — you cannot stand on it!',
    ],
  ),
  _PlanetDef(
    id: 'saturn', name: 'Saturn', emoji: '🪐',
    baseColor: Color(0xFFD4C070), highlightColor: Color(0xFFFFF5C0),
    shadowColor: Color(0xFF7A6820), glowColor: Color(0xFFD4C070),
    panelColor: Color(0xFF3E3208),
    orbitFraction: 0.68, sizeFraction: 0.050, periodSec: 20.0, startAngle: 0.3,
    distanceAU: 9.58, moons: 146, tempRange: '-140°C', sizeVsEarth: '9.1×',
    facts: [
      'Saturn has stunning rings made of ice and rock!',
      'Saturn is so light it could float in water!',
      'Saturn has 146 known moons!',
      'Saturn\'s rings are wider than the Earth-Moon distance!',
    ],
  ),
  _PlanetDef(
    id: 'uranus', name: 'Uranus', emoji: '🔵',
    baseColor: Color(0xFF88DDDD), highlightColor: Color(0xFFCCFFFF),
    shadowColor: Color(0xFF226666), glowColor: Color(0xFF88DDDD),
    panelColor: Color(0xFF0A3636),
    orbitFraction: 0.78, sizeFraction: 0.040, periodSec: 24.0, startAngle: 5.1,
    distanceAU: 19.2, moons: 28, tempRange: '-224°C', sizeVsEarth: '4×',
    facts: [
      'Uranus spins on its side like a rolling ball!',
      'Uranus is the coldest planet at -224°C!',
      'Uranus looks blue-green because of methane gas!',
      'A year on Uranus lasts 84 Earth years!',
    ],
  ),
  _PlanetDef(
    id: 'neptune', name: 'Neptune', emoji: '🫧',
    baseColor: Color(0xFF2244CC), highlightColor: Color(0xFF8899FF),
    shadowColor: Color(0xFF001166), glowColor: Color(0xFF2244CC),
    panelColor: Color(0xFF080E3C),
    orbitFraction: 0.87, sizeFraction: 0.035, periodSec: 28.0, startAngle: 2.8,
    distanceAU: 30.1, moons: 16, tempRange: '-214°C', sizeVsEarth: '3.9×',
    facts: [
      'Neptune has the strongest winds — 2,000 km/h!',
      'Neptune is the farthest planet from the Sun!',
      'A year on Neptune takes 165 Earth years!',
      'Neptune was discovered using maths before anyone saw it!',
    ],
  ),
  _PlanetDef(
    id: 'pluto', name: 'Pluto', emoji: '🌑',
    baseColor: Color(0xFF9988CC), highlightColor: Color(0xFFCCBBFF),
    shadowColor: Color(0xFF332244), glowColor: Color(0xFF9988CC),
    panelColor: Color(0xFF1E1030),
    orbitFraction: 0.95, sizeFraction: 0.016, periodSec: 33.0, startAngle: 1.6,
    distanceAU: 39.5, moons: 5, tempRange: '-230°C', sizeVsEarth: '0.19×',
    facts: [
      'Pluto used to be the 9th planet — now a dwarf planet!',
      'Pluto is smaller than Earth\'s Moon!',
      'Pluto has a moon called Charon almost as big as itself!',
      'Pluto takes 248 years to orbit the Sun once!',
    ],
  ),
];

// ── Comets ────────────────────────────────────────────────────────────────────

const _kComets = <_CometDef>[
  _CometDef(
    id: 'halley', name: "Halley's Comet", emoji: '☄️',
    semiMajorFraction: 0.82, eccentricity: 0.97, tilt: 0.5,
    periodSec: 50.0, startAngle: 1.2,
    tailColor: Color(0xFFAADDFF), glowColor: Color(0xFF88CCFF),
    facts: [
      "Halley's Comet appears every 75–76 years!",
      'Last seen in 1986 — next visit in 2061!',
      'Recorded by astronomers as far back as 240 BC!',
      'Its tail can stretch 100 million km long!',
    ],
  ),
  _CometDef(
    id: 'hale_bopp', name: 'Hale-Bopp', emoji: '🌠',
    semiMajorFraction: 0.70, eccentricity: 0.90, tilt: 2.1,
    periodSec: 65.0, startAngle: 3.8,
    tailColor: Color(0xFFFFEEAA), glowColor: Color(0xFFFFDD88),
    facts: [
      'Hale-Bopp was visible to the naked eye for 18 months!',
      "It won't return for about 2,500 years!",
      'Hale-Bopp had two tails — one gas, one dust!',
      'It was one of the brightest comets of the 20th century!',
    ],
  ),
  _CometDef(
    id: 'hyakutake', name: 'Hyakutake', emoji: '💫',
    semiMajorFraction: 0.60, eccentricity: 0.85, tilt: -0.8,
    periodSec: 80.0, startAngle: 5.5,
    tailColor: Color(0xFFAAFFBB), glowColor: Color(0xFF88EE99),
    facts: [
      'Hyakutake passed just 15 million km from Earth!',
      'Its tail stretched almost 800 million km!',
      "It won't return for 70,000 years!",
      'Discovered in January 1996 by Yuji Hyakutake!',
    ],
  ),
];

// ── Screen ────────────────────────────────────────────────────────────────────

class SpaceExplorerScreen extends ConsumerStatefulWidget {
  const SpaceExplorerScreen({super.key});

  @override
  ConsumerState<SpaceExplorerScreen> createState() =>
      _SpaceExplorerScreenState();
}

class _SpaceExplorerScreenState extends ConsumerState<SpaceExplorerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbitCtrl;
  late final FlutterTts _tts;
  _PlanetDef? _selected;
  _CometDef? _selectedComet;
  double _orbitSpeed = 1.0;
  double _starBrightness = 0.55;
  bool _lineupMode = false;

  @override
  void initState() {
    super.initState();
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..repeat();
    _tts = FlutterTts();
    _tts.setLanguage('en-US');
    _tts.setSpeechRate(0.42);
    _tts.setPitch(1.1);
  }

  @override
  void dispose() {
    _orbitCtrl.dispose();
    _tts.stop();
    super.dispose();
  }

  void _setSpeed(double v) {
    setState(() => _orbitSpeed = v);
  }

  void _handleTap(_PlanetDef p) {
    final isNew = !ref.read(spaceProvider).contains(p.id);
    if (isNew) ref.read(spaceProvider.notifier).discover(p.id);
    setState(() {
      _selected = p;
      _selectedComet = null;
    });
    _tts.stop();
    _tts.speak(p.facts[0]);
  }

  void _handleCometTap(_CometDef c) {
    setState(() {
      _selectedComet = c;
      _selected = null;
    });
    _tts.stop();
    _tts.speak(c.facts[0]);
  }

  void _showSettings() {
    double localSpeed = _orbitSpeed;
    double localBrightness = _starBrightness;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 24),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0A0A2E), Color(0xFF1A1A5E)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('⚙️', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  const Text(
                    'Space Settings',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.white54, size: 22),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Speed
              Row(
                children: [
                  const Text('🚀', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  const Text('Orbit Speed',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${localSpeed.toStringAsFixed(1)}×',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              Slider(
                value: localSpeed,
                min: 0.2,
                max: 5.0,
                divisions: 24,
                activeColor: const Color(0xFF6666FF),
                inactiveColor: Colors.white12,
                onChanged: (v) {
                  setModalState(() => localSpeed = v);
                  _setSpeed(v);
                },
              ),
              const SizedBox(height: 8),
              // Brightness
              Row(
                children: [
                  const Text('✨', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  const Text('Star Brightness',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${(localBrightness * 100).round()}%',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              Slider(
                value: localBrightness,
                min: 0.0,
                max: 1.0,
                divisions: 20,
                activeColor: const Color(0xFFFFDD88),
                inactiveColor: Colors.white12,
                onChanged: (v) {
                  setModalState(() => localBrightness = v);
                  setState(() => _starBrightness = v);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Comet position ──────────────────────────────────────────────────────────

  (Offset, double) _computeCometPosition(
      _CometDef comet, double t, Offset center, double maxR) {
    final theta =
        comet.startAngle + t * 2 * math.pi * (60.0 / comet.periodSec) * _orbitSpeed;
    final a = comet.semiMajorFraction * maxR;
    final b = a * math.sqrt(1 - comet.eccentricity * comet.eccentricity);
    final xLocal = a * math.cos(theta);
    final yLocal = b * math.sin(theta);
    final x = center.dx +
        xLocal * math.cos(comet.tilt) -
        yLocal * math.sin(comet.tilt);
    final y = center.dy +
        xLocal * math.sin(comet.tilt) +
        yLocal * math.cos(comet.tilt);
    return (Offset(x, y), theta);
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final discovered = ref.watch(spaceProvider);
    final sw = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background stars image
          Image.asset(
            'assets/images/planets/space.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const ColoredBox(color: Color(0xFF020818)),
          ),
          // Brightness overlay
          ColoredBox(
            color: Colors.black
                .withValues(alpha: (1 - _starBrightness) * 0.70),
          ),
          // Main content
          SafeArea(
            child: Column(
              children: [
                _buildHeader(discovered.length),
                Expanded(
                  child: Stack(
                    children: [
                      if (_lineupMode)
                        _LineupView(
                          selected: _selected,
                          onTap: _handleTap,
                          discovered: discovered,
                        )
                      else
                        _buildOrbitView(sw, discovered),
                      // Planet info panel
                      if (_selected != null)
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: _InfoPanel(
                            key: ValueKey(_selected!.id),
                            planet: _selected!,
                            isNewDiscovery:
                                !discovered.contains(_selected!.id),
                            onClose: () {
                              setState(() => _selected = null);
                              _tts.stop();
                            },
                            onSpeak: (fact) {
                              _tts.stop();
                              _tts.speak(fact);
                            },
                          ),
                        ),
                      // Comet info panel
                      if (_selectedComet != null)
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: _CometInfoPanel(
                            key: ValueKey(_selectedComet!.id),
                            comet: _selectedComet!,
                            onClose: () {
                              setState(() => _selectedComet = null);
                              _tts.stop();
                            },
                            onSpeak: (fact) {
                              _tts.stop();
                              _tts.speak(fact);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrbitView(double sw, Set<String> discovered) {
    return InteractiveViewer(
      minScale: 0.55,
      maxScale: 5.0,
      child: Center(
        child: AnimatedBuilder(
          animation: _orbitCtrl,
          builder: (_, __) {
            final t = _orbitCtrl.value;
            final center = Offset(sw / 2, sw / 2);
            final maxR = sw * 0.44;

            final cometPositions = _kComets
                .map((c) => _computeCometPosition(c, t, center, maxR))
                .toList();

            return SizedBox(
              width: sw,
              height: sw,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  CustomPaint(
                    painter: _SpaceBgPainter(
                      animValue: t,
                      orbitSpeed: _orbitSpeed,
                      selected: _selected,
                      selectedComet: _selectedComet,
                      cometDefs: _kComets,
                      cometPositions: cometPositions,
                    ),
                    size: Size(sw, sw),
                  ),
                  _buildSun(sw, discovered),
                  for (final p in _kAllPlanets)
                    _buildPlanet(p, t, sw, discovered),
                  // Comet tap targets
                  for (int i = 0; i < _kComets.length; i++)
                    _buildCometTap(_kComets[i], cometPositions[i].$1),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCometTap(_CometDef comet, Offset pos) {
    final isSelected = _selectedComet?.id == comet.id;
    const tapArea = 38.0;
    return Positioned(
      left: pos.dx - tapArea / 2,
      top: pos.dy - tapArea / 2,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _handleCometTap(comet),
        child: SizedBox(
          width: tapArea,
          height: tapArea,
          child: Center(
            child: Container(
              width: isSelected ? 10 : 6,
              height: isSelected ? 10 : 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: comet.glowColor,
                boxShadow: [
                  BoxShadow(
                    color: comet.glowColor.withValues(alpha: 0.70),
                    blurRadius: isSelected ? 16 : 8,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Sun widget ──────────────────────────────────────────────────────────────

  Widget _buildSun(double sw, Set<String> discovered) {
    final r = sw * _kSun.sizeFraction;
    final c = sw / 2;
    final isSelected = _selected?.id == 'sun';
    final scale = isSelected ? 1.2 : 1.0;
    final sr = r * scale;
    return Positioned(
      left: c - sr,
      top: c - sr,
      child: GestureDetector(
        onTap: () => _handleTap(_kSun),
        child: SizedBox(
          width: sr * 2,
          height: sr * 2,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFAA00)
                          .withValues(alpha: isSelected ? 0.85 : 0.60),
                      blurRadius: sr * 2.8,
                      spreadRadius: sr * 0.35,
                    ),
                  ],
                ),
              ),
              ClipOval(
                child: Image.asset(
                  'assets/images/planets/sun.png',
                  width: sr * 2,
                  height: sr * 2,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => CustomPaint(
                    painter: _GradientSpherePainter(_kSun),
                    size: Size(sr * 2, sr * 2),
                  ),
                ),
              ),
              if (!discovered.contains('sun') && !isSelected)
                Positioned(top: 0, right: 0, child: _Badge(r: sr)),
            ],
          ),
        ),
      ),
    );
  }

  // ── Planet widget ───────────────────────────────────────────────────────────

  Widget _buildPlanet(
      _PlanetDef p, double t, double sw, Set<String> discovered) {
    final half = sw / 2;
    final maxR = sw * 0.44;
    final angle = p.startAngle +
        t * 2 * math.pi * (60.0 / p.periodSec) * _orbitSpeed;
    final orbitR = maxR * p.orbitFraction;
    final px = half + math.cos(angle) * orbitR;
    final py = half + math.sin(angle) * orbitR;

    final r = sw * p.sizeFraction;
    final isSelected = _selected?.id == p.id;
    final sr = r * (isSelected ? 1.5 : 1.0);
    final isDiscovered = discovered.contains(p.id);

    final bodyW = p.id == 'saturn' ? sr * 3.2 : sr * 2;
    final containerW = math.max(bodyW, 52.0);

    return Positioned(
      left: px - containerW / 2,
      top: py - sr - 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _handleTap(p),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: containerW,
              height: p.id == 'saturn' ? sr * 3.2 : sr * 2,
              child: Center(
                child: p.id == 'saturn'
                    ? _buildSaturnBody(p, sr, isSelected, isDiscovered)
                    : _buildStandardBody(p, sr, isSelected, isDiscovered),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              p.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.72),
                fontSize: (sr * 0.48).clamp(7.5, 11.0),
                fontWeight:
                    isSelected ? FontWeight.w800 : FontWeight.w600,
                shadows: const [
                  Shadow(color: Colors.black87, blurRadius: 3)
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStandardBody(
      _PlanetDef p, double r, bool selected, bool discovered) {
    return Stack(
      alignment: Alignment.topRight,
      children: [
        Container(
          width: r * 2,
          height: r * 2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color:
                    p.glowColor.withValues(alpha: selected ? 0.80 : 0.38),
                blurRadius: r * (selected ? 2.8 : 1.4),
                spreadRadius: selected ? r * 0.2 : 0,
              ),
            ],
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/images/planets/${p.id}.png',
              width: r * 2,
              height: r * 2,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => CustomPaint(
                painter: _GradientSpherePainter(p),
                size: Size(r * 2, r * 2),
              ),
            ),
          ),
        ),
        if (!discovered && !selected) _Badge(r: r),
      ],
    );
  }

  Widget _buildSaturnBody(
      _PlanetDef p, double r, bool selected, bool discovered) {
    final imgW = r * 3.4;
    return SizedBox(
      width: imgW,
      height: imgW,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: r * 2,
            height: r * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color:
                      p.glowColor.withValues(alpha: selected ? 0.75 : 0.35),
                  blurRadius: r * (selected ? 2.8 : 1.4),
                  spreadRadius: selected ? r * 0.15 : 0,
                ),
              ],
            ),
          ),
          Image.asset(
            'assets/images/planets/saturn.png',
            width: imgW,
            height: imgW,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                    painter: _SaturnRingsPainter(r), size: Size(imgW, imgW)),
                ClipOval(
                  child: CustomPaint(
                      painter: _GradientSpherePainter(p),
                      size: Size(r * 2, r * 2)),
                ),
              ],
            ),
          ),
          if (!discovered && !selected)
            Positioned(top: r * 0.4, right: r * 0.4, child: _Badge(r: r)),
        ],
      ),
    );
  }

  Widget _buildHeader(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white),
          ),
          const Text(
            'Space Explorer 🚀',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
            ),
          ),
          const Spacer(),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white24),
            ),
            child: Text(
              '🪐 $count/10',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            onPressed: () =>
                setState(() => _lineupMode = !_lineupMode),
            icon: Icon(
              _lineupMode
                  ? Icons.public_rounded
                  : Icons.format_align_justify_rounded,
              color: _lineupMode
                  ? const Color(0xFF88BBFF)
                  : Colors.white60,
              size: 22,
            ),
            tooltip: _lineupMode ? 'Orbit View' : 'Lineup View',
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(),
          ),
          IconButton(
            onPressed: _showSettings,
            icon: const Icon(Icons.tune_rounded,
                color: Colors.white60, size: 22),
            tooltip: 'Settings',
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

// ── Background painter ─────────────────────────────────────────────────────────

class _SpaceBgPainter extends CustomPainter {
  const _SpaceBgPainter({
    required this.animValue,
    required this.orbitSpeed,
    required this.selected,
    required this.selectedComet,
    required this.cometDefs,
    required this.cometPositions,
  });

  final double animValue;
  final double orbitSpeed;
  final _PlanetDef? selected;
  final _CometDef? selectedComet;
  final List<_CometDef> cometDefs;
  final List<(Offset, double)> cometPositions;

  static final _asteroids = List.generate(350, (i) {
    final rng = math.Random(i * 3571 + 99);
    return (
      rng.nextDouble() * 2 * math.pi,
      rng.nextDouble(),
      rng.nextDouble() * 1.4 + 0.5,
      rng.nextDouble() * 0.30 + 0.15,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sw = size.width;
    final center = Offset(sw / 2, sw / 2);
    final maxR = sw * 0.44;

    _drawCometOrbits(canvas, center, maxR);
    _drawOrbits(canvas, center, maxR);
    _drawAsteroidBelt(canvas, center, maxR);
    _drawSunCorona(canvas, center, sw * _kSun.sizeFraction);
    _drawComets(canvas, center, maxR);
  }

  void _drawCometOrbits(Canvas canvas, Offset center, double maxR) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;

    for (int ci = 0; ci < cometDefs.length; ci++) {
      final comet = cometDefs[ci];
      final isSelected = selectedComet?.id == comet.id;
      final a = comet.semiMajorFraction * maxR;
      final b = a * math.sqrt(1 - comet.eccentricity * comet.eccentricity);
      paint.color = comet.glowColor
          .withValues(alpha: isSelected ? 0.28 : 0.10);

      final path = Path();
      const steps = 60;
      for (int i = 0; i <= steps; i++) {
        final theta = i * 2 * math.pi / steps;
        final xL = a * math.cos(theta);
        final yL = b * math.sin(theta);
        final x = center.dx +
            xL * math.cos(comet.tilt) -
            yL * math.sin(comet.tilt);
        final y = center.dy +
            xL * math.sin(comet.tilt) +
            yL * math.cos(comet.tilt);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  void _drawOrbits(Canvas canvas, Offset center, double maxR) {
    final p = Paint()..style = PaintingStyle.stroke;
    for (final planet in _kAllPlanets) {
      final orbitR = maxR * planet.orbitFraction;
      final isSelected = selected?.id == planet.id;
      p.color = isSelected
          ? planet.glowColor.withValues(alpha: 0.50)
          : Colors.white.withValues(alpha: 0.09);
      p.strokeWidth = isSelected ? 1.5 : 0.7;
      canvas.drawCircle(center, orbitR, p);
    }
  }

  void _drawAsteroidBelt(Canvas canvas, Offset center, double maxR) {
    final innerR = maxR * 0.49;
    final outerR = maxR * 0.565;
    final beltW = outerR - innerR;
    final p = Paint()..style = PaintingStyle.fill;
    for (final (baseAngle, radialOff, size, opacity) in _asteroids) {
      final angle = baseAngle + animValue * 2 * math.pi * 0.06 * orbitSpeed;
      final dist = innerR + radialOff * beltW;
      final pos = Offset(
        center.dx + math.cos(angle) * dist,
        center.dy + math.sin(angle) * dist,
      );
      p.color = const Color(0xFF9A8060).withValues(alpha: opacity);
      canvas.drawCircle(pos, size, p);
    }
  }

  void _drawSunCorona(Canvas canvas, Offset center, double r) {
    final pulse = 1.0 + math.sin(animValue * 2 * math.pi * 1.5) * 0.04;
    for (int i = 4; i >= 1; i--) {
      final gr = r * (1.4 + i * 0.7) * pulse;
      canvas.drawCircle(
        center,
        gr,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFFFFD700).withValues(alpha: 0.14 / i),
            Colors.transparent,
          ]).createShader(Rect.fromCircle(center: center, radius: gr))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }
  }

  void _drawComets(Canvas canvas, Offset center, double maxR) {
    for (int i = 0; i < cometDefs.length && i < cometPositions.length; i++) {
      final comet = cometDefs[i];
      final (pos, _) = cometPositions[i];
      _drawCometTail(canvas, center, pos, comet, maxR);
      _drawCometHead(canvas, pos, comet);
    }
  }

  void _drawCometTail(
      Canvas canvas, Offset center, Offset pos, _CometDef comet, double maxR) {
    final toCenter = center - pos;
    final dist = toCenter.distance;
    if (dist < 1) return;

    // Tail points anti-solar (away from sun)
    final sunDir = toCenter / dist;
    final tailLength = maxR * 0.20;
    final tailEnd = pos - sunDir * tailLength;

    final perp = Offset(-sunDir.dy, sunDir.dx);
    const hw = 2.5;
    const tw = 0.3;

    final path = Path()
      ..moveTo(pos.dx + perp.dx * hw, pos.dy + perp.dy * hw)
      ..lineTo(tailEnd.dx + perp.dx * tw, tailEnd.dy + perp.dy * tw)
      ..lineTo(tailEnd.dx - perp.dx * tw, tailEnd.dy - perp.dy * tw)
      ..lineTo(pos.dx - perp.dx * hw, pos.dy - perp.dy * hw)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: [
            comet.tailColor.withValues(alpha: 0.75),
            comet.tailColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromPoints(pos, tailEnd))
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
  }

  void _drawCometHead(Canvas canvas, Offset pos, _CometDef comet) {
    // Outer glow
    canvas.drawCircle(
      pos,
      9.0,
      Paint()
        ..shader = RadialGradient(colors: [
          comet.glowColor.withValues(alpha: 0.50),
          Colors.transparent,
        ]).createShader(Rect.fromCircle(center: pos, radius: 9.0))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    // Core
    canvas.drawCircle(
      pos,
      2.8,
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );
  }

  @override
  bool shouldRepaint(_SpaceBgPainter old) =>
      old.animValue != animValue ||
      old.orbitSpeed != orbitSpeed ||
      old.selected != selected ||
      old.selectedComet != selectedComet;
}

// ── Saturn rings painter ──────────────────────────────────────────────────────

class _SaturnRingsPainter extends CustomPainter {
  const _SaturnRingsPainter(this.r);
  final double r;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
        center,
        r * 1.55,
        Paint()
          ..color = const Color(0xFFC8A86B).withValues(alpha: 0.68)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.22);
    canvas.drawCircle(
        center,
        r * 1.24,
        Paint()
          ..color = const Color(0xFFEAD898).withValues(alpha: 0.52)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.16);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── Gradient sphere painter ───────────────────────────────────────────────────

class _GradientSpherePainter extends CustomPainter {
  const _GradientSpherePainter(this.planet);
  final _PlanetDef planet;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.38, -0.42),
          radius: 0.82,
          colors: [
            planet.highlightColor,
            planet.baseColor,
            planet.shadowColor,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── Discovery badge ───────────────────────────────────────────────────────────

class _Badge extends StatelessWidget {
  const _Badge({required this.r});
  final double r;

  @override
  Widget build(BuildContext context) {
    final sz = (r * 0.72).clamp(10.0, 18.0);
    return Container(
      width: sz,
      height: sz,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          '?',
          style: TextStyle(
            fontSize: sz * 0.60,
            fontWeight: FontWeight.w900,
            color: Colors.black87,
          ),
        ),
      ),
    );
  }
}

// ── Lineup view ───────────────────────────────────────────────────────────────

class _LineupView extends StatelessWidget {
  const _LineupView({
    required this.selected,
    required this.onTap,
    required this.discovered,
  });

  final _PlanetDef? selected;
  final void Function(_PlanetDef) onTap;
  final Set<String> discovered;

  @override
  Widget build(BuildContext context) {
    final all = [_kSun, ..._kAllPlanets];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            'Compare sizes & distances →',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.50),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: all
                  .map((p) => _buildCard(p))
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCard(_PlanetDef p) {
    final isSelected = selected?.id == p.id;
    final isDiscovered = discovered.contains(p.id);
    const maxDisplaySize = 88.0;
    const maxFraction = 0.08;
    final displaySize =
        (maxDisplaySize * p.sizeFraction / maxFraction).clamp(12.0, 88.0);
    final cardWidth = (displaySize + 28).clamp(52.0, 120.0);

    return GestureDetector(
      onTap: () => onTap(p),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: cardWidth,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
        decoration: isSelected
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: p.glowColor.withValues(alpha: 0.80),
                    width: 1.5),
                color: p.panelColor.withValues(alpha: 0.30),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Planet body
            SizedBox(
              width: displaySize,
              height: p.id == 'saturn'
                  ? displaySize * 1.0
                  : displaySize,
              child: p.id == 'saturn'
                  ? Image.asset(
                      'assets/images/planets/saturn.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => CustomPaint(
                        painter: _GradientSpherePainter(p),
                        size: Size(displaySize, displaySize),
                      ),
                    )
                  : ClipOval(
                      child: Image.asset(
                        'assets/images/planets/${p.id}.png',
                        width: displaySize,
                        height: displaySize,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => CustomPaint(
                          painter: _GradientSpherePainter(p),
                          size: Size(displaySize, displaySize),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 6),
            Text(
              p.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.75),
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            if (p.id == 'sun')
              Text(
                'Our Star',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.40),
                    fontSize: 8),
              )
            else ...[
              Text(
                '${p.distanceAU} AU',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 8),
              ),
              if (p.moons > 0) ...[
                const SizedBox(height: 1),
                Text(
                  '${p.moons} 🌙',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.35),
                      fontSize: 7.5),
                ),
              ],
            ],
            if (!isDiscovered)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '?',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 8,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Planet info panel ─────────────────────────────────────────────────────────

class _InfoPanel extends StatefulWidget {
  const _InfoPanel({
    super.key,
    required this.planet,
    required this.isNewDiscovery,
    required this.onClose,
    required this.onSpeak,
  });

  final _PlanetDef planet;
  final bool isNewDiscovery;
  final VoidCallback onClose;
  final void Function(String fact) onSpeak;

  @override
  State<_InfoPanel> createState() => _InfoPanelState();
}

class _InfoPanelState extends State<_InfoPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  int _factIdx = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 360));
    _slide = Tween<Offset>(
            begin: const Offset(0, 1.0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.onSpeak(widget.planet.facts[0]));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _nextFact() {
    setState(
        () => _factIdx = (_factIdx + 1) % widget.planet.facts.length);
    widget.onSpeak(widget.planet.facts[_factIdx]);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.planet;
    return SlideTransition(
      position: _slide,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              p.panelColor.withValues(alpha: 0.97),
              p.panelColor.withValues(alpha: 0.88),
            ],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
              color: Colors.white.withValues(alpha: 0.12)),
          boxShadow: [
            BoxShadow(
              color: p.glowColor.withValues(alpha: 0.45),
              blurRadius: 28,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Text(p.emoji,
                    style: const TextStyle(fontSize: 32)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900)),
                      if (widget.isNewDiscovery) ...[
                        const SizedBox(height: 3),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFD700)
                                .withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '✨ First discovery!  +10 XP  +2 coins',
                            style: TextStyle(
                              color: Color(0xFFFFD700),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white54, size: 22),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Stat chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (p.id != 'sun') ...[
                    _StatChip(
                        icon: '📏',
                        label: '${p.distanceAU} AU',
                        color: p.glowColor),
                    const SizedBox(width: 6),
                  ],
                  _StatChip(
                      icon: '🌡️',
                      label: p.tempRange,
                      color: p.glowColor),
                  const SizedBox(width: 6),
                  if (p.moons > 0) ...[
                    _StatChip(
                        icon: '🌙',
                        label: '${p.moons} moon${p.moons == 1 ? '' : 's'}',
                        color: p.glowColor),
                    const SizedBox(width: 6),
                  ],
                  _StatChip(
                      icon: '🌍',
                      label: p.sizeVsEarth,
                      color: p.glowColor),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // Fact card
            GestureDetector(
              onTap: _nextFact,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Text('💡',
                        style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        p.facts[_factIdx],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right_rounded,
                        color: Colors.white38, size: 20),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Bottom row
            Row(
              children: [
                GestureDetector(
                  onTap: () =>
                      widget.onSpeak(p.facts[_factIdx]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.volume_up_rounded,
                            color: Colors.white70, size: 16),
                        SizedBox(width: 5),
                        Text('Read aloud',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Row(
                  children: List.generate(
                    p.facts.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: i == _factIdx ? 14 : 6,
                      height: 6,
                      margin:
                          const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i == _factIdx
                            ? Colors.white
                            : Colors.white38,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Comet info panel ──────────────────────────────────────────────────────────

class _CometInfoPanel extends StatefulWidget {
  const _CometInfoPanel({
    super.key,
    required this.comet,
    required this.onClose,
    required this.onSpeak,
  });

  final _CometDef comet;
  final VoidCallback onClose;
  final void Function(String fact) onSpeak;

  @override
  State<_CometInfoPanel> createState() => _CometInfoPanelState();
}

class _CometInfoPanelState extends State<_CometInfoPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  int _factIdx = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 360));
    _slide = Tween<Offset>(
            begin: const Offset(0, 1.0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.onSpeak(widget.comet.facts[0]));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _nextFact() {
    setState(
        () => _factIdx = (_factIdx + 1) % widget.comet.facts.length);
    widget.onSpeak(widget.comet.facts[_factIdx]);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.comet;
    const panelColor = Color(0xFF0A1A2E);

    return SlideTransition(
      position: _slide,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              panelColor.withValues(alpha: 0.97),
              const Color(0xFF0A0A1E).withValues(alpha: 0.95),
            ],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
              color: c.glowColor.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(
              color: c.glowColor.withValues(alpha: 0.40),
              blurRadius: 28,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(c.emoji,
                    style: const TextStyle(fontSize: 32)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: c.tailColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Comet',
                          style: TextStyle(
                            color: c.tailColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white54, size: 22),
                ),
              ],
            ),

            const SizedBox(height: 10),

            GestureDetector(
              onTap: _nextFact,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: c.glowColor.withValues(alpha: 0.20)),
                ),
                child: Row(
                  children: [
                    const Text('☄️',
                        style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        c.facts[_factIdx],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right_rounded,
                        color: Colors.white38, size: 20),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            Row(
              children: [
                GestureDetector(
                  onTap: () =>
                      widget.onSpeak(c.facts[_factIdx]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.volume_up_rounded,
                            color: Colors.white70, size: 16),
                        SizedBox(width: 5),
                        Text('Read aloud',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Row(
                  children: List.generate(
                    c.facts.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: i == _factIdx ? 14 : 6,
                      height: 6,
                      margin:
                          const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i == _factIdx
                            ? c.glowColor
                            : Colors.white24,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Stat chip ─────────────────────────────────────────────────────────────────

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final String icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: color.withValues(alpha: 0.22), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 11)),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
