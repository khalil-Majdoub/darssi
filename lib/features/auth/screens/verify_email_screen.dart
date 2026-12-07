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
    debugPrint('[VERIFY_EMAIL] Starting verification...');
    
    try {
      final client = ref.read(supabaseClientProvider);
      
      // Check if we already have a valid session with confirmed email
      final user = client.auth.currentUser;
      
      if (user?.emailConfirmedAt != null) {
        debugPrint('[VERIFY_EMAIL] Email already confirmed');
        setState(() {
          _isVerifying = false;
          _isSuccess = true;
        });
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) context.go('/dashboard');
        return;
      }

      // Check if we have callback parameters in URL
      final uri = Uri.base;
      final hasCode = uri.queryParameters.containsKey('code');
      
      if (hasCode) {
        debugPrint('[VERIFY_EMAIL] Processing callback URL...');
        // The callback was already processed in main.dart
        // Just check if email is now confirmed
        await Future.delayed(const Duration(milliseconds: 500));
        
        final updatedUser = client.auth.currentUser;
        if (updatedUser?.emailConfirmedAt != null) {
          debugPrint('[VERIFY_EMAIL] Email confirmed after callback');
          setState(() {
            _isVerifying = false;
            _isSuccess = true;
          });
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) context.go('/dashboard');
        } else {
          throw Exception('Email verification failed');
        }
      } else {
        debugPrint('[VERIFY_EMAIL] No callback URL, showing instructions');
        setState(() {
          _isVerifying = false;
          _errorMessage = 'Please check your email and click the verification link.';
        });
      }
    } on AuthException catch (e) {
      debugPrint('[VERIFY_EMAIL] Auth error: ${e.message}');
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _errorMessage = _getFriendlyErrorMessage(e.message);
      });
    } catch (e) {
      debugPrint('[VERIFY_EMAIL] Error: $e');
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

    return _buildInstructionsScreen();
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

  Widget _buildInstructionsScreen() {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.mark_email_unread, size: 72, color: AppColors.turquoise),
                const SizedBox(height: 24),
                const Text(
                  'Verify Your Email',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.navy),
                ),
                const SizedBox(height: 12),
                Text(
                  _errorMessage ?? 'Please check your email and click the verification link to continue.',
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