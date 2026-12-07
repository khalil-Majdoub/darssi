import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:darssi/core/theme/app_colors.dart';
import 'package:darssi/core/providers/auth_provider.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = true; // Start with loading
  bool _isReady = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _checkRecoverySession();
  }

  Future<void> _checkRecoverySession() async {
    debugPrint('[RESET_PASSWORD] Checking recovery session...');
    
    try {
      final client = ref.read(supabaseClientProvider);
      
      // Check if we have a recovery session
      final session = client.auth.currentSession;
      final user = client.auth.currentUser;
      
      debugPrint('[RESET_PASSWORD] Session exists: ${session != null}, User exists: ${user != null}');
      
      if (session != null && user != null) {
        debugPrint('[RESET_PASSWORD] Recovery session is valid, showing form');
        setState(() {
          _isLoading = false;
          _isReady = true;
        });
      } else {
        debugPrint('[RESET_PASSWORD] No recovery session, showing error');
        setState(() {
          _isLoading = false;
          _isReady = false;
          _errorMessage = 'Invalid or expired recovery link. Please request a new password reset.';
        });
      }
    } catch (e) {
      debugPrint('[RESET_PASSWORD] Error checking session: $e');
      setState(() {
        _isLoading = false;
        _isReady = false;
        _errorMessage = 'Failed to validate recovery link. Please try again.';
      });
    }
  }

  Future<void> _updatePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    debugPrint('[RESET_PASSWORD] Starting password update...');

    try {
      final client = ref.read(supabaseClientProvider);
      
      await client.auth.updateUser(
        UserAttributes(password: _passwordController.text),
      );

      debugPrint('[RESET_PASSWORD] Password updated successfully');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _isSuccess = true;
      });

      // Sign out after successful password update
      await Future.delayed(const Duration(seconds: 2));
      await client.auth.signOut();
      
      debugPrint('[RESET_PASSWORD] Signed out, redirecting to login');
      
      if (mounted) {
        context.go('/login');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password updated successfully. Please log in with your new password.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } on AuthException catch (e) {
      debugPrint('[RESET_PASSWORD] Auth error: ${e.message}');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _getFriendlyErrorMessage(e.message);
      });
    } catch (e) {
      debugPrint('[RESET_PASSWORD] Unexpected error: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'An unexpected error occurred. Please try again.';
      });
    }
  }

  String _getFriendlyErrorMessage(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('password') && lower.contains('weak')) {
      return 'Password is too weak. Please use at least 6 characters.';
    }
    if (lower.contains('token') || lower.contains('expired')) {
      return 'This reset link has expired. Please request a new one.';
    }
    return message;
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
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
                  'Validating recovery link...',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.navy),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_isSuccess) {
      return _buildSuccessScreen();
    }

    if (!_isReady) {
      return _buildErrorScreen();
    }

    return _buildFormScreen();
  }

  Widget _buildFormScreen() {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.lightBg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.navy),
          onPressed: () => context.go('/login'),
        ),
        title: const Text('Reset Password', style: TextStyle(color: AppColors.navy)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 24),
                const Center(
                  child: Icon(Icons.lock_reset, size: 72, color: AppColors.turquoise),
                ),
                const SizedBox(height: 32),
                const Text(
                  'Create new password',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.navy),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter your new password below',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 32),

                if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.error),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: AppColors.error, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),

                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    hintText: 'Enter your new password',
                    filled: true,
                    fillColor: AppColors.white,
                    prefixIcon: const Icon(Icons.lock_outlined, color: AppColors.textMuted),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: AppColors.textMuted,
                      ),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Password is required';
                    if (v.length < 6) return 'Password must be at least 6 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    hintText: 'Confirm your new password',
                    filled: true,
                    fillColor: AppColors.white,
                    prefixIcon: const Icon(Icons.lock_outlined, color: AppColors.textMuted),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: AppColors.textMuted,
                      ),
                      onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Please confirm your password';
                    if (v != _passwordController.text) return 'Passwords do not match';
                    return null;
                  },
                ),
                const SizedBox(height: 32),

                ElevatedButton(
                  onPressed: _isLoading ? null : _updatePassword,
                  child: _isLoading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white))
                      : const Text('Update Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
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
                  'Password Updated!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.navy),
                ),
                const SizedBox(height: 12),
                Text(
                  'Redirecting to login...',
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
                  'Invalid Recovery Link',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.navy),
                ),
                const SizedBox(height: 12),
                Text(
                  _errorMessage ?? 'This link is invalid or has expired.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () => context.go('/forgot-password'),
                  child: const Text('Request New Reset Link'),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => context.go('/login'),
                  child: const Text('Back to Login', style: TextStyle(color: AppColors.textSecondary)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}