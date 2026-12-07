import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:darssi/main.dart';
import 'package:darssi/features/auth/screens/splash_screen.dart';
import 'package:darssi/features/auth/screens/welcome_screen.dart';
import 'package:darssi/core/providers/auth_provider.dart';

void main() {
  setUpAll(() async {
    await Supabase.initialize(
      url: 'https://dummy.supabase.co',
      anonKey: 'dummy-anon-key',
    );
  });

  testWidgets('DarssiApp displays SplashScreen while auth is loading', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.fromFuture(Future.delayed(const Duration(seconds: 2)))),
        ],
        child: const DarssiApp(),
      ),
    );

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('DarssiApp redirects to WelcomeScreen when not logged in', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // FIX: Provide a valid AuthState stream representing a signed-out user
          authStateProvider.overrideWith((ref) => Stream.value(const AuthState(AuthChangeEvent.signedOut, null))),
        ],
        child: const DarssiApp(),
      ),
    );
    
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('Darssi'), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });
}