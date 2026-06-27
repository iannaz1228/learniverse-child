import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_bootstrap.dart';
import '../../shared/domain/reward_models.dart';
import '../../shared/providers/profile_provider.dart';

class SettingsState {
  const SettingsState({
    this.isLoading = false,
    this.error,
    this.success,
  });

  final bool isLoading;
  final String? error;
  final String? success;

  SettingsState copyWith({bool? isLoading, String? error, String? success}) =>
      SettingsState(
        isLoading: isLoading ?? this.isLoading,
        error: error,
        success: success,
      );
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, SettingsState>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<SettingsState> {
  @override
  SettingsState build() => const SettingsState();

  /// Updates the child's display name / IGN locally and persists to Supabase
  /// so it loads correctly on any new device or after reinstall.
  Future<void> updateDisplayName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      state = const SettingsState(error: 'Name cannot be empty.');
      return;
    }
    final profile = ref.read(profileProvider);
    ref.read(profileProvider.notifier).update(
          profile.copyWith(nickname: trimmed),
        );
    state = const SettingsState(success: 'Display name updated!');
    // Best-effort sync so the IGN survives new devices / reinstalls
    final client = ref.read(supabaseClientProvider);
    final userId = client?.auth.currentUser?.id;
    if (client != null && userId != null) {
      try {
        await client
            .from('profiles')
            .update({'nickname': trimmed})
            .eq('id', userId);
      } catch (_) {}
    }
  }

  /// Updates the avatar emoji, clears any photo URL, and syncs to Supabase.
  void updateAvatar(String emoji) {
    final profile = ref.read(profileProvider);
    ref.read(profileProvider.notifier).update(
          profile.copyWith(avatarId: emoji, avatarUrl: null),
        );
    state = const SettingsState(success: 'Avatar updated!');
    // Sync emoji to Supabase so the parent app can see it
    final client = ref.read(supabaseClientProvider);
    final userId = client?.auth.currentUser?.id;
    if (client != null && userId != null) {
      client
          .from('profiles')
          .update({'avatar_id': emoji, 'avatar_url': null})
          .eq('id', userId)
          .then((_) {}, onError: (_) {});
    }
  }

  /// Sends an email-change request to Supabase. User must confirm via the link.
  Future<void> updateEmail(String email) async {
    final trimmed = email.trim();
    if (!trimmed.contains('@')) {
      state = const SettingsState(error: 'Enter a valid email address.');
      return;
    }
    state = const SettingsState(isLoading: true);
    final client = ref.read(supabaseClientProvider);
    if (client == null) {
      state = const SettingsState(error: 'No connection. Try again when online.');
      return;
    }
    try {
      await client.auth.updateUser(UserAttributes(email: trimmed));
      state = const SettingsState(
          success: 'Confirmation sent! Check your new email inbox.');
    } on AuthException catch (e) {
      state = SettingsState(error: e.message);
    } catch (_) {
      state = const SettingsState(error: 'Something went wrong. Try again.');
    }
  }

  /// Changes the password directly.
  Future<void> updatePassword(String password) async {
    if (password.length < 6) {
      state = const SettingsState(error: 'Password must be at least 6 characters.');
      return;
    }
    state = const SettingsState(isLoading: true);
    final client = ref.read(supabaseClientProvider);
    if (client == null) {
      state = const SettingsState(error: 'No connection. Try again when online.');
      return;
    }
    try {
      await client.auth.updateUser(UserAttributes(password: password));
      state = const SettingsState(success: 'Password updated successfully!');
    } on AuthException catch (e) {
      state = SettingsState(error: e.message);
    } catch (_) {
      state = const SettingsState(error: 'Something went wrong. Try again.');
    }
  }

  /// Uploads an image file to Supabase Storage `avatars/{uid}/profile.jpg`
  /// and saves the public URL to the local profile + Supabase profiles table.
  Future<void> uploadProfilePicture(File imageFile) async {
    state = const SettingsState(isLoading: true);
    final client = ref.read(supabaseClientProvider);
    if (client == null) {
      state = const SettingsState(error: 'No connection. Try again when online.');
      return;
    }
    final userId = client.auth.currentUser?.id;
    if (userId == null) {
      state = const SettingsState(error: 'Not signed in.');
      return;
    }
    try {
      final bytes = await imageFile.readAsBytes();
      final path = '$userId/profile.jpg';
      await client.storage.from('avatars').uploadBinary(
        path,
        bytes,
        fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
      );
      final baseUrl = client.storage.from('avatars').getPublicUrl(path);
      // Cache-bust so the image refreshes immediately after upload
      final urlWithBust = '$baseUrl?t=${DateTime.now().millisecondsSinceEpoch}';
      // Persist URL locally
      final profile = ref.read(profileProvider);
      ref.read(profileProvider.notifier).update(
            profile.copyWith(avatarUrl: urlWithBust),
          );
      // Sync to Supabase profiles table (best-effort)
      await client
          .from('profiles')
          .update({'avatar_url': baseUrl})
          .eq('id', userId);
      state = const SettingsState(success: 'Profile picture updated!');
    } catch (e) {
      state = SettingsState(error: 'Upload failed. Please try again.');
    }
  }

  void clearMessage() => state = const SettingsState();
}

// ── Avatar options ─────────────────────────────────────────────────────────

const List<String> kAnimalAvatars = [
  '🦊', '🐯', '🦁', '🐻', '🐼', '🦄', '🐸', '🐨',
  '🦋', '🐙', '🦅', '🐧', '🐬', '🦒', '🐘', '🐺',
  '🦝', '🐰', '🐱', '🐶', '🐮', '🐷', '🦔', '🦦',
];

/// Returns the emoji to show. Falls back to a stable random animal if not set.
String resolveAvatar(ChildProfile profile) {
  final id = profile.avatarId;
  if (id.runes.length <= 2 && id.isNotEmpty) return id;
  // Legacy string IDs like 'fox_01' → pick deterministically from nickname hash
  final idx = profile.nickname.hashCode.abs() % kAnimalAvatars.length;
  return kAnimalAvatars[idx];
}
