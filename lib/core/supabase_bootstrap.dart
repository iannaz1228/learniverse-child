import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

/// The initialized Supabase client, or `null` when running offline
/// (placeholder config, or network unavailable on first launch).
final supabaseClientProvider = Provider<SupabaseClient?>((ref) => null);

Future<SupabaseClient?> initSupabaseOrNull() async {
  // Skip init when the config is still placeholder
  if (SupabaseConfig.url.contains('YOUR_PROJECT_ID')) {
    debugPrint('Supabase config is placeholder — running in offline-only mode.');
    return null;
  }
  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      // ignore: deprecated_member_use
      anonKey: SupabaseConfig.publishableKey,
    );
    return Supabase.instance.client;
  } catch (e) {
    debugPrint('Supabase init failed, running offline-only: $e');
    return null;
  }
}
