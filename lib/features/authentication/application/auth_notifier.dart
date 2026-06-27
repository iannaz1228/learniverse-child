import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_bootstrap.dart';
import '../../../shared/providers/profile_provider.dart';
import '../data/auth_repository.dart';
import '../domain/auth_failure.dart';

/// Watches Supabase auth state — used by the router for redirect logic.
final authStateProvider = StreamProvider<User?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.authStateChanges;
});

// ── Login ──────────────────────────────────────────────────────────────────

class LoginState {
  const LoginState({
    this.isLoading = false,
    this.failure,
    this.success = false,
  });

  final bool isLoading;
  final AuthFailure? failure;
  final bool success;

  LoginState copyWith({bool? isLoading, AuthFailure? failure, bool? success}) =>
      LoginState(
        isLoading: isLoading ?? this.isLoading,
        failure: failure,
        success: success ?? this.success,
      );
}

final loginProvider =
    NotifierProvider<LoginNotifier, LoginState>(LoginNotifier.new);

class LoginNotifier extends Notifier<LoginState> {
  @override
  LoginState build() => const LoginState();

  Future<void> signIn({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, failure: null);
    final repo = ref.read(authRepositoryProvider);
    final (user, failure) = await repo.signIn(email: email, password: password);
    if (failure != null) {
      state = LoginState(failure: failure);
    } else if (user != null) {
      // Clear any stale data from a previous session, then sync the new user's avatar
      final client = ref.read(supabaseClientProvider);
      ref.read(profileProvider.notifier).reset();
      if (client != null) {
        await ref.read(profileProvider.notifier).syncFromSupabase(client, user.id);
      }
      // Push all accumulated Hive progress to Supabase so parent sees it immediately
      ref.read(profileProvider.notifier).pushAllToSupabase();
      state = LoginState(success: true);
    }
  }

  void clearError() => state = state.copyWith(failure: null);
}

// ── Register ───────────────────────────────────────────────────────────────

class RegisterState {
  const RegisterState({
    this.isLoading = false,
    this.failure,
    this.success = false,
  });

  final bool isLoading;
  final AuthFailure? failure;
  final bool success;

  RegisterState copyWith({bool? isLoading, AuthFailure? failure, bool? success}) =>
      RegisterState(
        isLoading: isLoading ?? this.isLoading,
        failure: failure,
        success: success ?? this.success,
      );
}

final registerProvider =
    NotifierProvider<RegisterNotifier, RegisterState>(RegisterNotifier.new);

class RegisterNotifier extends Notifier<RegisterState> {
  @override
  RegisterState build() => const RegisterState();

  Future<void> register({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, failure: null);
    final repo = ref.read(authRepositoryProvider);
    final (user, failure) = await repo.register(email: email, password: password);
    if (failure != null) {
      state = RegisterState(failure: failure);
    } else if (user != null) {
      state = RegisterState(success: true);
    }
  }

  void clearError() => state = state.copyWith(failure: null);
}

// ── Forgot Password ────────────────────────────────────────────────────────

class ForgotPasswordState {
  const ForgotPasswordState({
    this.isLoading = false,
    this.failure,
    this.emailSent = false,
  });

  final bool isLoading;
  final AuthFailure? failure;
  final bool emailSent;

  ForgotPasswordState copyWith({
    bool? isLoading,
    AuthFailure? failure,
    bool? emailSent,
  }) => ForgotPasswordState(
        isLoading: isLoading ?? this.isLoading,
        failure: failure,
        emailSent: emailSent ?? this.emailSent,
      );
}

final forgotPasswordProvider =
    NotifierProvider<ForgotPasswordNotifier, ForgotPasswordState>(
        ForgotPasswordNotifier.new);

class ForgotPasswordNotifier extends Notifier<ForgotPasswordState> {
  @override
  ForgotPasswordState build() => const ForgotPasswordState();

  Future<void> sendReset({required String email}) async {
    state = state.copyWith(isLoading: true, failure: null);
    final repo = ref.read(authRepositoryProvider);
    final failure = await repo.sendPasswordReset(email: email);
    if (failure != null) {
      state = ForgotPasswordState(failure: failure);
    } else {
      state = ForgotPasswordState(emailSent: true);
    }
  }
}
