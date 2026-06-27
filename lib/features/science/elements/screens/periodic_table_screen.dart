import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/element_model.dart';
import '../providers/element_provider.dart';

// ── Category order for Explorer mode ─────────────────────────────────────────

const _kCategoryOrder = [
  'alkali metal',
  'alkaline earth metal',
  'transition metal',
  'post-transition metal',
  'metalloid',
  'nonmetal',
  'halogen',
  'noble gas',
  'lanthanide',
  'actinide',
  'unknown',
];

const _kCategoryEmoji = <String, String>{
  'alkali metal':          '🔥',
  'alkaline earth metal':  '🌿',
  'transition metal':      '⚙️',
  'post-transition metal': '🔩',
  'metalloid':             '💎',
  'nonmetal':              '🌬️',
  'halogen':               '🧪',
  'noble gas':             '✨',
  'lanthanide':            '🔮',
  'actinide':              '☢️',
  'unknown':               '❓',
};

enum _ViewMode { explorer, table }

// ── Screen ────────────────────────────────────────────────────────────────────

class PeriodicTableScreen extends ConsumerStatefulWidget {
  const PeriodicTableScreen({super.key});

  @override
  ConsumerState<PeriodicTableScreen> createState() =>
      _PeriodicTableScreenState();
}

class _PeriodicTableScreenState
    extends ConsumerState<PeriodicTableScreen> {
  _ViewMode _mode = _ViewMode.explorer;
  String _search = '';
  String? _filterCategory;
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncElements = ref.watch(elementListProvider);
    final discovered = ref.watch(elementDiscoveryProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF060612),
              Color(0xFF0A0F2E),
              Color(0xFF151B3B),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(discovered.length),
              _buildControls(),
              Expanded(
                child: asyncElements.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                        color: Colors.white70),
                  ),
                  error: (e, _) => Center(
                    child: Text(
                      'Failed to load elements',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7)),
                    ),
                  ),
                  data: (elements) {
                    final filtered = _filter(elements);
                    return _mode == _ViewMode.explorer
                        ? _ExplorerView(
                            elements: filtered,
                            discovered: discovered,
                            onTap: (el) => _showDetail(el),
                          )
                        : _TableView(
                            allElements: elements,
                            discovered: discovered,
                            onTap: (el) => _showDetail(el),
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

  // ── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader(int discoveredCount) {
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
                const Text(
                  'Periodic Table ⚗️',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '$discoveredCount / 118 elements discovered',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.50),
                      fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Search + toggle ────────────────────────────────────────────────────────

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Column(
        children: [
          // Search bar
          Container(
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.30)),
            ),
            child: Row(
              children: [
                const SizedBox(width: 12),
                Icon(Icons.search_rounded,
                    color: Colors.black54,
                    size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) =>
                        setState(() => _search = v.toLowerCase()),
                    style: const TextStyle(
                        color: Colors.black87, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search by name or symbol…',
                      hintStyle: const TextStyle(
                          color: Colors.black38,
                          fontSize: 13),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                if (_search.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchCtrl.clear();
                      setState(() => _search = '');
                    },
                    child: Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(Icons.close_rounded,
                          color: Colors.black45,
                          size: 16),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              // Explorer / Table toggle
              Container(
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ModeTab(
                      label: 'Explorer',
                      icon: Icons.grid_view_rounded,
                      active: _mode == _ViewMode.explorer,
                      onTap: () =>
                          setState(() => _mode = _ViewMode.explorer),
                    ),
                    _ModeTab(
                      label: 'Table',
                      icon: Icons.table_chart_rounded,
                      active: _mode == _ViewMode.table,
                      onTap: () =>
                          setState(() => _mode = _ViewMode.table),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Category filter chips (explorer only)
              if (_mode == _ViewMode.explorer)
                Expanded(
                  child: SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _FilterChip(
                          label: 'All',
                          active: _filterCategory == null,
                          color: Colors.white,
                          onTap: () =>
                              setState(() => _filterCategory = null),
                        ),
                        for (final cat in _kCategoryOrder)
                          _FilterChip(
                            label: _kCategoryEmoji[cat] ?? '',
                            active: _filterCategory == cat,
                            color: _colorFor(cat),
                            onTap: () =>
                                setState(() => _filterCategory = cat),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  List<ElementModel> _filter(List<ElementModel> all) {
    return all.where((e) {
      final matchSearch = _search.isEmpty ||
          e.name.toLowerCase().contains(_search) ||
          e.symbol.toLowerCase().contains(_search);
      final matchCat =
          _filterCategory == null || e.category == _filterCategory;
      return matchSearch && matchCat;
    }).toList();
  }

  void _showDetail(ElementModel el) {
    HapticFeedback.lightImpact();
    ref.read(elementDiscoveryProvider.notifier).discover(el.number);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ElementDetailPanel(element: el),
    );
  }

  static Color _colorFor(String category) {
    const colors = <String, Color>{
      'alkali metal':          Color(0xFFEF4444),
      'alkaline earth metal':  Color(0xFFF97316),
      'transition metal':      Color(0xFF3B82F6),
      'post-transition metal': Color(0xFF06B6D4),
      'metalloid':             Color(0xFF8B5CF6),
      'nonmetal':              Color(0xFF22C55E),
      'halogen':               Color(0xFFEAB308),
      'noble gas':             Color(0xFFEC4899),
      'lanthanide':            Color(0xFF14B8A6),
      'actinide':              Color(0xFFA855F7),
      'unknown':               Color(0xFF9CA3AF),
    };
    return colors[category] ?? const Color(0xFF9CA3AF);
  }
}

// ── Mode tab ──────────────────────────────────────────────────────────────────

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? Colors.white.withValues(alpha: 0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 13,
                color: active
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.40)),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: active
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.40),
                fontSize: 12,
                fontWeight:
                    active ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Filter chip ───────────────────────────────────────────────────────────────

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 6),
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? color.withValues(alpha: 0.28)
              : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active
                ? color.withValues(alpha: 0.65)
                : Colors.white.withValues(alpha: 0.13),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active
                ? Colors.white
                : Colors.white.withValues(alpha: 0.50),
            fontSize: 12,
            fontWeight:
                active ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

// ── Explorer view ─────────────────────────────────────────────────────────────

class _ExplorerView extends StatelessWidget {
  const _ExplorerView({
    required this.elements,
    required this.discovered,
    required this.onTap,
  });
  final List<ElementModel> elements;
  final Set<int> discovered;
  final void Function(ElementModel) onTap;

  @override
  Widget build(BuildContext context) {
    if (elements.isEmpty) {
      return Center(
        child: Text(
          'No elements found',
          style: TextStyle(
              color: Colors.white.withValues(alpha: 0.45)),
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        childAspectRatio: 0.80,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: elements.length,
      itemBuilder: (_, i) {
        final el = elements[i];
        return _ElementCard(
          element: el,
          isDiscovered: discovered.contains(el.number),
          onTap: () => onTap(el),
        );
      },
    );
  }
}

// ── Element card ──────────────────────────────────────────────────────────────

class _ElementCard extends StatefulWidget {
  const _ElementCard({
    required this.element,
    required this.isDiscovered,
    required this.onTap,
  });
  final ElementModel element;
  final bool isDiscovered;
  final VoidCallback onTap;

  @override
  State<_ElementCard> createState() => _ElementCardState();
}

class _ElementCardState extends State<_ElementCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _glow = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final el = widget.element;
    final c = el.color;

    return AnimatedBuilder(
      animation: _glow,
      builder: (_, __) => GestureDetector(
        onTap: widget.onTap,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                c.withValues(alpha: 0.28),
                c.withValues(alpha: 0.10),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.isDiscovered
                  ? c.withValues(
                      alpha: 0.55 + _glow.value * 0.28)
                  : Colors.white.withValues(alpha: 0.13),
              width: widget.isDiscovered ? 1.5 : 1,
            ),
            boxShadow: widget.isDiscovered
                ? [
                    BoxShadow(
                      color: c.withValues(
                          alpha: 0.16 + _glow.value * 0.18),
                      blurRadius: 10 + _glow.value * 8,
                      spreadRadius: _glow.value * 1.5,
                    ),
                  ]
                : null,
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(5, 5, 5, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${el.number}',
                      style: TextStyle(
                        color: c.withValues(alpha: 0.80),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            el.symbol,
                            style: TextStyle(
                              color: Colors.white.withValues(
                                  alpha: widget.isDiscovered
                                      ? 1.0
                                      : 0.60),
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: Text(
                        el.name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color:
                              Colors.white.withValues(alpha: 0.72),
                          fontSize: 8,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      width: double.infinity,
                      child: Text(
                        el.mass.toStringAsFixed(
                            el.mass < 100 ? 3 : 2),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color:
                              Colors.white.withValues(alpha: 0.40),
                          fontSize: 7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!widget.isDiscovered)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.28),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.lock_rounded,
                        size: 7, color: Colors.white54),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Table view ────────────────────────────────────────────────────────────────

class _TableView extends StatelessWidget {
  const _TableView({
    required this.allElements,
    required this.discovered,
    required this.onTap,
  });
  final List<ElementModel> allElements;
  final Set<int> discovered;
  final void Function(ElementModel) onTap;

  static const double _cw = 46;
  static const double _ch = 52;
  static const double _gap = 3;

  @override
  Widget build(BuildContext context) {
    const tableW = 18 * (_cw + _gap);
    const tableH = 9 * (_ch + _gap) + 24;

    return InteractiveViewer(
      minScale: 0.4,
      maxScale: 3.0,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: tableW,
                height: tableH,
                child: Stack(
                  children: [
                    // Gap line above detached rows
                    Positioned(
                      left: 0,
                      top: 7 * (_ch + _gap) + 10,
                      child: Container(
                        width: tableW,
                        height: 1,
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    // All 118 elements
                    for (final el in allElements)
                      Positioned(
                        left: (el.xpos - 1) * (_cw + _gap),
                        top: (el.ypos - 1) * (_ch + _gap) +
                            (el.ypos >= 8 ? 22 : 0),
                        child: _TableCell(
                          element: el,
                          isDiscovered: discovered.contains(el.number),
                          onTap: () => onTap(el),
                        ),
                      ),
                  ],
                ),
              ),
              _buildLegend(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegend() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 6, 0, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: _kCategoryOrder.map((cat) {
          final c = _colorFor(cat);
          final label = cat[0].toUpperCase() + cat.substring(1);
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: c.withValues(alpha: 0.70),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 10),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  static Color _colorFor(String cat) {
    const m = <String, Color>{
      'alkali metal':          Color(0xFFEF4444),
      'alkaline earth metal':  Color(0xFFF97316),
      'transition metal':      Color(0xFF3B82F6),
      'post-transition metal': Color(0xFF06B6D4),
      'metalloid':             Color(0xFF8B5CF6),
      'nonmetal':              Color(0xFF22C55E),
      'halogen':               Color(0xFFEAB308),
      'noble gas':             Color(0xFFEC4899),
      'lanthanide':            Color(0xFF14B8A6),
      'actinide':              Color(0xFFA855F7),
      'unknown':               Color(0xFF9CA3AF),
    };
    return m[cat] ?? const Color(0xFF9CA3AF);
  }
}

class _TableCell extends StatelessWidget {
  const _TableCell({
    required this.element,
    required this.isDiscovered,
    required this.onTap,
  });
  final ElementModel element;
  final bool isDiscovered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final el = element;
    final c = el.color;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 52,
        decoration: BoxDecoration(
          color: isDiscovered
              ? c.withValues(alpha: 0.30)
              : c.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isDiscovered
                ? c.withValues(alpha: 0.60)
                : c.withValues(alpha: 0.22),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${el.number}',
              style: TextStyle(
                  color: c.withValues(alpha: 0.80),
                  fontSize: 7,
                  fontWeight: FontWeight.w700),
            ),
            Text(
              el.symbol,
              style: TextStyle(
                color: Colors.white
                    .withValues(alpha: isDiscovered ? 1.0 : 0.55),
                fontSize: 15,
                fontWeight: FontWeight.w900,
                height: 1.1,
              ),
            ),
            Text(
              el.name.length > 7
                  ? '${el.name.substring(0, 6)}.'
                  : el.name,
              maxLines: 1,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.60),
                fontSize: 6.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Element detail panel ──────────────────────────────────────────────────────

class _ElementDetailPanel extends StatefulWidget {
  const _ElementDetailPanel({required this.element});
  final ElementModel element;

  @override
  State<_ElementDetailPanel> createState() => _ElementDetailPanelState();
}

class _ElementDetailPanelState extends State<_ElementDetailPanel> {
  final _tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _tts.setSpeechRate(0.45);
    final el = widget.element;
    _tts.speak(
        '${el.name}. Atomic number ${el.number}. ${el.funFact}');
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final el = widget.element;
    final c = el.color;
    final sh = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(maxHeight: sh * 0.80),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            c.withValues(alpha: 0.22),
            const Color(0xFF0A0F2E),
          ],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border:
            Border.all(color: c.withValues(alpha: 0.40), width: 1.5),
      ),
      child: SingleChildScrollView(
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            const SizedBox(height: 20),

            // Big symbol badge
            Container(
              width: 94,
              height: 94,
              decoration: BoxDecoration(
                gradient: RadialGradient(colors: [
                  c.withValues(alpha: 0.55),
                  c.withValues(alpha: 0.15),
                ]),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: c.withValues(alpha: 0.38),
                    blurRadius: 28,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  el.symbol,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            Text(
              el.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              'Element #${el.number}',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.50),
                  fontSize: 13),
            ),

            const SizedBox(height: 16),

            // Stats row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _StatPill(
                    label: 'Mass',
                    value: el.mass.toStringAsFixed(
                        el.mass < 100 ? 3 : 2),
                    color: c,
                  ),
                  _StatPill(
                    label: 'Phase',
                    value:
                        '${el.phaseEmoji} ${el.phase[0].toUpperCase()}${el.phase.substring(1)}',
                    color: c,
                  ),
                  _StatPill(
                    label: 'Group',
                    value: el.xpos <= 18 ? '${el.xpos}' : '—',
                    color: c,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Category chip
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: c.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: c.withValues(alpha: 0.45)),
              ),
              child: Text(
                '${_kCategoryEmoji[el.category] ?? ''} ${el.categoryLabel}',
                style: TextStyle(
                  color: c,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Electron shell diagram
            _ShellDiagram(shells: el.shells, color: c),

            const SizedBox(height: 16),

            // Fun fact card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.11)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('💡',
                        style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        el.funFact,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // Hear again button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GestureDetector(
                onTap: () => _tts.speak(
                    '${el.name}. Atomic number ${el.number}. ${el.funFact}'),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: c.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: c.withValues(alpha: 0.70)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.volume_up_rounded,
                          color: c, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Hear again',
                        style: TextStyle(
                          color: c,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SizedBox(
              height: 28 + MediaQuery.of(context).viewPadding.bottom,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Stat pill ─────────────────────────────────────────────────────────────────

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.48),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Electron shell diagram ────────────────────────────────────────────────────

class _ShellDiagram extends StatelessWidget {
  const _ShellDiagram({required this.shells, required this.color});
  final List<int> shells;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: CustomPaint(
        painter: _ShellPainter(shells: shells, color: color),
      ),
    );
  }
}

class _ShellPainter extends CustomPainter {
  const _ShellPainter({required this.shells, required this.color});
  final List<int> shells;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final orbitPaint = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final electronPaint = Paint()
      ..color = color.withValues(alpha: 0.90)
      ..style = PaintingStyle.fill;

    final nucleusPaint = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..style = PaintingStyle.fill;

    // Nucleus
    canvas.drawCircle(center, 7, nucleusPaint);

    final maxR = size.width / 2 - 7;
    final shellCount = shells.length.clamp(1, 7);
    final step = maxR / (shellCount + 0.3);

    for (int i = 0; i < shellCount; i++) {
      final r = step * (i + 1);
      canvas.drawCircle(center, r, orbitPaint);
      final electrons = shells[i];
      if (electrons == 0) continue;
      for (int e = 0; e < electrons; e++) {
        final angle =
            (2 * math.pi * e / electrons) - math.pi / 2;
        final ex = center.dx + r * math.cos(angle);
        final ey = center.dy + r * math.sin(angle);
        canvas.drawCircle(Offset(ex, ey), 3.0, electronPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_ShellPainter old) =>
      old.shells != shells || old.color != color;
}
