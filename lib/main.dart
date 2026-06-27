import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app.dart';
import 'core/supabase_bootstrap.dart';
import 'shared/services/local_store.dart';
import 'shared/services/sync_engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait-only for phones; both orientations allowed on tablets
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Offline-first: local storage must be ready before the first frame
  await LocalStore.init();

  // Supabase is optional at startup — fully functional offline when unavailable
  final supabase = await initSupabaseOrNull();

  final container = ProviderContainer(
    overrides: [supabaseClientProvider.overrideWithValue(supabase)],
  );

  // Drain offline write queue whenever connectivity returns
  container.read(syncEngineProvider).start();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const LearniVerseChildApp(),
    ),
  );
}
