import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/authentication/application/auth_notifier.dart';
import '../features/authentication/presentation/forgot_password_screen.dart';
import '../features/authentication/presentation/login_screen.dart';
import '../features/authentication/presentation/register_screen.dart';
import '../features/home/home_screen.dart';
import '../features/screen_time/lock_screen.dart';
import '../features/screen_time/usage_provider.dart';
import '../features/abc/abc_map_screen.dart';
import '../features/abc/abc_screen.dart';
import '../features/abc/abc_spell_screen.dart';
import '../features/math/math_map_screen.dart';
import '../features/math/math_quiz_screen.dart';
import '../features/math/math_screen.dart';
import '../features/abc/abc_hub_screen.dart';
import '../features/abc/word_match_screen.dart';
import '../features/abc/missing_letter_screen.dart';
import '../features/art/art_screen.dart';
import '../features/math/math_hub_screen.dart';
import '../features/puzzle/puzzle_game_screen.dart';
import '../features/puzzle/puzzle_map_screen.dart';
import '../features/dot_to_dot/dot_to_dot_game_screen.dart';
import '../features/letter_tracing/letter_tracing_game_screen.dart';
import '../features/coloring/coloring_screen.dart';
import '../features/coloring/coloring_pick_screen.dart';
import '../features/art/my_art_screen.dart';
import '../features/science/science_screen.dart';
import '../features/science/space_explorer_screen.dart';
import '../features/science/animal_kingdom_screen.dart';
import '../features/science/baby_match_screen.dart';
import '../features/science/elements/screens/periodic_table_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/math/shape_explorer_screen.dart';
import '../features/math/counting_tap_screen.dart';
import '../features/math/pattern_game_screen.dart';
import '../shared/services/route_observer.dart';
import '../features/settings/settings_screen.dart';
import '../features/music/music_screen.dart';
import '../features/number_tracing/number_tracing_screen.dart';
import '../features/number_tracing/number_tracing_game_screen.dart';
import '../features/shop/shop_screen.dart';
import '../features/profile/border_collection_screen.dart';
import '../features/story/story_list_screen.dart';
import '../features/story/story_reader_screen.dart';
import '../features/quiz/daily_quiz_screen.dart';
import '../features/quiz/weekly_quiz_screen.dart';
import '../shared/widgets/video_background.dart';

