import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:darssi/core/theme/app_theme.dart';
import 'package:darssi/core/router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  _log('APP_START', 'Darssi application starting...');

  try {
    await dotenv.load(fileName: ".env");
    _log('DOTENV_LOADED', 'Environment variables loaded');
  } catch (e) {
    _log('DOTENV_WARNING', 'Dotenv load warning: $e');
  }

  _log('SUPABASE_INIT_START', 'Initializing Supabase...');
  
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? 'https://dummy.supabase.co',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? 'dummy-anon-key',
  );

  _log('SUPABASE_INIT_COMPLETE', 'Supabase initialized successfully');

  // CRITICAL: Correct PKCE callback detection
  final currentUri = Uri.base;
  final hasCode = currentUri.queryParameters.containsKey('code');
  final hasError = currentUri.queryParameters.containsKey('error');
  
  _log('URL_CHECK', 'Path: ${currentUri.path}, HasCode: $hasCode, HasError: $hasError');

  if (hasCode) {
    _log('CALLBACK_DETECTED', 'PKCE authorization code detected. Supabase SDK will attempt to exchange it automatically.');
    // Note: supabase_flutter automatically attempts to exchange the code on web startup.
    // We do NOT manually call getSessionFromUrl here to avoid double-exchange errors.
  } else if (hasError) {
    _log('CALLBACK_ERROR', 'Auth error detected in URL: ${currentUri.queryParameters['error']}');
  } else {
    _log('NO_CALLBACK', 'Normal startup, no auth parameters in URL.');
  }

  runApp(const ProviderScope(child: DarssiApp()));
}

void _log(String event, String message) {
  assert(() {
    debugPrint('[DARSSI_AUTH] $event: $message');
    return true;
  }());
}

class DarssiApp extends ConsumerWidget {
  const DarssiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Darssi',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}