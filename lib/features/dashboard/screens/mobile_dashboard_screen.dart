import 'package:flutter/material.dart';
import 'package:darssi/core/theme/app_colors.dart';
import 'package:darssi/core/widgets/bottom_nav_bar.dart';

class MobileDashboardScreen extends StatelessWidget {
  const MobileDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      // FIXED: Use correct light background, not green
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.lightBg,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bonjour, Jade', style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            const Text('Darssi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.navy)),
          ],
        ),
        actions: [
          Stack(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.turquoise,
                radius: 18,
                child: Icon(Icons.person, color: AppColors.white, size: 20),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(color: AppColors.yellow, shape: BoxShape.circle),
                  child: const Icon(Icons.notifications, size: 12, color: AppColors.navy),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mardi 12 mai', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),

            // Smart Search
            TextField(
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Find where the professor explained MQTT...',
                hintStyle: const TextStyle(color: AppColors.textMuted),
                prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                suffixIcon: const Icon(Icons.mic, color: AppColors.turquoise),
                filled: true,
                fillColor: AppColors.white,
              ),
            ),
            const SizedBox(height: 24),

            // Today's Schedule
            _buildSectionHeader('Today\'s schedule', context),
            const SizedBox(height: 12),
            _buildScheduleItem('09:00', 'Reseaux', 'TCP/IP', AppColors.turquoise),
            _buildScheduleItem('11:00', 'Machine Learning', 'Classification', AppColors.yellow),
            _buildScheduleItem('14:00', 'IoT', 'MQTT protocols', AppColors.navy),
            const SizedBox(height: 24),

            // Upcoming Tasks
            _buildSectionHeader('Upcoming tasks', context),
            const SizedBox(height: 12),
            _buildTaskItem('Finish subnetting exercises', 'Today, 18:00', false),
            _buildTaskItem('Review MongoDB aggregation', 'Wed, 13 May', false),
            _buildTaskItem('Prepare ML flashcards', 'Fri, 15 May', false),
            const SizedBox(height: 24),

            // Semester Progress
            _buildSectionHeader('Semester progress', context),
            const SizedBox(height: 8),
            // FIXED: Use turquoise, not green
            const LinearProgressIndicator(
              value: 0.68,
              backgroundColor: AppColors.border,
              color: AppColors.turquoise,
              minHeight: 8,
            ),
            const SizedBox(height: 8),
            Text('68% complete • 4 of 6 modules on track', style: theme.textTheme.bodySmall),
            const SizedBox(height: 24),

            // Your Subjects
            _buildSectionHeader('Your subjects', context),
            const SizedBox(height: 12),
            _buildSubjectProgress('Networks / Reseaux', '82%', AppColors.turquoise),
            _buildSubjectProgress('Machine Learning', '64%', AppColors.yellow),
            _buildSubjectProgress('Databases / MongoDB', '71%', AppColors.navy),
            _buildSubjectProgress('IoT', '55%', AppColors.turquoise),
            const SizedBox(height: 80),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }

  Widget _buildSectionHeader(String title, BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 20),
      ],
    );
  }

  Widget _buildScheduleItem(String time, String subject, String topic, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          SizedBox(width: 50, child: Text(time, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
          Container(width: 4, height: 32, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(subject, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                Text(topic, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskItem(String title, String date, bool isCompleted) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isCompleted ? AppColors.turquoise : AppColors.textMuted, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        decoration: isCompleted ? TextDecoration.lineThrough : null)),
                Text(date, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectProgress(String subject, String progress, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(subject, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              Text(progress, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: double.parse(progress.replaceAll('%', '')) / 100,
              backgroundColor: color.withOpacity(0.2),
              color: color,
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}