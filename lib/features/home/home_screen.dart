import 'dart:math' as math;

import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../routes/app_router.dart';
import '../../shared/domain/reward_models.dart';
import '../../core/supabase_bootstrap.dart';
import '../../features/authentication/application/auth_notifier.dart';
import '../../shared/providers/parent_controls_provider.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/widgets/avatar_with_border.dart';
import '../abc/abc_provider.dart';
import '../abc/abc_challenge_provider.dart';
import '../math/math_challenge_provider.dart';
import '../puzzle/puzzle_provider.dart';
import '../settings/settings_notifier.dart';
import '../daily_challenge/daily_challenge_provider.dart';
import '../quiz/quiz_banner_widget.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _navIndex = 0;
  bool _encouragementShown = false;
  bool _birthdayShown = false;
  bool _syncedOnOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_syncedOnOpen) {
        _syncedOnOpen = true;
        await ref.read(profileProvider.notifier).pullCoinsFromSupabase();
        ref.read(profileProvider.notifier).pushAllToSupabase();
      }
      await _checkEncouragement();
      if (mounted) _checkBirthday();
    });
  }

  Future<void> _checkEncouragement() async {
    if (_encouragementShown || !mounted) return;
    final controls = await ref.read(parentControlsProvider.future);
    final msg = controls.encouragementMessage;
    if (msg == null || msg.isEmpty || !mounted) return;
    _encouragementShown = true;
    await showDialog(
      context: context,
      builder: (_) => _EncouragementDialog(message: msg),
    );
    if (!mounted) return;
    try {
      final client = ref.read(supabaseClientProvider);
      final userId = ref.read(authStateProvider).asData?.value?.id;
      if (client != null && userId != null) {
        await client.from('profiles')
            .update({'encouragement_message': null})
            .eq('id', userId);
        ref.invalidate(parentControlsProvider);
      }
    } catch (_) {}
  }

  void _checkBirthday() {
    if (_birthdayShown || !mounted) return;
    final profile = ref.read(profileProvider);
    if (!profile.isBirthdayToday) return;
    _birthdayShown = true;
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'birthday',
      barrierColor: Colors.black54,
      transitionDuration: Duration.zero,
      pageBuilder: (ctx, _, __) => _BirthdayPage(name: profile.nickname),
    );
  }

  static const _modules = [
    _ModuleInfo(
      emoji: '🔤',
      imagePath: 'assets/images/ABC-ICON.png',
      title: 'ABC Adventures',
      subtitle: 'Learn the alphabet',
      color: Color(0xFF6366F1),
      route: AppRoutes.abc,
      controlKey: 'abc',
    ),
    _ModuleInfo(
      emoji: '🔢',
      imagePath: 'assets/images/123-ICON.png',
      title: 'Math Magic',
      subtitle: 'Count the fish!',
      color: Color(0xFFF59E0B),
      route: AppRoutes.math,
      controlKey: 'math',
    ),
    _ModuleInfo(
      emoji: '🎨',
      imagePath: 'assets/images/art.png',
      title: 'Art Explorers',
      subtitle: 'Colors & creativity',
      color: Color(0xFFEC4899),
      route: AppRoutes.art,
      controlKey: 'art',
    ),
    _ModuleInfo(
      emoji: '🔬',
      imagePath: 'assets/images/scienceicon.png',
      title: 'Science Stars',
      subtitle: 'Discover the world',
      color: Color(0xFF10B981),
      route: AppRoutes.science,
      controlKey: 'science',
    ),
    _ModuleInfo(
      emoji: '📖',
      imagePath: 'assets/images/icons/story-time-icon.png',
      title: 'Story Time',
      subtitle: 'Read & listen',
      color: Color(0xFF0EA5E9),
      route: AppRoutes.storyList,
      controlKey: 'story',
    ),
    _ModuleInfo(
      emoji: '🎵',
      imagePath: 'assets/images/icons/music-song-icon.png',
      title: 'Music & Songs',
      subtitle: 'Learn through songs',
      color: Color(0xFF8B5CF6),
      route: AppRoutes.music,
      controlKey: 'music',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final avatar = resolveAvatar(profile);

    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: IndexedStack(
        index: _navIndex,
        children: [
          _HomeTab(
            profile: profile,
            avatar: avatar,
            modules: _modules,
            onSeeAll: () => setState(() => _navIndex = 1),
          ),
          const _ExploreTab(),
          const _LearnTab(),
          const _BadgesTab(),
          const _StubTab(emoji: '👤', label: 'Profile'),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        current: _navIndex,
        onTap: (i) {
          if (i == 4) {
            context.push(AppRoutes.profile);
            return;
          }
          setState(() => _navIndex = i);
        },
      ),
    );
  }
}

