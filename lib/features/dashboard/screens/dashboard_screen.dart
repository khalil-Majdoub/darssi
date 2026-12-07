import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:darssi/core/theme/app_colors.dart';
import 'package:darssi/core/providers/auth_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _userName = "Student";
  String _section = "Section";

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final client = ref.read(supabaseClientProvider);
    final user = client.auth.currentUser;
    if (user != null) {
      final response = await client.from('profiles').select('full_name, section').eq('id', user.id).maybeSingle();
      if (response != null && mounted) {
        setState(() {
          _userName = response['full_name'] ?? "Student";
          _section = response['section'] ?? "Section";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // FIXED: Use correct light background
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: AppColors.lightBg,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bonjour, $_userName', style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, fontWeight: FontWeight.normal)),
            const Text('Darssi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.navy)),
          ],
        ),
        actions: [
          CircleAvatar(
            backgroundColor: AppColors.turquoise.withOpacity(0.2),
            child: const Icon(Icons.person, color: AppColors.navy),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Smart Search
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                children: [
                  Icon(Icons.search, color: AppColors.textMuted),
                  SizedBox(width: 12),
                  Expanded(child: Text('Find where the professor explained...', style: TextStyle(color: AppColors.textMuted))),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Today's Schedule & Progress Row
            Row(
              children: [
                Expanded(
                  child: _buildCard(
                    title: "Today's Schedule",
                    child: Column(
                      children: [
                        _scheduleItem('09:00', 'Reseaux', 'TCP/IP', AppColors.turquoise),
                        _scheduleItem('11:00', 'Machine Learning', 'Classification', AppColors.yellow),
                        _scheduleItem('14:00', 'IoT', 'MQTT protocols', AppColors.navy),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildCard(
                    title: 'Semester Progress',
                    child: Column(
                      children: [
                        _progressItem('Networks', '82%', AppColors.turquoise),
                        _progressItem('Machine Learning', '64%', AppColors.yellow),
                        _progressItem('Databases', '71%', AppColors.navy),
                        _progressItem('IoT', '55%', AppColors.turquoise),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Upcoming Tasks
            const Text('Upcoming Tasks', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.navy)),
            const SizedBox(height: 12),
            _buildCard(
              title: '',
              child: Column(
                children: [
                  _taskItem('Finish subnetting', 'Today, 18:00', 'Reseaux', false),
                  const Divider(height: 24),
                  _taskItem('Review MongoDB aggregation', 'Wed, 13 May', 'Databases', false),
                  const Divider(height: 24),
                  _taskItem('Prepare ML flashcards', 'Fri, 15 May', 'Machine Learning', false),
                ],
              ),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.turquoise,
        child: const Icon(Icons.add, color: AppColors.white),
        onPressed: () {},
      ),
    );
  }

  Widget _buildCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty) ...[
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.navy)),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }

  Widget _scheduleItem(String time, String subject, String topic, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Text(time, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
          const SizedBox(width: 12),
          Container(width: 4, height: 30, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(subject, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.navy)),
                Text(topic, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressItem(String subject, String progress, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(subject, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.navy)),
              Text(progress, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
          const SizedBox(height: 4),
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

  Widget _taskItem(String title, String date, String subject, bool isCompleted) {
    return Row(
      children: [
        Icon(isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
             color: isCompleted ? AppColors.turquoise : AppColors.textSecondary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.navy, decoration: isCompleted ? TextDecoration.lineThrough : null)),
              Text('$subject • $date', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ],
    );
  }
}