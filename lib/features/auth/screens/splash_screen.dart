import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:darssi/core/theme/app_colors.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The router's redirect logic handles the actual navigation based on auth state.
    // This screen just shows a loading indicator while the stream initializes.
    return const Scaffold(
      backgroundColor: AppColors.navy,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // TODO: Replace with actual logo asset once extracted from Word doc
            // Image.asset('assets/images/darsy_logo.png', width: 120),
            SizedBox(height: 24),
            CircularProgressIndicator(color: AppColors.turquoise),
          ],
        ),
      ),
    );
  }
}