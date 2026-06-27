import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'story_provider.dart';
import '../../routes/app_router.dart';

class StoryReaderScreen extends ConsumerStatefulWidget {
  const StoryReaderScreen({super.key, required this.storyId});
  final String storyId;

  @override
  ConsumerState<StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends ConsumerState<StoryReaderScreen> {
  WebViewController? _webCtrl;
  String? _loadedId;

  void _initWebView(String youtubeId) {
    if (_loadedId == youtubeId) return;
    _loadedId = youtubeId;

    // Landscape + hide all system chrome for a cinematic view
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _webCtrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 10; Mobile) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36',
      )
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (req) {
          // Allow the initial video load and about:blank (used when exiting)
          final uri = Uri.tryParse(req.url);
          if (uri == null) return NavigationDecision.prevent;
          if (req.url == 'about:blank') return NavigationDecision.navigate;
          final isYouTube = uri.host.contains('youtube.com') ||
              uri.host.contains('youtu.be') ||
              uri.host.contains('googlevideo.com') ||
              uri.host.contains('ytimg.com');
          // Block navigation to other YouTube pages (search, home, other videos)
          if (isYouTube && uri.queryParameters['v'] == youtubeId) {
            return NavigationDecision.navigate;
          }
          if (isYouTube && uri.queryParameters['v'] == null) {
            // Allow supporting requests (images, scripts, APIs)
            return NavigationDecision.navigate;
          }
          // Block clicking other videos or YouTube home
          return NavigationDecision.prevent;
        },
        onPageFinished: (_) => _injectFullscreen(),
      ))
      ..loadRequest(
        Uri.parse('https://m.youtube.com/watch?v=$youtubeId&autoplay=1'),
      );

    setState(() {});
  }

  void _injectFullscreen() {
    _webCtrl?.runJavaScript('''
      (function() {
        function tryFullscreen() {
          var video = document.querySelector('video');
          if (video) {
            if (video.requestFullscreen) { video.requestFullscreen(); return; }
            if (video.webkitRequestFullscreen) { video.webkitRequestFullscreen(); return; }
          }
          var selectors = [
            'button[aria-label="Full screen"]',
            'button[title="Full screen"]',
            '.fullscreen-button',
            '[data-icon="fullscreen"]'
          ];
          for (var s of selectors) {
            var btn = document.querySelector(s);
            if (btn) { btn.click(); return; }
          }
        }
        setTimeout(tryFullscreen, 1200);
        setTimeout(tryFullscreen, 2500);
      })();
    ''');
  }

  void _exitVideo() {
    _webCtrl?.loadRequest(Uri.parse('about:blank'));
    // Restore portrait + system UI before popping
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
    );
    if (mounted) context.pop();
  }

  @override
  void dispose() {
    // Always restore in case we set landscape
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final storyAsync = ref.watch(storyDetailProvider(widget.storyId));

    return Scaffold(
      backgroundColor: Colors.black,
      body: storyAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
          error: (_, __) => _errorView(context),
          data: (story) {
            if (story == null) return _errorView(context);

            // Gate check
            final unlockedIds = ref.watch(unlockedStoryIdsProvider).value ?? {};
            final storyPack = ref.watch(storyPackProvider).value ?? false;
            if (!canReadStory(story, unlockedIds, storyPack: storyPack)) {
              return _LockedGate(story: story);
            }

            if (!story.isVideo) {
              return _NoVideoView(story: story);
            }

            _initWebView(story.youtubeId!);

            if (_webCtrl == null) {
              return const Center(
                  child: CircularProgressIndicator(color: Colors.white));
            }

            return Stack(
              children: [
                WebViewWidget(controller: _webCtrl!),
                // Back button — top-left corner
                Positioned(
                  top: 12,
                  left: 12,
                  child: Material(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(24),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: _exitVideo,
                      child: const Padding(
                        padding: EdgeInsets.all(10),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
  }

  Widget _errorView(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('😔', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          const Text('Could not load story',
              style: TextStyle(color: Colors.white)),
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Go back', style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }
}

// ── No video available ────────────────────────────────────────────────────────

class _NoVideoView extends StatelessWidget {
  const _NoVideoView({required this.story});
  final Story story;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white),
            ),
          ),
          const Spacer(),
          const Text('📭', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          const Text('No video available for this story.',
              style: TextStyle(color: Colors.white70, fontSize: 15)),
          const Spacer(),
        ],
      ),
    );
  }
}

// ── Locked gate ───────────────────────────────────────────────────────────────

class _LockedGate extends StatelessWidget {
  const _LockedGate({required this.story});
  final Story story;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0C4A6E), Color(0xFF1E293B)],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white),
              ),
            ),
            const Spacer(),
            Icon(
              story.isPremium
                  ? Icons.workspace_premium_rounded
                  : Icons.lock_rounded,
              size: 72,
              color: story.isPremium
                  ? const Color(0xFFE879F9)
                  : const Color(0xFFFBBF24),
            ),
            const SizedBox(height: 20),
            Text(
              story.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            if (story.isPremium)
              const Text(
                'Ask a parent to unlock the\nStory Pack in the parent app!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 15),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Unlock this story for ',
                      style: TextStyle(color: Colors.white70, fontSize: 15)),
                  Text('${story.coinPrice} ',
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                          fontWeight: FontWeight.w800)),
                  Image.asset(
                    'assets/images/icons/coin-icon.png',
                    width: 18,
                    height: 18,
                    errorBuilder: (_, __, ___) => const Icon(
                        Icons.monetization_on_rounded,
                        color: Color(0xFFFBBF24),
                        size: 18),
                  ),
                ],
              ),
            const SizedBox(height: 28),
            if (!story.isPremium)
              FilledButton.icon(
                onPressed: () {
                  context.pop();
                  context.push(AppRoutes.storyList);
                },
                icon: Image.asset(
                  'assets/images/icons/coin-icon.png',
                  width: 18,
                  height: 18,
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.monetization_on_rounded,
                      color: Colors.white,
                      size: 18),
                ),
                label: const Text('Go unlock it'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 28, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
