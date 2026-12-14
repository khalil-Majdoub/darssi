import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:darssi/core/providers/auth_provider.dart';
import 'package:darssi/features/auth/screens/splash_screen.dart';
import 'package:darssi/features/auth/screens/welcome_screen.dart';
import 'package:darssi/features/auth/screens/login_screen.dart';
import 'package:darssi/features/auth/screens/signup_screen.dart';
import 'package:darssi/features/auth/screens/forgot_password_screen.dart';
import 'package:darssi/features/auth/screens/reset_password_screen.dart';
import 'package:darssi/features/auth/screens/verify_email_screen.dart';
import 'package:darssi/features/dashboard/screens/dashboard_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final authStream = Supabase.instance.client.auth.onAuthStateChange.map((event) => event.session);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: GoRouterRefreshStream(authStream),
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/welcome', builder: (context, state) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (context, state) => const SignupScreen()),
      GoRoute(path: '/forgot-password', builder: (context, state) => const ForgotPasswordScreen()),
      GoRoute(path: '/reset-password', builder: (context, state) => const ResetPasswordScreen()),
      GoRoute(path: '/verify-email', builder: (context, state) => const VerifyEmailScreen()),
      GoRoute(path: '/dashboard', builder: (context, state) => const DashboardScreen()),
    ],
        redirect: (context, state) {
      final currentState = authState;

      // 1. Handle errors, but DO NOT redirect away from reset-password or verify-email
      if (currentState is AsyncError) {
        debugPrint('[ROUTER] AuthError detected: ${currentState.error}');
        if (state.matchedLocation == '/reset-password' || state.matchedLocation == '/verify-email') {
          return null; // Let the screen handle the error state gracefully
        }
        return state.matchedLocation == '/login' ? null : '/login?error=auth_failed';
      }

      final isLoading = currentState is AsyncLoading;
      final session = currentState.value?.session;
      final user = session?.user;
      final isEmailConfirmed = user?.emailConfirmedAt != null;
      final authEvent = currentState.value?.event;

      // 2. Handle password recovery event
      if (authEvent == AuthChangeEvent.passwordRecovery && state.matchedLocation != '/reset-password') {
        return '/reset-password';
      }

      // 3. Stay on splash while legitimately loading
      if (isLoading) {
        return state.matchedLocation == '/splash' ? null : '/splash';
      }

      final isLoggedIn = session != null;
      final isAuthRoute = state.matchedLocation == '/login' || 
                          state.matchedLocation == '/signup' || 
                          state.matchedLocation == '/welcome' || 
                          state.matchedLocation == '/forgot-password';

      // 4. Protect reset/verify screens from being redirected away
      if (state.matchedLocation == '/reset-password' || state.matchedLocation == '/verify-email') {
        return null;
      }

      // 5. Resolve splash screen
      if (state.matchedLocation == '/splash') {
        if (isLoggedIn && isEmailConfirmed) return '/dashboard';
        if (isLoggedIn && !isEmailConfirmed) return '/verify-email';
        return '/welcome';
      }

      // 6. Protect dashboard
      if (!isLoggedIn && state.matchedLocation == '/dashboard') {
        return '/welcome';
      }

      // 7. Redirect verified users away from auth screens
      if (isLoggedIn && isEmailConfirmed && isAuthRoute) {
        return '/dashboard';
      }

      return null;
    },
  );
});

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    stream.listen((_) => notifyListeners());
  }
}