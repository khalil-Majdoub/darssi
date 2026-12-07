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
  final session = authState.value?.session;
  final user = session?.user;
  final isEmailConfirmed = user?.emailConfirmedAt != null;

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
      final isLoading = authState is AsyncLoading;
      final currentPath = state.matchedLocation;

      // 1. Stay on splash while loading
      if (isLoading) {
        return currentPath == '/splash' ? null : '/splash';
      }

      // 2. Handle password recovery callback
      if (authState.value?.event == AuthChangeEvent.passwordRecovery) {
        return currentPath == '/reset-password' ? null : '/reset-password';
      }

      // 3. Handle email verification callback
      if (authState.value?.event == AuthChangeEvent.signedIn && 
          currentPath.contains('type=signup')) {
        return currentPath == '/verify-email' ? null : '/verify-email';
      }

      final isLoggedIn = session != null;
      final isAuthRoute = currentPath == '/login' ||
          currentPath == '/signup' ||
          currentPath == '/welcome' ||
          currentPath == '/forgot-password' ||
          currentPath == '/reset-password' ||
          currentPath == '/verify-email';

      // 4. If loading is done and we are still on splash, route to the correct starting point
      if (currentPath == '/splash') {
        if (isLoggedIn && isEmailConfirmed) {
          return '/dashboard';
        } else if (isLoggedIn && !isEmailConfirmed) {
          return '/verify-email';
        } else {
          return '/welcome';
        }
      }

      // 5. Don't redirect away from password reset or verification screens
      if (currentPath == '/reset-password' || currentPath == '/verify-email') {
        return null;
      }

      // 6. If not logged in and trying to access a protected route, go to welcome
      if (!isLoggedIn && !isAuthRoute) {
        return '/welcome';
      }

      // 7. If logged in but email not confirmed, redirect to verify
      if (isLoggedIn && !isEmailConfirmed && currentPath == '/dashboard') {
        return '/verify-email';
      }

      // 8. If logged in and verified, redirect to dashboard from auth routes
      if (isLoggedIn && isEmailConfirmed && isAuthRoute && 
          currentPath != '/forgot-password' && currentPath != '/reset-password') {
        return '/dashboard';
      }

      // 9. No redirect needed
      return null;
    },
  );
});

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    stream.listen((_) => notifyListeners());
  }
}