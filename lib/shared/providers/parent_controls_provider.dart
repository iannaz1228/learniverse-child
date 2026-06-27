import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase_bootstrap.dart';
import '../../features/authentication/application/auth_notifier.dart';

class ParentControls {
  const ParentControls({
    this.moduleControls = const {},
    this.encouragementMessage,
  });
  final Map<String, bool> moduleControls;
  final String? encouragementMessage;

  bool isModuleEnabled(String key) => moduleControls[key] ?? true;
}

final parentControlsProvider = FutureProvider<ParentControls>((ref) async {
  final authUser = ref.watch(authStateProvider).asData?.value;
  if (authUser == null) return const ParentControls();

  final client = ref.read(supabaseClientProvider);
  if (client == null) return const ParentControls();

  try {
    final data = await client
        .from('profiles')
        .select('module_controls, encouragement_message')
        .eq('id', authUser.id)
        .maybeSingle();
    if (data == null) return const ParentControls();

    final rawControls = data['module_controls'] as Map<String, dynamic>? ?? {};
    return ParentControls(
      moduleControls: rawControls.map((k, v) => MapEntry(k, v as bool? ?? true)),
      encouragementMessage: data['encouragement_message'] as String?,
    );
  } catch (_) {
    return const ParentControls();
  }
});