/// Route name constants
abstract final class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const home = '/home';
  static const locked = '/locked';
  static const settings = '/settings';
  static const abc      = '/abc';
  static const abcLearn = '/abc-learn';
  static const abcMap   = '/abc-map';
  static const abcSpell      = '/abc-spell';
  static const wordMatch      = '/word-match';
  static const missingLetter  = '/missing-letter';
  static const math      = '/math';
  static const mathCount = '/math-count';
  static const mathMap   = '/math-map';
  static const mathQuiz  = '/math-quiz';
  static const art        = '/art';
  static const puzzleMap  = '/puzzle-map';
  static const puzzleGame = '/puzzle-game';
  static const dotMap     = '/dot-map';
  static const dotGame    = '/dot-game';
  static const letterTracing  = '/letter-tracing';
  static const letterTracePlay = '/letter-trace-play';
  static const coloring     = '/coloring';
  static const coloringPlay = '/coloring-play';
  static const myArt        = '/my-art';
  static const science       = '/science';
  static const spaceExplorer   = '/space-explorer';
  static const animalKingdom  = '/animal-kingdom';
  static const babyMatch      = '/baby-match';
  static const periodicTable   = '/periodic-table';
  static const profile        = '/profile';
  static const shapeExplorer  = '/shape-explorer';
  static const countingTap    = '/counting-tap';
  static const patternGame    = '/pattern-game';
  static const music             = '/music';
  static const numberTracing     = '/number-tracing';
  static const numberTracingPlay = '/number-tracing-play';
  static const shop              = '/shop';
  static const borderCollection  = '/border-collection';
  static const storyList         = '/story';
  static const storyReader       = '/story-read';
  static const dailyQuiz         = '/daily-quiz';
  static const weeklyQuiz        = '/weekly-quiz';
}

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    observers: [appRouteObserver],
    refreshListenable: RouterNotifier(ref),
    redirect: (context, state) {
      final loc = state.matchedLocation;

      // Splash owns its own navigation — don't touch it
      if (loc == AppRoutes.splash) return null;

      final isLoggedIn = authState.asData?.value != null;
      final isOnAuth = loc == AppRoutes.login ||
          loc == AppRoutes.register ||
          loc == AppRoutes.forgotPassword;

      // Screen-time lock wins
      final isLocked = ref.read(usageProvider).isLocked;
      if (isLocked && loc != AppRoutes.locked) return AppRoutes.locked;

      // Not logged in and not on an auth screen → send to login
      if (!isLoggedIn && !isOnAuth) return AppRoutes.login;

      // Logged in and on an auth screen → send to home
      if (isLoggedIn && isOnAuth) return AppRoutes.home;

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, __) => const _SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.locked,
        builder: (_, __) => const LockScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.abc,
        builder: (_, __) => const AbcHubScreen(),
      ),
      GoRoute(
        path: AppRoutes.abcLearn,
        builder: (_, __) => const AbcScreen(),
      ),
      GoRoute(
        path: AppRoutes.abcMap,
        builder: (_, __) => const AbcMapScreen(),
      ),
      GoRoute(
        path: AppRoutes.abcSpell,
        builder: (context, state) {
          final letter = state.extra as String? ?? 'A';
          return AbcSpellScreen(letter: letter);
        },
      ),
      GoRoute(
        path: AppRoutes.wordMatch,
        builder: (_, __) => const WordMatchScreen(),
      ),
      GoRoute(
        path: AppRoutes.missingLetter,
        builder: (_, __) => const MissingLetterScreen(),
      ),
      GoRoute(
        path: AppRoutes.math,
        builder: (_, __) => const MathHubScreen(),
      ),
      GoRoute(
        path: AppRoutes.mathCount,
        builder: (_, __) => const MathScreen(),
      ),
      GoRoute(
        path: AppRoutes.mathMap,
        builder: (_, __) => const MathMapScreen(),
      ),
      GoRoute(
        path: AppRoutes.mathQuiz,
        builder: (context, state) {
          final idx = state.extra as int? ?? 0;
          return MathQuizScreen(stageIdx: idx);
        },
      ),
      GoRoute(
        path: AppRoutes.art,
        builder: (_, __) => const ArtScreen(),
      ),
      GoRoute(
        path: AppRoutes.puzzleMap,
        builder: (_, __) => const PuzzleMapScreen(),
      ),
      GoRoute(
        path: AppRoutes.puzzleGame,
        builder: (context, state) {
          final idx = state.extra as int? ?? 0;
          return PuzzleGameScreen(stageIdx: idx);
        },
      ),
      GoRoute(
        path: AppRoutes.dotMap,
        builder: (_, __) => const DotToDotScreen(),
      ),
      GoRoute(
        path: AppRoutes.dotGame,
        builder: (context, state) {
          final idx = state.extra as int? ?? 0;
          return DotToDotGameScreen(stageIdx: idx);
        },
      ),
      GoRoute(
        path: AppRoutes.letterTracing,
        builder: (_, __) => const LetterTracingScreen(),
      ),
      GoRoute(
        path: AppRoutes.letterTracePlay,
        builder: (context, state) {
          final letter = state.extra as String? ?? 'A';
          return LetterTracingGameScreen(letter: letter);
        },
      ),
      GoRoute(
        path: AppRoutes.coloring,
        builder: (_, __) => const ColoringPickScreen(),
      ),
      GoRoute(
        path: AppRoutes.coloringPlay,
        builder: (context, state) {
          final extra = state.extra as Map<String, String>? ?? {};
          return ColoringScreen(
            imagePath: extra['path'] ?? 'assets/images/coloring/dino.jpg',
            label: extra['label'] ?? 'Dino 🦕',
          );
        },
      ),
      GoRoute(
        path: AppRoutes.myArt,
        builder: (_, __) => const MyArtScreen(),
      ),
      GoRoute(
        path: AppRoutes.science,
        builder: (_, __) => const ScienceScreen(),
      ),
      GoRoute(
        path: AppRoutes.spaceExplorer,
        builder: (_, __) => const SpaceExplorerScreen(),
      ),
      GoRoute(
        path: AppRoutes.animalKingdom,
        builder: (_, __) => const AnimalKingdomScreen(),
      ),
      GoRoute(
        path: AppRoutes.babyMatch,
        builder: (_, __) => const BabyMatchScreen(),
      ),
      GoRoute(
        path: AppRoutes.periodicTable,
        builder: (_, __) => const PeriodicTableScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.shapeExplorer,
        builder: (_, __) => const ShapeExplorerScreen(),
      ),
      GoRoute(
        path: AppRoutes.countingTap,
        builder: (_, __) => const CountingTapScreen(),
      ),
      GoRoute(
        path: AppRoutes.patternGame,
        builder: (_, __) => const PatternGameScreen(),
      ),
      GoRoute(
        path: AppRoutes.music,
        builder: (_, __) => const MusicScreen(),
      ),
      GoRoute(
        path: AppRoutes.numberTracing,
        builder: (_, __) => const NumberTracingScreen(),
      ),
      GoRoute(
        path: AppRoutes.numberTracingPlay,
        builder: (context, state) {
          final n = state.extra as int? ?? 0;
          return NumberTracingGameScreen(number: n);
        },
      ),
      GoRoute(
        path: AppRoutes.shop,
        builder: (_, __) => const ShopScreen(),
      ),
      GoRoute(
        path: AppRoutes.borderCollection,
        builder: (_, __) => const BorderCollectionScreen(),
      ),
      GoRoute(
        path: AppRoutes.storyList,
        builder: (_, __) => const StoryListScreen(),
      ),
      GoRoute(
        path: AppRoutes.storyReader,
        builder: (context, state) {
          final id = state.extra as String? ?? '';
          return StoryReaderScreen(storyId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.dailyQuiz,
        builder: (_, __) => const DailyQuizScreen(),
      ),
      GoRoute(
        path: AppRoutes.weeklyQuiz,
        builder: (_, __) => const WeeklyQuizScreen(),
      ),
    ],
  );
});

