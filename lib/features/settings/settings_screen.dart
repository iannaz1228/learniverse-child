import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:package_info_plus/package_info_plus.dart';

import '../../core/supabase_bootstrap.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/providers/profile_provider.dart';
import '../../features/authentication/data/auth_repository.dart';
import 'settings_notifier.dart';
import 'update_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _picker = ImagePicker();
  DateTime? _selectedBirthday;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _nameCtrl.text = profile.nickname;
    final client = ref.read(supabaseClientProvider);
    _emailCtrl.text = client?.auth.currentUser?.email ?? '';
    // Pre-load saved birthday
    if (profile.birthday.isNotEmpty) {
      final parts = profile.birthday.split('-');
      if (parts.length == 2) {
        final now = DateTime.now();
        _selectedBirthday = DateTime(
          now.year,
          int.tryParse(parts[0]) ?? 1,
          int.tryParse(parts[1]) ?? 1,
        );
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickBirthday(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthday ?? DateTime(now.year - 5, 6, 1),
      firstDate: DateTime(now.year - 18),
      lastDate: now,
      helpText: "Child's Birthday",
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF7C3AED)),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() => _selectedBirthday = picked);
    final mmdd =
        '${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    ref.read(profileProvider.notifier).setBirthday(mmdd);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Birthday saved! 🎂 ($mmdd)'),
        backgroundColor: const Color(0xFF7C3AED),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(settingsProvider);
    final profile = ref.watch(profileProvider);
    final avatar = resolveAvatar(profile);

    ref.listen(settingsProvider, (prev, next) {
      if (next.success != null && prev?.success != next.success) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(next.success!),
          backgroundColor: AppTheme.grass,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
        ref.read(settingsProvider.notifier).clearMessage();
      }
      if (next.error != null && prev?.error != next.error) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(next.error!),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
        ref.read(settingsProvider.notifier).clearMessage();
      }
    });

    return Scaffold(
      backgroundColor: AppTheme.cream,
      appBar: AppBar(
        backgroundColor: AppTheme.purple,
        foregroundColor: Colors.white,
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
        ),
        centerTitle: true,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Avatar / Profile Picture ───────────────────────
                  Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () => _showAvatarOptions(context, profile),
                          child: Stack(
                            children: [
                              Container(
                                width: 96,
                                height: 96,
                                decoration: BoxDecoration(
                                  color: AppTheme.purple.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppTheme.purple, width: 3),
                                ),
                                child: ClipOval(
                                  child: profile.avatarUrl != null
                                      ? Image.network(
                                          profile.avatarUrl!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Center(
                                            child: Text(avatar,
                                                style: const TextStyle(fontSize: 48)),
                                          ),
                                        )
                                      : Center(
                                          child: Text(avatar,
                                              style: const TextStyle(fontSize: 52)),
                                        ),
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: AppTheme.purple,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.camera_alt_rounded,
                                      color: Colors.white, size: 16),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () => _showAvatarOptions(context, profile),
                          child: const Text(
                            'Tap to change picture or avatar',
                            style: TextStyle(
                              color: AppTheme.purple,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Display Name / IGN ─────────────────────────────
                  _SectionCard(
                    title: 'Display Name / IGN',
                    icon: Icons.badge_outlined,
                    color: AppTheme.purple,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Display name',
                            hintText: 'Enter your name or IGN',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          textCapitalization: TextCapitalization.words,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => ref
                              .read(settingsProvider.notifier)
                              .updateDisplayName(_nameCtrl.text),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.purple,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 50),
                          ),
                          child: const Text('Save Name'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Birthday ───────────────────────────────────────
                  _SectionCard(
                    title: "Child's Birthday",
                    icon: Icons.cake_outlined,
                    color: const Color(0xFFEC4899),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          "Let us know your child's birthday so we can celebrate with them! 🎂",
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: () => _pickBirthday(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: const Color(0xFFEC4899)
                                      .withValues(alpha: 0.4)),
                              borderRadius: BorderRadius.circular(12),
                              color: const Color(0xFFEC4899)
                                  .withValues(alpha: 0.05),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.cake_outlined,
                                    color: Color(0xFFEC4899)),
                                const SizedBox(width: 12),
                                Text(
                                  _selectedBirthday != null
                                      ? '${_selectedBirthday!.day} ${_monthName(_selectedBirthday!.month)}'
                                      : 'Tap to set birthday',
                                  style: TextStyle(
                                    color: _selectedBirthday != null
                                        ? Colors.black87
                                        : Colors.grey.shade500,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                                const Spacer(),
                                const Icon(Icons.chevron_right_rounded,
                                    color: Color(0xFFEC4899)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Email ──────────────────────────────────────────
                  _SectionCard(
                    title: 'Email Address',
                    icon: Icons.email_outlined,
                    color: AppTheme.sky,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'New email',
                            hintText: 'Enter new email address',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'A confirmation link will be sent to the new address.',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => ref
                              .read(settingsProvider.notifier)
                              .updateEmail(_emailCtrl.text),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.sky,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 50),
                          ),
                          child: const Text('Update Email'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Password ───────────────────────────────────────
                  _SectionCard(
                    title: 'Change Password',
                    icon: Icons.lock_outline,
                    color: AppTheme.carrot,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PasswordField(
                            controller: _passCtrl, label: 'New password'),
                        const SizedBox(height: 12),
                        _PasswordField(
                            controller: _confirmPassCtrl,
                            label: 'Confirm new password',
                            textInputAction: TextInputAction.done),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () {
                            if (_passCtrl.text != _confirmPassCtrl.text) {
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(const SnackBar(
                                content: Text('Passwords do not match.'),
                                backgroundColor: Colors.red,
                              ));
                              return;
                            }
                            ref
                                .read(settingsProvider.notifier)
                                .updatePassword(_passCtrl.text);
                            _passCtrl.clear();
                            _confirmPassCtrl.clear();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.carrot,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 50),
                          ),
                          child: const Text('Change Password'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Link to Parent ─────────────────────────────────
                  const _LinkToParentCard(),
                  const SizedBox(height: 16),

                  // ── About ──────────────────────────────────────────
                  _SectionCard(
                    title: 'About LearniVerse',
                    icon: Icons.info_outline_rounded,
                    color: const Color(0xFF7C3AED),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'A fun learning adventure for kids ages 3–8! Explore ABC, Math, Puzzles, Art, Music, and Stories. Earn coins, level up, and grow every day!',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.5),
                        ),
                        const SizedBox(height: 12),
                        FutureBuilder<PackageInfo>(
                          future: PackageInfo.fromPlatform(),
                          builder: (_, snap) {
                            final ver = snap.hasData
                                ? 'Version ${snap.data!.version} (Build ${snap.data!.buildNumber})'
                                : 'Loading version…';
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF7C3AED).withValues(alpha: 0.07),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFF7C3AED).withValues(alpha: 0.2)),
                              ),
                              child: Row(children: [
                                Image.asset('assets/images/app-logo.png', width: 28, height: 28,
                                    errorBuilder: (_, __, ___) => const Icon(
                                        Icons.school_rounded, size: 28, color: Color(0xFF7C3AED))),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    const Text('LearniVerse Child',
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800,
                                            color: AppTheme.ink)),
                                    Text(ver, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                                  ]),
                                ),
                                const Text('by IanNaz',
                                    style: TextStyle(fontSize: 11, color: Color(0xFF7C3AED), fontWeight: FontWeight.w700)),
                              ]),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Check for Updates ──────────────────────────────
                  _SectionCard(
                    title: 'Check for Updates',
                    icon: Icons.system_update_rounded,
                    color: const Color(0xFF10B981),
                    child: const _CheckUpdateButton(),
                  ),
                  const SizedBox(height: 32),

                  // ── Sign Out ───────────────────────────────────────
                  OutlinedButton.icon(
                    onPressed: () => _confirmSignOut(context),
                    icon: const Icon(Icons.logout_rounded, color: Colors.red),
                    label: const Text(
                      'Sign Out',
                      style: TextStyle(
                          color: Colors.red, fontWeight: FontWeight.w800),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 56),
                      side: const BorderSide(color: Colors.red, width: 1.5),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  void _showAvatarOptions(BuildContext context, dynamic profile) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Change Profile Picture',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.ink),
            ),
            const SizedBox(height: 16),
            // Photo from camera or gallery
            Row(
              children: [
                _PhotoSourceBtn(
                  icon: Icons.camera_alt_rounded,
                  label: 'Camera',
                  color: AppTheme.sky,
                  onTap: () async {
                    Navigator.of(context).pop();
                    final xFile = await _picker.pickImage(
                        source: ImageSource.camera, imageQuality: 80);
                    if (xFile != null && mounted) {
                      ref
                          .read(settingsProvider.notifier)
                          .uploadProfilePicture(File(xFile.path));
                    }
                  },
                ),
                const SizedBox(width: 12),
                _PhotoSourceBtn(
                  icon: Icons.photo_library_rounded,
                  label: 'Gallery',
                  color: AppTheme.purple,
                  onTap: () async {
                    Navigator.of(context).pop();
                    final xFile = await _picker.pickImage(
                        source: ImageSource.gallery, imageQuality: 80);
                    if (xFile != null && mounted) {
                      ref
                          .read(settingsProvider.notifier)
                          .uploadProfilePicture(File(xFile.path));
                    }
                  },
                ),
                if (profile.avatarUrl != null) ...[
                  const SizedBox(width: 12),
                  _PhotoSourceBtn(
                    icon: Icons.hide_image_outlined,
                    label: 'Remove',
                    color: Colors.red,
                    onTap: () {
                      Navigator.of(context).pop();
                      ref.read(settingsProvider.notifier).updateAvatar(
                            resolveAvatar(profile),
                          );
                      ref.read(profileProvider.notifier).update(
                            profile.copyWith(avatarUrl: null),
                          );
                    },
                  ),
                ],
              ],
            ),
            const Divider(height: 28),
            const Text(
              'Or pick an emoji avatar',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.ink),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: kAnimalAvatars.map((emoji) {
                final isCurrent = resolveAvatar(profile) == emoji && profile.avatarUrl == null;
                return GestureDetector(
                  onTap: () {
                    ref.read(settingsProvider.notifier).updateAvatar(emoji);
                    Navigator.of(context).pop();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? AppTheme.purple.withValues(alpha: 0.2)
                          : AppTheme.purple.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: isCurrent ? AppTheme.purple : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Text(emoji, style: const TextStyle(fontSize: 28)),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _confirmSignOut(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Sign Out?',
            style: TextStyle(fontWeight: FontWeight.w900)),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              ref.read(profileProvider.notifier).reset();
              final repo = ref.read(authRepositoryProvider);
              await repo.signOut();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

String _monthName(int m) => const [
      '', 'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ][m];

// ── Link to Parent card ───────────────────────────────────────────────────────

class _LinkToParentCard extends ConsumerStatefulWidget {
  const _LinkToParentCard();

  @override
  ConsumerState<_LinkToParentCard> createState() => _LinkToParentCardState();
}

class _LinkToParentCardState extends ConsumerState<_LinkToParentCard> {
  String? _code;
  bool _loading = true;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _loadCode();
  }

  Future<void> _loadCode() async {
    final client = ref.read(supabaseClientProvider);
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) {
      setState(() => _loading = false);
      return;
    }
    final rows = await client
        .from('profiles')
        .select('invite_code')
        .eq('id', userId)
        .limit(1);
    final existing = (rows as List).isNotEmpty
        ? rows.first['invite_code'] as String?
        : null;

    if (existing != null && existing.isNotEmpty) {
      setState(() { _code = existing; _loading = false; });
    } else {
      final generated = _generateCode();
      await client
          .from('profiles')
          .update({'invite_code': generated})
          .eq('id', userId);
      setState(() { _code = generated; _loading = false; });
    }
  }

  String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random.secure();
    return List.generate(8, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.link_rounded,
                      color: Color(0xFF10B981), size: 20),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Link to Parent',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Share this code with your parent so they can monitor your learning in the LearniVerse Parent app.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.4),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Center(child: CircularProgressIndicator(strokeWidth: 2))
            else if (_code != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.40)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _visible ? _code! : '• • • • • • • •',
                        style: TextStyle(
                          fontSize: _visible ? 24 : 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: _visible ? 5 : 8,
                          color: const Color(0xFF10B981),
                        ),
                      ),
                    ),
                    // Toggle visibility
                    IconButton(
                      icon: Icon(
                        _visible ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                        color: const Color(0xFF10B981),
                        size: 22,
                      ),
                      onPressed: () => setState(() => _visible = !_visible),
                      tooltip: _visible ? 'Hide code' : 'Show code',
                    ),
                    // Copy button — only available when visible
                    if (_visible)
                      IconButton(
                        icon: Icon(Icons.copy_rounded,
                            color: Colors.grey.shade500, size: 20),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _code!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Invite code copied!'),
                              backgroundColor: const Color(0xFF10B981),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          );
                        },
                        tooltip: 'Copy code',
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

// ── Check update button ────────────────────────────────────────────────────────

class _CheckUpdateButton extends StatefulWidget {
  const _CheckUpdateButton();

  @override
  State<_CheckUpdateButton> createState() => _CheckUpdateButtonState();
}

class _CheckUpdateButtonState extends State<_CheckUpdateButton> {
  bool _checking = false;

  Future<void> _check() async {
    if (_checking) return;
    setState(() => _checking = true);
    final info = await UpdateService.checkForUpdate(app: 'child');
    if (!mounted) return;
    setState(() => _checking = false);

    if (info != null) {
      _showUpdateDialog(info);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("You're up to date! ✓"),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  void _showUpdateDialog(AppUpdateInfo info) {
    showDialog<void>(
      context: context,
      barrierDismissible: !info.isForce,
      builder: (_) => PopScope(
        canPop: !info.isForce,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Row(children: [
            Icon(Icons.system_update_rounded, color: Color(0xFF10B981)),
            SizedBox(width: 10),
            Text('Update Available', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          ]),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Version ${info.versionName} is ready!',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            if (info.releaseNotes.isNotEmpty) ...[
              const SizedBox(height: 10),
              ...info.releaseNotes
                  .split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty)
                  .map((line) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('• ', style: TextStyle(color: Color(0xFF10B981))),
                          Expanded(child: Text(line, style: const TextStyle(fontSize: 13))),
                        ]),
                      )),
            ],
          ]),
          actions: [
            if (!info.isForce)
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Later'),
              ),
            ElevatedButton.icon(
              onPressed: () => UpdateService.openDownload(info.downloadUrl),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Download', style: TextStyle(fontWeight: FontWeight.w800)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (_, snap) => Text(
            snap.hasData
                ? 'Current: ${snap.data!.version} (Build ${snap.data!.buildNumber})'
                : 'Checking version…',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: _checking ? null : _check,
          icon: _checking
              ? const SizedBox(width: 16, height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.system_update_rounded),
          label: Text(_checking ? 'Checking…' : 'Check for Updates'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ],
    );
  }
}

// ── Helpers ────────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    this.textInputAction = TextInputAction.next,
  });

  final TextEditingController controller;
  final String label;
  final TextInputAction textInputAction;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: _obscure,
      textInputAction: widget.textInputAction,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}

class _PhotoSourceBtn extends StatelessWidget {
  const _PhotoSourceBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
