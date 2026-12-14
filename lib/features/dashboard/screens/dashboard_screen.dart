import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:darssi/core/theme/app_colors.dart';
import 'package:darssi/core/providers/auth_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _userName = "Jade";
  String _section = "3e Info / IoT";
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final client = ref.read(supabaseClientProvider);
      final user = client.auth.currentUser;
      if (user != null) {
        final response = await client
            .from('profiles')
            .select('full_name, section')
            .eq('id', user.id)
            .maybeSingle();
        
        if (response != null && mounted) {
          setState(() {
            _userName = response['full_name'] ?? "Jade";
            _section = response['section'] ?? "3e Info / IoT";
          });
        }
      }
    } catch (e) {
      debugPrint('[DASHBOARD] Error loading profile: $e');
    }
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    setState(() => _isLoggingOut = true);

    try {
      final client = ref.read(supabaseClientProvider);
      debugPrint('[DASHBOARD] Initiating logout...');
      
      await client.auth.signOut();
      
      debugPrint('[DASHBOARD] Logout successful, redirecting...');
      
      if (mounted) {
        context.go('/welcome');
      }
    } on AuthException catch (e) {
      debugPrint('[DASHBOARD] Logout error: ${e.message}');
      if (mounted) {
        setState(() => _isLoggingOut = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: ${e.message}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      debugPrint('[DASHBOARD] Unexpected logout error: $e');
      if (mounted) {
        setState(() => _isLoggingOut = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Logout failed. Please try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: Column(
        children: [
          _buildTopNavigation(context, isDesktop),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildSmartSearch(),
                  const SizedBox(height: 32),
                  isDesktop ? _buildDesktopLayout() : _buildMobileLayout(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopNavigation(BuildContext context, bool isDesktop) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : 16,
        vertical: 16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          const Text(
            'Darsy',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.navy,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(width: 48),
          if (isDesktop) ...[
            _navItem('Dashboard', isSelected: true),
            const SizedBox(width: 24),
            _navItem('Notes'),
            const SizedBox(width: 24),
            _navItem('Study workspace'),
            const SizedBox(width: 24),
            _navItem('AI chat'),
            const SizedBox(width: 24),
            _navItem('Practice'),
          ],
          const Spacer(),
          IconButton(
            icon: _isLoggingOut
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.navy),
                  )
                : const Icon(Icons.logout, color: AppColors.navy),
            onPressed: _isLoggingOut ? null : _logout,
            tooltip: 'Logout',
          ),
        ],
      ),
    );
  }

  Widget _navItem(String title, {bool isSelected = false}) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        color: isSelected ? AppColors.navy : AppColors.textSecondary,
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Bonjour, $_userName',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.turquoise.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _section,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.turquoise,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Ready for a focused study session?',
          style: TextStyle(
            fontSize: 16,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildSmartSearch() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Row(
        children: [
          Icon(Icons.search, color: AppColors.textMuted, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Find where the professor explained MQTT...',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Column(
            children: [
              _buildCard(
                title: "Today's schedule",
                subtitle: 'Tuesday, 12 May',
                child: Column(
                  children: [
                    _buildScheduleItem('09:00', 'Reseaux', 'TCP/IP', 'Room B204', AppColors.turquoise),
                    const Divider(height: 32, color: AppColors.border),
                    _buildScheduleItem('11:00-12:30', 'Machine Learning', 'Classification', 'Lab 3', AppColors.yellow),
                    const Divider(height: 32, color: AppColors.border),
                    _buildScheduleItem('14:00-15:30', 'IoT', 'MQTT protocols', 'Room A112', AppColors.navy),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildCard(
                title: 'Upcoming tasks',
                child: Column(
                  children: [
                    _buildTaskItem('Finish subnetting', 'Today, 18:00'),
                    const Divider(height: 32, color: AppColors.border),
                    _buildTaskItem('Review MongoDB aggregation', 'Wed, 13 May'),
                    const Divider(height: 32, color: AppColors.border),
                    _buildTaskItem('Prepare ML flashcards', 'Fri, 15 May'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          flex: 1,
          child: Column(
            children: [
              _buildCard(
                title: 'Semester progress',
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text('68%', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppColors.navy)),
                        Icon(Icons.trending_up, color: AppColors.turquoise),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text('4 of 6 modules on track', style: TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: 0.68,
                        backgroundColor: AppColors.border,
                        color: AppColors.turquoise,
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildCard(
                title: 'Your subjects',
                child: Column(
                  children: [
                    _buildSubjectProgress('Networks / Reseaux', '82%', AppColors.turquoise),
                    const SizedBox(height: 16),
                    _buildSubjectProgress('Machine Learning', '64%', AppColors.yellow),
                    const SizedBox(height: 16),
                    _buildSubjectProgress('Databases / MongoDB', '71%', AppColors.navy),
                    const SizedBox(height: 16),
                    _buildSubjectProgress('IoT', '55%', AppColors.turquoise),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildCard(
          title: "Today's schedule",
          subtitle: 'Tuesday, 12 May',
          child: Column(
            children: [
              _buildScheduleItem('09:00', 'Reseaux', 'TCP/IP', 'Room B204', AppColors.turquoise),
              const Divider(height: 24, color: AppColors.border),
              _buildScheduleItem('11:00-12:30', 'Machine Learning', 'Classification', 'Lab 3', AppColors.yellow),
              const Divider(height: 24, color: AppColors.border),
              _buildScheduleItem('14:00-15:30', 'IoT', 'MQTT protocols', 'Room A112', AppColors.navy),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _buildCard(
          title: 'Upcoming tasks',
          child: Column(
            children: [
              _buildTaskItem('Finish subnetting', 'Today, 18:00'),
              const Divider(height: 24, color: AppColors.border),
              _buildTaskItem('Review MongoDB aggregation', 'Wed, 13 May'),
              const Divider(height: 24, color: AppColors.border),
              _buildTaskItem('Prepare ML flashcards', 'Fri, 15 May'),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _buildCard(
          title: 'Semester progress',
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('68%', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.navy)),
                  Icon(Icons.trending_up, color: AppColors.turquoise, size: 20),
                ],
              ),
              const SizedBox(height: 8),
              const Text('4 of 6 modules on track', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: 0.68,
                  backgroundColor: AppColors.border,
                  color: AppColors.turquoise,
                  minHeight: 8,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _buildCard(
          title: 'Your subjects',
          child: Column(
            children: [
              _buildSubjectProgress('Networks / Reseaux', '82%', AppColors.turquoise),
              const SizedBox(height: 16),
              _buildSubjectProgress('Machine Learning', '64%', AppColors.yellow),
              const SizedBox(height: 16),
              _buildSubjectProgress('Databases / MongoDB', '71%', AppColors.navy),
              const SizedBox(height: 16),
              _buildSubjectProgress('IoT', '55%', AppColors.turquoise),
            ],
          ),
        ),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildCard({required String title, String? subtitle, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
              const Icon(Icons.more_horiz, color: AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildScheduleItem(String time, String subject, String topic, String room, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 70,
          child: Text(
            time,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Container(
          width: 4,
          height: 40,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                subject,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$topic • $room',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTaskItem(String title, String date) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.textMuted, width: 2),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                date,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 20),
      ],
    );
  }

  Widget _buildSubjectProgress(String subject, String progress, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              subject,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.navy,
              ),
            ),
            Text(
              progress,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: double.parse(progress.replaceAll('%', '')) / 100,
            backgroundColor: color.withValues(alpha: 0.15),
            color: color,
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}