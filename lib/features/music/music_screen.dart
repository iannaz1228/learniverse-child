import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_theme.dart';

// ── Song definitions ──────────────────────────────────────────────────────────

class _SongDef {
  const _SongDef({
    required this.title,
    required this.emoji,
    required this.description,
    required this.videoPath,
    required this.gradientColors,
  });

  final String title;
  final String emoji;
  final String description;
  final String videoPath;
  final List<Color> gradientColors;
}

const _kSongs = [
  _SongDef(
    title: 'ABC Song',
    emoji: '🔤',
    description: 'Sing along and learn all 26 letters!',
    videoPath: 'assets/video/abc_song.mp4',
    gradientColors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
  ),
  _SongDef(
    title: '123 Counting Song',
    emoji: '🔢',
    description: 'Count along with fun numbers!',
    videoPath: 'assets/video/123-video.mp4',
    gradientColors: [Color(0xFFF59E0B), Color(0xFFEA580C)],
  ),
];

// ── Music hub screen ──────────────────────────────────────────────────────────

class MusicScreen extends StatefulWidget {
  const MusicScreen({super.key});

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen> {
  int? _playingIndex;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;

    if (_playingIndex != null) {
      return _SongPlayer(
        song: _kSongs[_playingIndex!],
        onClose: () => setState(() => _playingIndex = null),
      );
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2D1B69), Color(0xFF7C3AED), Color(0xFFA855F7)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ────────────────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(4, top + 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white),
                  ),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Music & Songs 🎵',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'Learn through music!',
                          style: TextStyle(
                              color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // ── Song cards ────────────────────────────────────────────────────
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                itemCount: _kSongs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, i) => _SongCard(
                  song: _kSongs[i],
                  onPlay: () => setState(() => _playingIndex = i),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Song card ─────────────────────────────────────────────────────────────────

class _SongCard extends StatelessWidget {
  const _SongCard({required this.song, required this.onPlay});

  final _SongDef song;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPlay,
      child: Container(
        height: 140,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: song.gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: song.gradientColors.last.withValues(alpha: 0.45),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Background emoji (decorative)
            Positioned(
              right: 16,
              bottom: 0,
              child: Text(song.emoji,
                  style: const TextStyle(fontSize: 72)),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    song.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    song.description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.80),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.40)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.play_arrow_rounded,
                            color: Colors.white, size: 18),
                        SizedBox(width: 4),
                        Text(
                          'Play',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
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
      ),
    );
  }
}

// ── Full-screen song player ───────────────────────────────────────────────────

class _SongPlayer extends StatefulWidget {
  const _SongPlayer({required this.song, required this.onClose});

  final _SongDef song;
  final VoidCallback onClose;

  @override
  State<_SongPlayer> createState() => _SongPlayerState();
}

class _SongPlayerState extends State<_SongPlayer> {
  late VideoPlayerController _ctrl;
  bool _initialized = false;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _ctrl = VideoPlayerController.asset(widget.song.videoPath)
      ..initialize().then((_) {
        if (mounted) {
          setState(() => _initialized = true);
          _ctrl.setVolume(1.0);
          _ctrl.play();
        }
      });
    _ctrl.addListener(_onVideoUpdate);
  }

  void _onVideoUpdate() {
    if (!mounted) return;
    setState(() {});
    if (_ctrl.value.position >= _ctrl.value.duration &&
        _ctrl.value.duration > Duration.zero) {
      _close();
    }
  }

  void _close() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    widget.onClose();
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onVideoUpdate);
    _ctrl.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final pos = _ctrl.value.position;
    final dur = _ctrl.value.duration;
    final progress = (dur.inMilliseconds > 0 && _initialized)
        ? (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return GestureDetector(
      onTap: () => setState(() => _showControls = !_showControls),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // ── Video ─────────────────────────────────────────────────────
            if (_initialized)
              Center(
                child: AspectRatio(
                  aspectRatio: _ctrl.value.aspectRatio,
                  child: VideoPlayer(_ctrl),
                ),
              )
            else
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),

            // ── Controls overlay ─────────────────────────────────────────
            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 250),
              child: IgnorePointer(
                ignoring: !_showControls,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.black54, Colors.transparent, Colors.black54],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      children: [
                        // Top bar
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: _close,
                                icon: const Icon(Icons.close_rounded,
                                    color: Colors.white, size: 28),
                              ),
                              Expanded(
                                child: Text(
                                  '${widget.song.emoji} ${widget.song.title}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(width: 48),
                            ],
                          ),
                        ),
                        const Spacer(),
                        // Bottom controls
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Column(
                            children: [
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 8),
                                  overlayShape: const RoundSliderOverlayShape(
                                      overlayRadius: 16),
                                  activeTrackColor: AppTheme.sun,
                                  inactiveTrackColor: Colors.white30,
                                  thumbColor: AppTheme.sun,
                                  overlayColor:
                                      AppTheme.sun.withValues(alpha: 0.3),
                                  trackHeight: 4,
                                ),
                                child: Slider(
                                  value: progress,
                                  onChanged: _initialized
                                      ? (v) => _ctrl.seekTo(Duration(
                                            milliseconds:
                                                (dur.inMilliseconds * v)
                                                    .round()))
                                      : null,
                                ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    _fmt(pos),
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 12),
                                  ),
                                  const Spacer(),
                                  // Rewind 10s
                                  IconButton(
                                    onPressed: () => _ctrl.seekTo(Duration(
                                        seconds: (pos.inSeconds - 10)
                                            .clamp(0, dur.inSeconds))),
                                    icon: const Icon(Icons.replay_10_rounded,
                                        color: Colors.white, size: 28),
                                  ),
                                  // Play / Pause
                                  GestureDetector(
                                    onTap: () => _ctrl.value.isPlaying
                                        ? _ctrl.pause()
                                        : _ctrl.play(),
                                    child: Container(
                                      width: 56,
                                      height: 56,
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        _ctrl.value.isPlaying
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                        color: Colors.black,
                                        size: 32,
                                      ),
                                    ),
                                  ),
                                  // Forward 10s
                                  IconButton(
                                    onPressed: () => _ctrl.seekTo(Duration(
                                        seconds: (pos.inSeconds + 10)
                                            .clamp(0, dur.inSeconds))),
                                    icon: const Icon(Icons.forward_10_rounded,
                                        color: Colors.white, size: 28),
                                  ),
                                  Text(
                                    _fmt(dur),
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
