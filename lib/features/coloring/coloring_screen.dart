import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../art/my_art_provider.dart';

// ── Isolate data + flood-fill (top-level so compute() can use them) ───────────

class _FillJob {
  const _FillJob({
    required this.pixels,
    required this.width,
    required this.height,
    required this.x,
    required this.y,
    required this.fillR,
    required this.fillG,
    required this.fillB,
    this.tolerance = 40,
  });
  final Uint8List pixels;
  final int width, height, x, y;
  final int fillR, fillG, fillB, tolerance;
}

/// BFS flood-fill run in an Isolate via compute().
/// Returns a *new* RGBA pixel buffer with the filled region recolored.
Uint8List _isolateFill(_FillJob job) {
  final pixels = Uint8List.fromList(job.pixels);
  final w = job.width;
  final h = job.height;

  final ti = (job.y * w + job.x) * 4;
  final tr = pixels[ti];
  final tg = pixels[ti + 1];
  final tb = pixels[ti + 2];

  // Don't fill on near-black outline pixels
  if (tr < 80 && tg < 80 && tb < 80) return job.pixels;

  // Skip if region is already the target color
  if ((tr - job.fillR).abs() + (tg - job.fillG).abs() + (tb - job.fillB).abs() < 20) {
    return job.pixels;
  }

  final visited = Uint8List(w * h);
  final queue = Uint32List(w * h); // flat pixel indices
  int head = 0, tail = 0;

  void push(int px, int py) {
    final i = py * w + px;
    if (visited[i] != 0) return;
    final pi = i * 4;
    if ((pixels[pi] - tr).abs() > job.tolerance ||
        (pixels[pi + 1] - tg).abs() > job.tolerance ||
        (pixels[pi + 2] - tb).abs() > job.tolerance) { return; }
    visited[i] = 1;
    queue[tail++] = i;
  }

  push(job.x, job.y);

  while (head < tail) {
    final idx = queue[head++];
    final pi = idx * 4;
    pixels[pi] = job.fillR;
    pixels[pi + 1] = job.fillG;
    pixels[pi + 2] = job.fillB;
    pixels[pi + 3] = 255;

    final cx = idx % w;
    final cy = idx ~/ w;
    if (cx > 0) push(cx - 1, cy);
    if (cx < w - 1) push(cx + 1, cy);
    if (cy > 0) push(cx, cy - 1);
    if (cy < h - 1) push(cx, cy + 1);
  }

  return pixels;
}

// ── Color palette ─────────────────────────────────────────────────────────────

const _kPalette = <Color>[
  // ── Reds & Pinks ──
  Color(0xFFEF4444), // red
  Color(0xFF991B1B), // dark red
  Color(0xFFF472B6), // pink
  Color(0xFFEC4899), // hot pink
  // ── Oranges & Yellows ──
  Color(0xFFFB923C), // orange
  Color(0xFFF59E0B), // amber
  Color(0xFFFDE047), // yellow
  Color(0xFFD97706), // gold
  // ── Greens ──
  Color(0xFFA7F3D0), // mint
  Color(0xFF4ADE80), // green
  Color(0xFF16A34A), // dark green
  Color(0xFF14B8A6), // teal
  // ── Blues ──
  Color(0xFF67E8F9), // cyan
  Color(0xFF93C5FD), // sky blue
  Color(0xFF3B82F6), // blue
  Color(0xFF1D4ED8), // dark blue
  // ── Purples ──
  Color(0xFFC4B5FD), // lavender
  Color(0xFF8B5CF6), // purple
  Color(0xFF7C3AED), // violet
  Color(0xFF5B21B6), // dark purple
  // ── Neutrals ──
  Color(0xFFFFFFFF), // white
  Color(0xFFD1D5DB), // light gray
  Color(0xFF6B7280), // gray
  Color(0xFF374151), // dark gray
  Color(0xFF000000), // black
  // ── Skin tones & specials ──
  Color(0xFFFEF3C7), // cream
  Color(0xFFFECDD3), // peach
  Color(0xFFB45309), // brown
];

