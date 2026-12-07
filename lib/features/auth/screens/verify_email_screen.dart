import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:darssi/core/theme/app_colors.dart';
import 'package:darssi/core/providers/auth_provider.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  bool _isVerifying = true;
  String? _errorMessage;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _verifyEmail();
  }

  Future<void> _verifyEmail() async {
    try {
      final client = ref.read(supabaseClientProvider);
      
      // Process the verification token from URL
      await client.auth.getSessionFromUrl(Uri.base);

      if (!mounted) return;

      // Check if email is actually confirmed
      final user = client.auth.currentUser;
      if (user?.emailConfirmedAt != null) {
        setState(() {
          _isVerifying = false;
          _isSuccess = true;
        });

        // Navigate to dashboard after verification
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          context.go('/dashboard');
        }
      } else {
        throw Exception('Email verification failed. Please try again.');
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _errorMessage = _getFriendlyErrorMessage(e.message);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _errorMessage = 'Verification failed. This link may have expired or already been used.';
      });
    }
  }

  String _getFriendlyErrorMessage(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('token') || lower.contains('expired')) {
      return 'This verification link has expired. Please request a new one.';
    }
    if (lower.contains('already confirmed')) {
      return 'This email has already been verified. Please log in.';
    }
    return message;
  }

  @override
  Widget build(BuildContext context) {
    if (_isVerifying) {
      return _buildLoadingScreen();
    }

    if (_isSuccess) {
      return _buildSuccessScreen();
    }

    return _buildErrorScreen();
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: AppColors.turquoise),
              const SizedBox(height: 24),
              const Text(
                'Verifying your email...',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.navy),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessScreen() {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle, size: 72, color: AppColors.success),
                const SizedBox(height: 24),
                const Text(
                  'Email Verified!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.navy),
                ),
                const SizedBox(height: 12),
                Text(
                  'Redirecting to your dashboard...',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 72, color: AppColors.error),
                const SizedBox(height: 24),
                const Text(
                  'Verification Failed',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.navy),
                ),
                const SizedBox(height: 12),
                Text(
                  _errorMessage ?? 'An error occurred',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () => context.go('/login'),
                  child: const Text('Go to Login'),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => context.go('/signup'),
                  child: const Text('Create New Account', style: TextStyle(color: AppColors.turquoise)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}