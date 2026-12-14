import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:darssi/main.dart';
import 'package:darssi/features/auth/screens/splash_screen.dart';
import 'package:darssi/features/auth/screens/welcome_screen.dart';
import 'package:darssi/features/dashboard/screens/dashboard_screen.dart';
import 'package:darssi/core/providers/auth_provider.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    
    await Supabase.initialize(
      url: 'https://dummy.supabase.co',
      publishableKey: 'dummy-anon-key',
    );
  });

  tearDownAll(() async {
    await Supabase.instance.client.dispose();
  });

  testWidgets('DarssiApp displays SplashScreen while auth is loading', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => const Stream.empty()),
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
          authStateProvider.overrideWith((ref) => Stream.value(
            AuthState(AuthChangeEvent.signedOut, null),
          )),
        ],
        child: const DarssiApp(),
      ),
    );
    
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('Darssi'), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('DarssiApp redirects to Dashboard when logged in', (WidgetTester tester) async {
    final mockSession = Session(
      accessToken: 'mock-token',
      refreshToken: 'mock-refresh',
      user: User(
        id: 'mock-user-id',
        aud: 'authenticated',
        role: 'authenticated',
        email: 'test@example.com',
        emailConfirmedAt: DateTime.now().toIso8601String(),
        createdAt: DateTime.now().toIso8601String(),
        updatedAt: DateTime.now().toIso8601String(),
        appMetadata: {},
        userMetadata: {},
      ),
      tokenType: 'bearer',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(
            AuthState(AuthChangeEvent.signedIn, mockSession),
          )),
        ],
        child: const DarssiApp(),
      ),
    );
    
    await tester.pumpAndSettle();

    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsNothing);
  });

  testWidgets('Signed-out users cannot access dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(
            AuthState(AuthChangeEvent.signedOut, null),
          )),
        ],
        child: const DarssiApp(),
      ),
    );
    
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(DashboardScreen), findsNothing);
  });
}