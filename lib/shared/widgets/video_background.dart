import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../services/route_observer.dart';

/// Full-screen background video with a dark overlay.
/// Automatically pauses when another route is pushed on top and resumes when
/// the user comes back — so hub video audio never bleeds into child screens.
class VideoBackground extends StatefulWidget {
  const VideoBackground({
    super.key,
    required this.child,
    this.videoAsset = 'assets/video/auth_bg.mp4',
    this.overlayOpacity = 0.55,
    this.blurSigma = 0.0,
    this.cropBottomFraction = 0.0,
    this.volume = 1.0,
  });

  final Widget child;
  final String videoAsset;

  /// Darkness of the semi-transparent overlay (0 = none, 1 = fully black)
  final double overlayOpacity;

  /// Blur strength applied over the video (0 = no blur)
  final double blurSigma;

  /// Fraction of the video height to crop from the bottom (0.0–0.3).
  /// Useful to hide watermarks: 0.08 hides the bottom 8%.
  final double cropBottomFraction;

  /// Video audio volume (0.0 = muted, 1.0 = full)
  final double volume;

  @override
  State<VideoBackground> createState() => _VideoBackgroundState();
}

class _VideoBackgroundState extends State<VideoBackground>
    with RouteAware, WidgetsBindingObserver {
  late VideoPlayerController _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = VideoPlayerController.asset(widget.videoAsset)
      ..initialize().then((_) {
        if (mounted) {
          setState(() => _initialized = true);
          _controller.setLooping(true);
          _controller.setVolume(widget.volume);
          _controller.play();
        }
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  // ── RouteAware ──────────────────────────────────────────────────────────────

  /// Another route was pushed on top — pause so audio doesn't bleed through.
  @override
  void didPushNext() => _controller.pause();

  /// The route above was popped — resume.
  @override
  void didPopNext() {
    if (_initialized) _controller.play();
  }

  // ── App lifecycle ───────────────────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _controller.pause();
    } else if (state == AppLifecycleState.resumed && _initialized) {
      _controller.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // ── Video layer ──────────────────────────────────────
        if (_initialized)
          widget.cropBottomFraction > 0
              ? ClipRect(
                  child: Transform.scale(
                    scale: 1.0 / (1.0 - widget.cropBottomFraction),
                    alignment: Alignment.topCenter,
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: _controller.value.size.width,
                        height: _controller.value.size.height,
                        child: VideoPlayer(_controller),
                      ),
                    ),
                  ),
                )
              : FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                )
        else
          // Fallback gradient while video loads
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF3B0764), Color(0xFF7C3AED), Color(0xFFA855F7)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        // ── Blur layer (optional) ────────────────────────────
        if (widget.blurSigma > 0)
          BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: widget.blurSigma,
              sigmaY: widget.blurSigma,
            ),
            child: const SizedBox.expand(),
          ),
        // ── Dark overlay ─────────────────────────────────────
        Container(
          color: Colors.black.withValues(alpha: widget.overlayOpacity),
        ),
        // ── Content ──────────────────────────────────────────
        widget.child,
      ],
    );
  }
}
