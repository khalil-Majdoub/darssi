import 'package:flutter/material.dart';
import 'package:darssi/core/theme/app_colors.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min, // CRITICAL: Prevents RenderFlex overflow
              children: [
                Image.asset(
                  'assets/images/darssi_logo.png',
                  width: 120,
                  height: 120,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.school_rounded,
                    size: 80,
                    color: AppColors.turquoise,
                  ),
                ),
                const SizedBox(height: 24),
                const CircularProgressIndicator(color: AppColors.turquoise),
              ],
            ),
          ),
        ),
      ),
    );
  }
}