// ── Home tab content ────────────────────────────────────────────────────────

class _HomeTab extends StatelessWidget {
  const _HomeTab({
    required this.profile,
    required this.avatar,
    required this.modules,
    required this.onSeeAll,
  });

  final dynamic profile;
  final String avatar;
  final List<_ModuleInfo> modules;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // ── Top header ──────────────────────────────────────
        SliverToBoxAdapter(child: _Header(avatar: avatar, profile: profile)),

        // ── Daily Challenge banner ───────────────────────────
        const SliverToBoxAdapter(child: SizedBox(height: 20)),
        const SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(child: _DailyChallengeBanner()),
        ),

        // ── Module grid ──────────────────────────────────────
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                const Text(
                  'My Learning',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.ink,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: onSeeAll,
                  child: Text(
                    'See all →',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.purple,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.1,
            ),
            delegate: SliverChildBuilderDelegate(
              (ctx, i) => _ModuleCard(info: modules[i]),
              childCount: modules.length,
            ),
          ),
        ),

        // ── Daily & Weekly Quiz banners ───────────────────────
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
        const SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(child: QuizBannerWidget()),
        ),

        // ── My Progress ──────────────────────────────────────
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(
            child: _ProgressSection(profile: profile),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }
}

// ── Header ──────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.avatar, required this.profile});

  final String avatar;
  final dynamic profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.purpleDark, AppTheme.purple, Color(0xFF9333EA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Row(
            children: [
              // Avatar with equipped border
              GestureDetector(
                onTap: () => context.push(AppRoutes.settings),
                child: AvatarWithBorder(
                  size: 52,
                  avatarUrl: profile.avatarUrl,
                  emoji: avatar,
                  nickname: profile.nickname,
                  equippedBorderId: profile.equippedBorderId,
                  bgColor: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              const SizedBox(width: 12),
              // Greeting
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back,',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      profile.nickname,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Coins
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/icons/coin-icon.png',
                      width: 20,
                      height: 20,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${profile.coins}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              // Shop
              GestureDetector(
                onTap: () => context.push(AppRoutes.shop),
                child: Image.asset(
                  'assets/images/icons/shop-icon.png',
                  width: 34,
                  height: 34,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 6),
              // Settings
              GestureDetector(
                onTap: () => context.push(AppRoutes.settings),
                child: Image.asset(
                  'assets/images/icons/settings-icon.png',
                  width: 34,
                  height: 34,
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Daily Challenge banner ────────────────────────────────────────────────────

class _DailyChallengeBanner extends ConsumerWidget {
  const _DailyChallengeBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dailyChallengeProvider);
    final challenge = state.challenge;
    final done = state.completedToday;

    return GestureDetector(
      onTap: () {
        if (!done) ref.read(dailyChallengeProvider.notifier).completeToday();
        context.push(challenge.route);
      },
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          gradient: done
              ? const LinearGradient(
                  colors: [Color(0xFF14532D), Color(0xFF166534), Color(0xFF22C55E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : const LinearGradient(
                  colors: [Color(0xFF1E1B4B), Color(0xFF4338CA), Color(0xFF7C3AED)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: (done ? const Color(0xFF22C55E) : AppTheme.purple)
                  .withValues(alpha: 0.40),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: 12, right: 60,
              child: Text('✨',
                  style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withValues(alpha: done ? 0.5 : 1.0))),
            ),
            Positioned(
              top: 30, right: 30,
              child: Text('⭐',
                  style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: done ? 0.4 : 1.0))),
            ),
            // Big emoji
            Positioned(
              right: 12,
              bottom: 0,
              child: Text(challenge.emoji,
                  style: const TextStyle(fontSize: 68)),
            ),
            // Done checkmark overlay
            if (done)
              Positioned(
                right: 12,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Color(0xFF22C55E),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: Colors.white, size: 16),
                ),
              ),
            // Text content
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 110, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.sun.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      done ? "✓ COMPLETED TODAY" : "TODAY'S CHALLENGE",
                      style: const TextStyle(
                        color: AppTheme.sun,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    challenge.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    challenge.description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: done
                          ? Colors.white.withValues(alpha: 0.20)
                          : AppTheme.sun,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          done
                              ? Icons.replay_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          done ? 'Play Again' : '+${challenge.bonusXp} XP',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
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

// ── Module card ─────────────────────────────────────────────────────────────

class _ModuleCard extends ConsumerWidget {
  const _ModuleCard({required this.info});

  final _ModuleInfo info;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isComingSoon = info.route == null;
    final controls = ref.watch(parentControlsProvider).value;
    final isDisabled = info.controlKey != null &&
        controls != null &&
        !(controls.isModuleEnabled(info.controlKey!));

    return GestureDetector(
      onTap: () {
        if (isDisabled) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${info.title} has been disabled by your parent.'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 2),
          ));
          return;
        }
        if (isComingSoon) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${info.title} coming soon!'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 2),
          ));
          return;
        }
        context.push(info.route!);
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              info.color,
              info.color.withValues(alpha: 0.75),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: info.color.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            if (isDisabled)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.block_rounded, color: Colors.white70, size: 28),
                      SizedBox(height: 4),
                      Text('Disabled', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            if (isComingSoon)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.lock_rounded,
                      color: Colors.white70, size: 14),
                ),
              ),
            if (info.imagePath != null)
              // Image-based card: image fills top, title+subtitle at bottom
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(20)),
                      child: Image.asset(
                        info.imagePath!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(info.emoji,
                              style: const TextStyle(fontSize: 40)),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.25),
                      borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(20)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          info.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          info.subtitle,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 10,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              )
            else
              Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(info.emoji, style: const TextStyle(fontSize: 36)),
                  const Spacer(),
                  Text(
                    info.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    info.subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 11,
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


// ── Progress section ────────────────────────────────────────────────────────

class _ProgressSection extends StatelessWidget {
  const _ProgressSection({required this.profile});

  final dynamic profile;

  @override
  Widget build(BuildContext context) {
    final xpProgress = profile.xpIntoLevel / profile.xpForNextLevel;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Progress',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatPill(
                emoji: '🏅',
                value: '${profile.badges.length}',
                label: 'Badges',
                color: AppTheme.sun,
              ),
              const SizedBox(width: 12),
              _StatPill(
                emoji: '🔥',
                value: '${profile.streakCurrent}',
                label: 'Day streak',
                color: AppTheme.carrot,
              ),
              const SizedBox(width: 12),
              _StatPill(
                emoji: '🪙',
                imagePath: 'assets/images/icons/coin-icon.png',
                value: '${profile.coins}',
                label: 'Coins',
                color: AppTheme.sun,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.purple.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${profile.level}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.purple,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Level ${profile.level}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppTheme.ink,
                          ),
                        ),
                        Text(
                          '${profile.xpIntoLevel} / ${profile.xpForNextLevel} XP',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: xpProgress.clamp(0.0, 1.0),
                        minHeight: 10,
                        backgroundColor: AppTheme.purple.withValues(alpha: 0.12),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppTheme.purple),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.emoji,
    required this.value,
    required this.label,
    required this.color,
    this.imagePath,
  });

  final String emoji;
  final String? imagePath;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            if (imagePath != null)
              Image.asset(imagePath!, width: 22, height: 22, fit: BoxFit.contain)
            else
              Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Bottom nav ──────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.current, required this.onTap});

  final int current;
  final void Function(int) onTap;

  static const _kPaths = [
    'assets/images/icons/home-icon.png',
    'assets/images/icons/explore-icon.png',
    'assets/images/icons/learn-icon.png',
    'assets/images/icons/badge-icon.png',
    'assets/images/icons/profile-icon.png',
  ];
  static const _kLabels = ['Home', 'Explore', 'Learn', 'Badges', 'Profile'];
  static const int _kCount = 5;
  static const double _kBarH = 62.0;
  static const double _kBubbleD = 58.0;
  // How many px the bubble top rises above the bar top edge
  static const double _kOverflow = 18.0;

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    const bubbleR = _kBubbleD / 2;
    // notch radius = bubble radius + gap
    const notchR = bubbleR + 5.0;
    // bubble center is (bubbleR - _kOverflow) px below the bar top edge
    const bubbleCenterBelowBarTop = bubbleR - _kOverflow; // positive = inside bar

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final itemW = w / _kCount;
        final targetCx = itemW * current + itemW / 2;

        return TweenAnimationBuilder<double>(
          tween: Tween<double>(end: targetCx),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeInOut,
          builder: (context, animCx, _) {
            return SizedBox(
              height: _kBarH + _kOverflow + bottomPad,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // ── Bar with animated notch ────────────────────────────
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: _kBarH + bottomPad,
                    child: CustomPaint(
                      painter: _NotchedBarPainter(
                        notchCx: animCx,
                        notchR: notchR,
                        bubbleCenterBelowBarTop: bubbleCenterBelowBarTop,
                      ),
                    ),
                  ),

                  // ── Floating active bubble ─────────────────────────────
                  Positioned(
                    top: 0,
                    left: animCx - bubbleR,
                    child: Container(
                      width: _kBubbleD,
                      height: _kBubbleD,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFA855F7), Color(0xFF7C3AED)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x667C3AED),
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Image.asset(
                          _kPaths[current],
                          width: 26,
                          height: 26,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),

                  // ── Nav items row (inactive only visible) ─────────────
                  Positioned(
                    bottom: bottomPad,
                    left: 0,
                    right: 0,
                    height: _kBarH,
                    child: Row(
                      children: List.generate(_kCount, (i) {
                        final isActive = i == current;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => onTap(i),
                            behavior: HitTestBehavior.opaque,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (!isActive)
                                  Opacity(
                                    opacity: 0.42,
                                    child: Image.asset(
                                      _kPaths[i],
                                      width: 22,
                                      height: 22,
                                      fit: BoxFit.contain,
                                    ),
                                  )
                                else
                                  const SizedBox(height: 22),
                                const SizedBox(height: 3),
                                Text(
                                  _kLabels[i],
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: isActive
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: isActive
                                        ? AppTheme.purple
                                        : Colors.grey.shade500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _NotchedBarPainter extends CustomPainter {
  const _NotchedBarPainter({
    required this.notchCx,
    required this.notchR,
    required this.bubbleCenterBelowBarTop,
  });

  final double notchCx;
  final double notchR;
  // positive = bubble center is inside (below) bar top edge
  final double bubbleCenterBelowBarTop;

  @override
  void paint(Canvas canvas, Size size) {
    const cornerR = 26.0;

    // Compute where the notch circle intersects y=0 (bar top edge).
    // Circle center: (notchCx, bubbleCenterBelowBarTop)
    // x² + (bubbleCenterBelowBarTop)² = notchR²
    final dSq = notchR * notchR - bubbleCenterBelowBarTop * bubbleCenterBelowBarTop;
    final halfChord = dSq > 0 ? math.sqrt(dSq) : notchR;
    final x1 = (notchCx - halfChord).clamp(cornerR, size.width - cornerR);
    final x2 = (notchCx + halfChord).clamp(cornerR, size.width - cornerR);

    final path = Path()
      // top-left corner
      ..moveTo(cornerR, 0)
      // top edge → left side of notch
      ..lineTo(x1, 0)
      // notch arc (counter-clockwise = curves upward, above bar top)
      ..arcToPoint(
        Offset(x2, 0),
        radius: Radius.circular(notchR),
        clockwise: false,
      )
      // top edge → top-right corner
      ..lineTo(size.width - cornerR, 0)
      ..arcToPoint(
        Offset(size.width, cornerR),
        radius: Radius.circular(cornerR),
      )
      // right side → bottom-right
      ..lineTo(size.width, size.height)
      // bottom edge
      ..lineTo(0, size.height)
      // left side → top-left corner
      ..lineTo(0, cornerR)
      ..arcToPoint(
        Offset(cornerR, 0),
        radius: Radius.circular(cornerR),
      )
      ..close();

    // Shadow
    canvas.drawShadow(path, const Color(0x22000000), 14, false);

    // Bar fill — very light warm lavender (friendly for kids, not stark white)
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFAF7FF)
        ..style = PaintingStyle.fill,
    );

    // Subtle top border
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFE9D8FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(_NotchedBarPainter old) =>
      old.notchCx != notchCx ||
      old.notchR != notchR ||
      old.bubbleCenterBelowBarTop != bubbleCenterBelowBarTop;
}

// ── Explore tab ──────────────────────────────────────────────────────────────

typedef _ActivityItem = ({String label, String emoji, String route});
typedef _ExploreSection = ({
  String title,
  String emoji,
  Color color,
  List<_ActivityItem> items
});

const List<_ExploreSection> _kExploreSections = [
  (
    title: 'ABC Adventures',
    emoji: '🔤',
    color: Color(0xFF6366F1),
    items: [
      (label: 'ABC Learning', emoji: '🔤', route: AppRoutes.abcLearn),
      (label: 'Word Match', emoji: '🔗', route: AppRoutes.wordMatch),
      (label: 'Missing Letter', emoji: '❓', route: AppRoutes.missingLetter),
      (label: 'Spelling Map', emoji: '🗺️', route: AppRoutes.abcMap),
    ],
  ),
  (
    title: 'Math Magic',
    emoji: '🔢',
    color: Color(0xFFF59E0B),
    items: [
      (label: 'Counting Fish', emoji: '🐟', route: AppRoutes.mathCount),
      (label: 'Counting Tap', emoji: '👆', route: AppRoutes.countingTap),
      (label: 'Shape Explorer', emoji: '🔷', route: AppRoutes.shapeExplorer),
      (label: 'Math Map', emoji: '🗺️', route: AppRoutes.mathMap),
      (label: 'Number Tracing', emoji: '✏️', route: AppRoutes.numberTracing),
    ],
  ),
  (
    title: 'Art Explorers',
    emoji: '🎨',
    color: Color(0xFFEC4899),
    items: [
      (label: 'Coloring', emoji: '🖌️', route: AppRoutes.coloring),
      (label: 'Letter Tracing', emoji: '✏️', route: AppRoutes.dotMap),
      (label: 'Jigsaw Puzzle', emoji: '🧩', route: AppRoutes.puzzleMap),
    ],
  ),
  (
    title: 'Science Stars',
    emoji: '🔬',
    color: Color(0xFF10B981),
    items: [
      (label: 'Space Explorer', emoji: '🪐', route: AppRoutes.spaceExplorer),
      (label: 'Animal Kingdom', emoji: '🦁', route: AppRoutes.animalKingdom),
      (label: 'Baby Match', emoji: '🐣', route: AppRoutes.babyMatch),
      (label: 'Periodic Table', emoji: '⚗️', route: AppRoutes.periodicTable),
      (label: 'Pattern Game', emoji: '🔁', route: AppRoutes.patternGame),
    ],
  ),
];

class _ExploreTab extends ConsumerWidget {
  const _ExploreTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dailyState = ref.watch(dailyChallengeProvider);
    final challenge = dailyState.challenge;
    final done = dailyState.completedToday;
    final top = MediaQuery.of(context).padding.top;

    return CustomScrollView(
      slivers: [
        // ── Header ──────────────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, top + 16, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'All Activities',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Pick anything and start learning!',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ),

        // ── Daily Quest card ─────────────────────────────────────────────────
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          sliver: SliverToBoxAdapter(
            child: GestureDetector(
              onTap: () {
                if (!done) {
                  ref.read(dailyChallengeProvider.notifier).completeToday();
                }
                context.push(challenge.route);
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: done
                      ? const LinearGradient(
                          colors: [Color(0xFF14532D), Color(0xFF22C55E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : const LinearGradient(
                          colors: [Color(0xFF1E1B4B), Color(0xFF7C3AED)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: (done
                              ? const Color(0xFF22C55E)
                              : const Color(0xFF7C3AED))
                          .withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Text(challenge.emoji,
                        style: const TextStyle(fontSize: 36)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              done ? '✓ DONE TODAY' : '⚡ DAILY QUEST',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            challenge.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            challenge.description,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      children: [
                        Text(
                          '+${challenge.bonusXp}',
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Text('XP',
                            style: TextStyle(
                                color: Colors.amber,
                                fontSize: 10,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // ── Activity sections ────────────────────────────────────────────────
        for (final section in _kExploreSections)
          SliverToBoxAdapter(child: _buildSection(context, section)),

        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }

  Widget _buildSection(BuildContext context, _ExploreSection section) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: section.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(section.emoji,
                      style: const TextStyle(fontSize: 15)),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                section.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.95,
            ),
            itemCount: section.items.length,
            itemBuilder: (ctx, i) {
              final item = section.items[i];
              return GestureDetector(
                onTap: () => ctx.push(item.route),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        section.color,
                        section.color.withValues(alpha: 0.72),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: section.color.withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(item.emoji,
                          style: const TextStyle(fontSize: 30)),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          item.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── Learn tab ────────────────────────────────────────────────────────────────

class _LearnTab extends ConsumerWidget {
  const _LearnTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final abcLearned = ref.watch(abcProgressProvider);
    final abcChallenge = ref.watch(abcChallengeProvider);
    final mathChallenge = ref.watch(mathChallengeProvider);
    final puzzleChallenge = ref.watch(puzzleChallengeProvider);
    final top = MediaQuery.of(context).padding.top;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, top + 16, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Learning Journey',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Track your progress across all subjects.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          sliver: SliverToBoxAdapter(
            child: _LearnCard(
              imagePath: 'assets/images/ABC-ICON.png',
              title: 'ABC Adventures',
              color: const Color(0xFF6366F1),
              route: AppRoutes.abc,
              stats: [
                (label: 'Letters Learned', current: abcLearned.length, max: 26),
                (label: 'Spellings Done', current: abcChallenge.length, max: 26),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          sliver: SliverToBoxAdapter(
            child: _LearnCard(
              imagePath: 'assets/images/123-ICON.png',
              title: 'Math Magic',
              color: const Color(0xFFF59E0B),
              route: AppRoutes.math,
              stats: [
                (label: 'Math Stages', current: mathChallenge.length, max: 40),
                (label: 'Puzzles', current: puzzleChallenge.length, max: 24),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          sliver: SliverToBoxAdapter(
            child: _LearnCard(
              imagePath: 'assets/images/art.png',
              title: 'Art Explorers',
              color: const Color(0xFFEC4899),
              route: AppRoutes.art,
              stats: null,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          sliver: SliverToBoxAdapter(
            child: _LearnCard(
              imagePath: 'assets/images/scienceicon.png',
              title: 'Science Stars',
              color: const Color(0xFF10B981),
              route: AppRoutes.science,
              stats: null,
            ),
          ),
        ),
      ],
    );
  }
}

typedef _LearnStat = ({String label, int current, int max});

class _LearnCard extends StatelessWidget {
  const _LearnCard({
    required this.imagePath,
    required this.title,
    required this.color,
    required this.route,
    required this.stats,
  });

  final String imagePath;
  final String title;
  final Color color;
  final String route;
  final List<_LearnStat>? stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.14),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  imagePath,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => context.push(route),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Go →',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (stats != null && stats!.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (final s in stats!)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          s.label,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${s.current} / ${s.max}',
                          style: TextStyle(
                            fontSize: 12,
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: s.max > 0
                            ? (s.current / s.max).clamp(0.0, 1.0)
                            : 0,
                        minHeight: 6,
                        backgroundColor: color.withValues(alpha: 0.12),
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                  ],
                ),
              ),
          ] else ...[
            const SizedBox(height: 10),
            Text(
              'Tap to explore activities!',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Badges tab ────────────────────────────────────────────────────────────────

class _BadgesTab extends ConsumerWidget {
  const _BadgesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final earned = profile.badges;
    final earnedCount =
        badgeRules.where((r) => earned.contains(r.badge.id)).length;
    final top = MediaQuery.of(context).padding.top;

    return CustomScrollView(
      slivers: [
        // ── Header ──────────────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, top + 16, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Badges',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: earnedCount > 0
                        ? Colors.amber.withValues(alpha: 0.15)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: earnedCount > 0
                          ? Colors.amber.withValues(alpha: 0.50)
                          : Colors.grey.shade300,
                    ),
                  ),
                  child: Text(
                    '$earnedCount / ${badgeRules.length} earned',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: earnedCount > 0
                          ? Colors.amber.shade700
                          : Colors.grey.shade500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── 3-column badge grid ──────────────────────────────────────────────
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.82,
            ),
            delegate: SliverChildBuilderDelegate(
              (_, i) {
                final rule = badgeRules[i];
                final isEarned = earned.contains(rule.badge.id);
                return _BadgeGridCell(
                    badge: rule.badge, isEarned: isEarned);
              },
              childCount: badgeRules.length,
            ),
          ),
        ),
      ],
    );
  }
}

class _BadgeGridCell extends StatelessWidget {
  const _BadgeGridCell({required this.badge, required this.isEarned});
  final Badge badge;
  final bool isEarned;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: isEarned
            ? Colors.amber.withValues(alpha: 0.10)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isEarned
              ? Colors.amber.withValues(alpha: 0.50)
              : Colors.grey.shade200,
          width: isEarned ? 1.5 : 1.0,
        ),
        boxShadow: isEarned
            ? [
                BoxShadow(
                  color: Colors.amber.withValues(alpha: 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                )
              ]
            : null,
      ),
      child: Stack(
        children: [
          if (!isEarned)
            Positioned(
              top: 6,
              right: 6,
              child: Icon(Icons.lock_rounded,
                  size: 14, color: Colors.grey.shade400),
            ),
          if (isEarned)
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.amber,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    size: 10, color: Colors.white),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Opacity(
                  opacity: isEarned ? 1.0 : 0.28,
                  child: Text(badge.emoji,
                      style: const TextStyle(fontSize: 32),
                      textAlign: TextAlign.center),
                ),
                const SizedBox(height: 6),
                Text(
                  badge.title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isEarned ? AppTheme.ink : Colors.grey.shade400,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  badge.description,
                  style: TextStyle(
                    fontSize: 9,
                    color: Colors.grey.shade500,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stub tab ────────────────────────────────────────────────────────────────

class _StubTab extends StatelessWidget {
  const _StubTab({required this.emoji, required this.label});

  final String emoji;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          Text(
            label,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Data ────────────────────────────────────────────────────────────────────

// ── Encouragement message dialog ──────────────────────────────────────────────

class _EncouragementDialog extends StatelessWidget {
  const _EncouragementDialog({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3B0764), Color(0xFF6D28D9)],
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: const Color(0xFF7C3AED).withValues(alpha: 0.5), blurRadius: 30)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('💌', style: TextStyle(fontSize: 52)),
            const SizedBox(height: 10),
            const Text(
              'Message from Parent',
              style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, height: 1.4),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF6D28D9),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.check_circle_rounded, size: 18),
              label: const Text('Got it!', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Birthday popup ───────────────────────────────────────────────────────────

class _BirthdayPage extends StatefulWidget {
  const _BirthdayPage({required this.name});
  final String name;

  @override
  State<_BirthdayPage> createState() => _BirthdayPageState();
}

class _BirthdayPageState extends State<_BirthdayPage>
    with TickerProviderStateMixin {
  late AnimationController _confettiCtrl;
  late AnimationController _scaleCtrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _scaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _scaleAnim = CurvedAnimation(parent: _scaleCtrl, curve: Curves.elasticOut);
    _scaleCtrl.forward();
  }

  @override
  void dispose() {
    _confettiCtrl.dispose();
    _scaleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _confettiCtrl,
                builder: (_, __) => CustomPaint(
                  painter: _ConfettiPainter(_confettiCtrl.value),
                ),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: ScaleTransition(
                scale: _scaleAnim,
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFBE185D),
                        Color(0xFFEC4899),
                        Color(0xFFF472B6),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFEC4899).withValues(alpha: 0.55),
                        blurRadius: 32,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🎂',
                          style: TextStyle(fontSize: 64)),
                      const SizedBox(height: 6),
                      const Text(
                        'Happy Birthday!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Wishing you a wonderful day full of fun and learning! 🎉',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 22),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFFBE185D),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 36, vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Yay! 🥳',
                            style: TextStyle(
                                fontWeight: FontWeight.w900, fontSize: 17)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  static const _kColors = [
    Color(0xFFEC4899), Color(0xFFEAB308), Color(0xFF22C55E),
    Color(0xFF3B82F6), Color(0xFFF97316), Color(0xFF8B5CF6),
    Color(0xFFEF4444), Color(0xFF14B8A6),
  ];
  static const _kCount = 50;

  const _ConfettiPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < _kCount; i++) {
      final seed = i * 47 + 13;
      final startX = ((seed * 137) % 1000) / 1000.0;
      final speed = 0.5 + ((seed * 73) % 100) / 200.0;
      final w = 6.0 + (seed % 8).toDouble();
      final h = w * (0.4 + (seed * 3 % 10) / 20.0);
      final colorIdx = seed % _kColors.length;
      final rotOffset = (seed * 29 % 628) / 100.0;

      final p = ((progress * speed) + (seed % 100) / 100.0) % 1.0;
      final x = startX * size.width + math.sin(p * math.pi * 2 + rotOffset) * 25;
      final y = p * (size.height + 30) - 15;
      final angle = p * math.pi * 6 + rotOffset;

      paint.color = _kColors[colorIdx];
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}

// ─────────────────────────────────────────────────────────────────────────────

class _ModuleInfo {
  const _ModuleInfo({
    required this.emoji,
    this.imagePath,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.route,
    this.controlKey,
  });

  final String emoji;
  final String? imagePath;
  final String title;
  final String subtitle;
  final Color color;
  final String? route;
  final String? controlKey; // key used in parent_controls module_controls map
}
