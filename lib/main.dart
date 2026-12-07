import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:darssi/core/theme/app_theme.dart';
import 'package:darssi/core/router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("Dotenv load warning: $e");
  }

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? 'https://dummy.supabase.co',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? 'dummy-anon-key',
  );

  runApp(const ProviderScope(child: DarssiApp()));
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