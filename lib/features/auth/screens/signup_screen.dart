import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:darssi/core/theme/app_colors.dart';
import 'package:darssi/core/providers/auth_provider.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sectionController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _awaitingEmailVerification = false;
  bool _isResending = false;
  String? _resendMessage;
  Color _resendMessageColor = AppColors.textSecondary;

  Future<void> _signup() async {
    // CRITICAL: Prevent duplicate submissions
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final client = ref.read(supabaseClientProvider);
      final redirectTo = '${Uri.base.origin}/#/verify-email';
      
      final response = await client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        emailRedirectTo: redirectTo,
        data: {
          'full_name': _nameController.text.trim(),
          'section': _sectionController.text.trim(),
        },
      );

      if (!mounted) return;

      if (response.session == null && response.user != null) {
        setState(() {
          _awaitingEmailVerification = true;
          _isLoading = false;
        });
      } else if (response.session != null) {
        context.go('/dashboard');
      } else {
        setState(() => _isLoading = false);
        _showError('Signup succeeded but no session was created. Please try again.');
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      
      // CRITICAL FIX: Handle 429 rate limit specifically
      if (e.statusCode == 429 || 
          e.message.toLowerCase().contains('rate limit') ||
          e.message.toLowerCase().contains('too many requests')) {
        _showRateLimitError();
      } else {
        _showError(_friendlyAuthError(e.message));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError('An unexpected error occurred. Please try again.');
    }
  }

  // NEW: Display rate limit error with clear explanation
  void _showRateLimitError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Email sending limit reached. Please wait a few minutes and try again.',
          style: TextStyle(fontSize: 14),
        ),
        backgroundColor: AppColors.error,
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _resendVerification() async {
    if (_isResending) return;
    setState(() {
      _isResending = true;
      _resendMessage = null;
    });

    try {
      final client = ref.read(supabaseClientProvider);
      await client.auth.resend(
        type: OtpType.signup,
        email: _emailController.text.trim(),
      );

      if (!mounted) return;
      setState(() {
        _isResending = false;
        _resendMessage = 'Verification email sent! Check your inbox (and spam folder).';
        _resendMessageColor = AppColors.success;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isResending = false;
        // Handle rate limit on resend as well
        if (e.statusCode == 429 || 
            e.message.toLowerCase().contains('rate limit') ||
            e.message.toLowerCase().contains('too many')) {
          _resendMessage = 'Email sending limit reached. Please wait a few minutes before trying again.';
        } else {
          _resendMessage = _friendlyAuthError(e.message);
        }
        _resendMessageColor = AppColors.error;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _resendMessage = 'Could not resend email. Please try again.';
        _resendMessageColor = AppColors.error;
      });
    }
  }

  String _friendlyAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('user already registered') || lower.contains('already registered')) {
      return 'This email is already registered. Please log in instead.';
    }
    if (lower.contains('invalid login credentials')) {
      return 'Invalid email or password.';
    }
    if (lower.contains('password')) {
      return 'Password must be at least 6 characters.';
    }
    return message;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sectionController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_awaitingEmailVerification) {
      return _buildVerificationPendingScreen();
    }

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.lightBg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.navy),
          onPressed: () => context.go('/welcome'),
        ),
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
                Center(
                  child: Image.asset(
                    'assets/images/darssi_logo.png',
                    width: 80,
                    height: 80,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppColors.navy,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.school_rounded, size: 40, color: AppColors.turquoise),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                const Text(
                  'Create account',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.navy),
                ),
                const SizedBox(height: 8),
                Text(
                  'Start your smart learning journey',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 32),

                _buildInput('Full Name', 'Enter your full name', _nameController, Icons.person_outlined,
                    (v) => v == null || v.isEmpty ? 'Required' : null),
                const SizedBox(height: 16),
                _buildInput('Section / Class', 'e.g., 3e Info/IoT', _sectionController, Icons.class_outlined,
                    (v) => v == null || v.isEmpty ? 'Required' : null),
                const SizedBox(height: 16),
                _buildInput('Email', 'Enter your email', _emailController, Icons.email_outlined,
                    (v) => (v == null || v.isEmpty) ? 'Required' : (!v.contains('@') ? 'Invalid' : null),
                    TextInputType.emailAddress),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Create a password',
                    filled: true,
                    fillColor: AppColors.white,
                    prefixIcon: const Icon(Icons.lock_outlined, color: AppColors.textMuted),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          color: AppColors.textMuted),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : (v.length < 6 ? 'Min 6 chars' : null),
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    hintText: 'Confirm your password',
                    filled: true,
                    fillColor: AppColors.white,
                    prefixIcon: const Icon(Icons.lock_outlined, color: AppColors.textMuted),
                    suffixIcon: IconButton(
                      icon: Icon(_obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          color: AppColors.textMuted),
                      onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                    ),
                  ),
                  validator: (v) => (v == null || v.isEmpty)
                      ? 'Required'
                      : (v != _passwordController.text ? 'Passwords do not match' : null),
                ),
                const SizedBox(height: 32),

                ElevatedButton(
                  onPressed: _isLoading ? null : _signup,
                  child: _isLoading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white))
                      : const Text('Create Account', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 24),
                
                // CRITICAL FIX: Use Wrap instead of Row to prevent overflow
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    Text('Already have an account? ', style: TextStyle(color: AppColors.textSecondary)),
                    GestureDetector(
                      onTap: () => context.go('/login'),
                      child: const Text('Log In', style: TextStyle(color: AppColors.turquoise, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVerificationPendingScreen() {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.lightBg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.navy),
          onPressed: () => setState(() => _awaitingEmailVerification = false),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),
              const Center(child: Icon(Icons.mark_email_unread, size: 72, color: AppColors.turquoise)),
              const SizedBox(height: 24),
              const Text('Check your email', textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.navy)),
              const SizedBox(height: 12),
              Text('We sent a verification link to:', textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              Text(_emailController.text.trim(), textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.navy)),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.info_outline, color: AppColors.turquoise, size: 20),
                        SizedBox(width: 8),
                        Expanded(child: Text('What to do next', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy))),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _tipRow('Open your email inbox'),
                    _tipRow('Click the verification link'),
                    _tipRow('Return to Darssi and log in'),
                    const SizedBox(height: 8),
                    Text('Tip: check your spam or promotions folder if you don\'t see it within a minute.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (_resendMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_resendMessage!, textAlign: TextAlign.center,
                      style: TextStyle(color: _resendMessageColor, fontSize: 13, fontWeight: FontWeight.w500)),
                ),
              OutlinedButton.icon(
                onPressed: _isResending ? null : _resendVerification,
                icon: _isResending
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.navy))
                    : const Icon(Icons.refresh, size: 18),
                label: Text(_isResending ? 'Sending...' : 'Resend verification email'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navy,
                  side: const BorderSide(color: AppColors.navy, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => setState(() => _awaitingEmailVerification = false),
                child: const Text('Back to sign up', style: TextStyle(color: AppColors.textSecondary)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tipRow(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, size: 16, color: AppColors.turquoise),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14))),
        ],
      ),
    );
  }

  Widget _buildInput(String label, String hint, TextEditingController controller, IconData icon,
      String? Function(String?) validator, [TextInputType type = TextInputType.text]) {
    return TextFormField(
      controller: controller,
      keyboardType: type,
      style: const TextStyle(color: AppColors.textPrimary, fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: AppColors.white,
        prefixIcon: Icon(icon, color: AppColors.textMuted),
      ),
      validator: validator,
    );
  }
}