// ── Coloring screen ───────────────────────────────────────────────────────────

class ColoringScreen extends ConsumerStatefulWidget {
  const ColoringScreen({
    super.key,
    this.imagePath = 'assets/images/coloring/dino.jpg',
    this.label = 'Dino 🦕',
  });
  final String imagePath;
  final String label;

  @override
  ConsumerState<ColoringScreen> createState() => _ColoringScreenState();
}

class _ColoringScreenState extends ConsumerState<ColoringScreen> {
  static const _maxDim = 700; // cap decode resolution for performance

  Uint8List? _pixels;
  Uint8List? _originalPixels; // pristine copy for reset
  ui.Image? _image;
  int _imgW = 0, _imgH = 0;

  Color _color = const Color(0xFF4ADE80); // default: green
  bool _busy = false;
  bool _saving = false;
  bool _savedOnce = false;
  final List<Uint8List> _undoStack = [];
  final GlobalKey _canvasKey = GlobalKey();
  final TransformationController _zoomCtrl = TransformationController();
  Offset? _pendingTapPos;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void dispose() {
    _zoomCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadImage() async {
    final data = await rootBundle.load(widget.imagePath);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: _maxDim,
    );
    final frame = await codec.getNextFrame();
    final img = frame.image;
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (!mounted) return;
    final pixels = bd!.buffer.asUint8List();
    setState(() {
      _imgW = img.width;
      _imgH = img.height;
      _pixels = pixels;
      _originalPixels = Uint8List.fromList(pixels);
      _image = img;
    });
  }

