import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_bootstrap.dart';
import '../domain/auth_failure.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return AuthRepository(client);
});

/// Wraps Supabase Auth and converts exceptions into typed [AuthFailure]s.
class AuthRepository {
  const AuthRepository(this._client);

  final SupabaseClient? _client;

  /// Returns null user when running offline (no Supabase client).
  Stream<User?> get authStateChanges {
    if (_client == null) return const Stream.empty();
    return _client.auth.onAuthStateChange.map((event) => event.session?.user);
  }

  User? get currentUser => _client?.auth.currentUser;

  Future<(User?, AuthFailure?)> signIn({
    required String email,
    required String password,
  }) async {
    if (_client == null) return (null, const NetworkError());
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return (response.user, null);
    } on AuthException catch (e) {
      return (null, _mapError(e));
    } catch (_) {
      return (null, const UnknownError());
    }
  }

  Future<(User?, AuthFailure?)> register({
    required String email,
    required String password,
  }) async {
    if (_client == null) return (null, const NetworkError());
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      return (response.user, null);
    } on AuthException catch (e) {
      return (null, _mapError(e));
    } catch (_) {
      return (null, const UnknownError());
    }
  }

  Future<AuthFailure?> sendPasswordReset({required String email}) async {
    if (_client == null) return const NetworkError();
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
      return null;
    } on AuthException catch (e) {
      return _mapError(e);
    } catch (_) {
      return const UnknownError();
    }
  }

  Future<void> signOut() async => _client?.auth.signOut();

  AuthFailure _mapError(AuthException e) {
    final msg = e.message.toLowerCase();
    // Supabase sometimes returns raw JSON — extract the human message
    if (msg.contains('database error') || msg.contains('unexpected_failure')) {
      return const UnknownError('Account setup failed. Please try again in a moment.');
    }
    if (msg.contains('invalid') && msg.contains('credential')) {
      return const WrongPassword();
    }
    if (msg.contains('user not found') || msg.contains('no user')) {
      return const UserNotFound();
    }
    if (msg.contains('already registered') || msg.contains('already in use')) {
      return const EmailAlreadyInUse();
    }
    if (msg.contains('password') && (msg.contains('6') || msg.contains('short'))) {
      return const WeakPassword();
    }
    if (msg.contains('rate limit') || msg.contains('too many')) {
      return const TooManyRequests();
    }
    if (msg.contains('network') || msg.contains('connection')) {
      return const NetworkError();
    }
    if (msg.contains('email') && msg.contains('confirm')) {
      return const UnknownError('Check your email inbox and confirm your address to continue.');
    }
    // Strip raw JSON if it slips through
    final clean = e.message.replaceAll(RegExp(r'\{.*?\}'), '').trim();
    return UnknownError(clean.isEmpty ? 'Something went wrong. Please try again.' : clean);
  }
}