/// Makes GoRouter react to auth + usage state changes.
class RouterNotifier extends ChangeNotifier {
  RouterNotifier(this._ref) {
    _ref.listen(authStateProvider, (_, __) => notifyListeners());
    _ref.listen(usageProvider, (_, __) => notifyListeners());
  }

  final Ref _ref;
}

// ── Splash screen ─────────────────────────────────────────────────────────

/// Shows the video background + logo animation for at least [_minMs] ms.
/// After that delay AND once auth state has resolved, navigates to the
/// correct destination.  The router redirect intentionally skips this
/// route so the splash always plays in full.
class _SplashScreen extends ConsumerStatefulWidget {
  const _SplashScreen();

  @override
  ConsumerState<_SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<_SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _minMs = 2800;

  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;
  late final Animation<double> _taglineFade;

  bool _minTimeElapsed = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: const Interval(0.0, 0.4)),
    );
    _scale = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut),
    );
    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: const Interval(0.5, 1.0)),
    );

    _ctrl.forward();

    Future.delayed(const Duration(milliseconds: _minMs), () {
      if (mounted) setState(() => _minTimeElapsed = true);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _maybeNavigate() {
    if (_navigated || !_minTimeElapsed) return;
    final authState = ref.read(authStateProvider);
    if (authState.isLoading) return;

    _navigated = true;
    final isLocked = ref.read(usageProvider).isLocked;
    if (isLocked) {
      context.go(AppRoutes.locked);
    } else if (authState.asData?.value != null) {
      context.go(AppRoutes.home);
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Re-check every time auth or time state changes
    final authState = ref.watch(authStateProvider);
    if (_minTimeElapsed && !authState.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeNavigate());
    }

    return Scaffold(
      body: VideoBackground(
        overlayOpacity: 0.45,
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              // Logo
              FadeTransition(
                opacity: _fade,
                child: ScaleTransition(
                  scale: _scale,
                  child: Container(
                    height: 130,
                    constraints: const BoxConstraints(maxWidth: 320),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 40,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: Image.asset(
                        'assets/images/app-logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Text('🦊', style: TextStyle(fontSize: 72)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Tagline
              FadeTransition(
                opacity: _taglineFade,
                child: const Text(
                  'Learn. Play. Grow.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              const Spacer(flex: 2),
              // Loading dots
              FadeTransition(
                opacity: _taglineFade,
                child: const _LoadingDots(),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Animated loading dots ────────────────────────────────────────────────────

class _LoadingDots extends StatefulWidget {
  const _LoadingDots();

  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final offset = ((_ctrl.value * 3) - i).clamp(0.0, 1.0);
            final bounce = (offset < 0.5 ? offset : 1 - offset) * 2;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 8,
              height: 8 + bounce * 6,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.5 + bounce * 0.5),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        );
      },
    );
  }
}