  Future<ui.Image> _buildImage(Uint8List pixels) {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels, _imgW, _imgH, ui.PixelFormat.rgba8888,
      (img) => completer.complete(img),
    );
    return completer.future;
  }

  Future<void> _onTap(Offset local, Size canvasSize) async {
    if (_busy || _pixels == null) return;

    final scale = math.min(canvasSize.width / _imgW, canvasSize.height / _imgH);
    final ox = (canvasSize.width - _imgW * scale) / 2;
    final oy = (canvasSize.height - _imgH * scale) / 2;
    final ix = ((local.dx - ox) / scale).round().clamp(0, _imgW - 1);
    final iy = ((local.dy - oy) / scale).round().clamp(0, _imgH - 1);

    _busy = true; // block re-entry without triggering a repaint

    _undoStack.add(_pixels!);
    if (_undoStack.length > 15) _undoStack.removeAt(0);

    final newPixels = await compute(_isolateFill, _FillJob(
      pixels: _pixels!,
      width: _imgW,
      height: _imgH,
      x: ix,
      y: iy,
      fillR: (_color.r * 255).round(),
      fillG: (_color.g * 255).round(),
      fillB: (_color.b * 255).round(),
    ));

    final newImg = await _buildImage(newPixels);
    if (!mounted) return;
    setState(() {
      _pixels = newPixels;
      _image = newImg;
      _busy = false;
    });
  }

  void _undo() {
    if (_undoStack.isEmpty || _busy) return;
    final prev = _undoStack.removeLast();
    _buildImage(prev).then((img) {
      if (!mounted) return;
      setState(() {
        _pixels = prev;
        _image = img;
      });
    });
  }

  Future<void> _reset() async {
    if (_busy) return;
    _undoStack.clear();
    final img = await _buildImage(Uint8List.fromList(_originalPixels!));
    if (!mounted) return;
    setState(() {
      _pixels = Uint8List.fromList(_originalPixels!);
      _image = img;
    });
  }

  Future<void> _saveArtwork() async {
    if (_saving || _image == null) return;
    setState(() => _saving = true);

    try {
      final boundary =
          _canvasKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final captured = await boundary.toImage(pixelRatio: 2.0);
      final byteData =
          await captured.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();

      final dir = await getApplicationDocumentsDirectory();
      final artDir = Directory('${dir.path}/art');
      await artDir.create(recursive: true);
      final file = File(
          '${artDir.path}/art_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes);

      ref.read(myArtProvider.notifier).save(file.path, widget.label);

      if (!mounted) return;
      setState(() {
        _saving = false;
        _savedOnce = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Saved to My Art Gallery! 🎨'),
          backgroundColor: const Color(0xFF7C3AED),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C1917),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: _image == null
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: Colors.white38, strokeWidth: 2))
                  : LayoutBuilder(
                      builder: (ctx, constraints) => InteractiveViewer(
                        transformationController: _zoomCtrl,
                        minScale: 1.0,
                        maxScale: 4.0,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (d) => _pendingTapPos = d.localPosition,
                          onTapCancel: () => _pendingTapPos = null,
                          onTap: _busy
                              ? null
                              : () {
                                  final pos = _pendingTapPos;
                                  _pendingTapPos = null;
                                  if (pos != null) {
                                    _onTap(pos, constraints.biggest);
                                  }
                                },
                          child: Container(
                            color: Colors.white,
                            child: RepaintBoundary(
                              key: _canvasKey,
                              child: CustomPaint(
                                size: constraints.biggest,
                                painter: _ColoringPainter(image: _image!),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
            _buildPalette(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        border: Border(
            bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
          Text(
            '${widget.label} 🎨',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          _ActionBtn(
            icon: Icons.undo_rounded,
            label: 'Undo',
            enabled: _undoStack.isNotEmpty && !_busy,
            onTap: _undo,
          ),
          const SizedBox(width: 8),
          _ActionBtn(
            icon: Icons.refresh_rounded,
            label: 'Clear',
            enabled: !_busy,
            onTap: _reset,
          ),
          const SizedBox(width: 8),
          _ActionBtn(
            icon: _savedOnce
                ? Icons.check_circle_rounded
                : Icons.save_alt_rounded,
            label: _saving ? '...' : 'Save',
            enabled: !_busy && !_saving && _image != null,
            onTap: _saveArtwork,
            accent: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPalette() {
    return Container(
      height: 76,
      decoration: const BoxDecoration(
        color: Color(0xFF0C0A09),
        border: Border(top: BorderSide(color: Color(0xFF292524))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _kPalette.length,
        itemBuilder: (_, i) {
          final c = _kPalette[i];
          final selected = _color.toARGB32() == c.toARGB32();
          return GestureDetector(
            onTap: () => setState(() => _color = c),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 44,
              height: 44,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.2),
                  width: selected ? 3.0 : 1.5,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: c.withValues(alpha: 0.7),
                          blurRadius: 10,
                          spreadRadius: 1,
                        )
                      ]
                    : null,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Header action button ──────────────────────────────────────────────────────

class _ActionBtn extends StatelessWidget {
  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.accent = false,
  });
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final fg = accent ? const Color(0xFFFDE047) : Colors.white;
    final bg = accent
        ? Colors.amber.withValues(alpha: 0.18)
        : Colors.white.withValues(alpha: 0.1);
    final border = accent
        ? Colors.amber.withValues(alpha: 0.5)
        : Colors.white.withValues(alpha: 0.2);
    return Opacity(
      opacity: enabled ? 1.0 : 0.35,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: fg, size: 16),
              const SizedBox(width: 4),
              Text(label,
                  style: TextStyle(
                      color: fg,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Custom painter ────────────────────────────────────────────────────────────

class _ColoringPainter extends CustomPainter {
  const _ColoringPainter({required this.image});
  final ui.Image image;

  @override
  void paint(Canvas canvas, Size size) {
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    final scale = math.min(size.width / iw, size.height / ih);
    final dx = (size.width - iw * scale) / 2;
    final dy = (size.height - ih * scale) / 2;

    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, iw, ih),
      Rect.fromLTWH(dx, dy, iw * scale, ih * scale),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_ColoringPainter old) => old.image != image;
}
