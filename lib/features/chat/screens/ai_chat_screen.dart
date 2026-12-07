import 'package:flutter/material.dart';
import 'package:darssi/core/theme/app_colors.dart';

class AiChatScreen extends StatelessWidget {
  const AiChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 800;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkBg : AppColors.lightBg;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('AI study chat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('Reseaux · Cours Reseaux.pdf', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () {}),
        ],
      ),
      body: isDesktop ? _buildDesktopLayout(context, isDark) : _buildMobileLayout(context, isDark),
    );
  }

  Widget _buildDesktopLayout(BuildContext context, bool isDark) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    _buildAiMessage(
                      'Think of subnetting as splitting one large street into smaller blocks. For 192.168.1.0/24, a /26 mask creates 4 smaller networks, each with 64 addresses (62 usable).',
                      ['p. 14 · Cours Reseaux.pdf'],
                      isDark,
                    ),
                    const SizedBox(height: 24),
                    _buildUserMessage('Can you explain subnetting in a simple way, with a small example?', isDark),
                    const SizedBox(height: 24),
                    _buildAiMessage(
                      'TCP uses acknowledgements so the sender knows which data arrived safely. If an acknowledgement does not arrive, TCP can retransmit the missing data.',
                      ['p. 13 · Cours Reseaux.pdf'],
                      isDark,
                    ),
                  ],
                ),
              ),
              _buildChatInput(context, isDark),
            ],
          ),
        ),
        VerticalDivider(width: 1, color: isDark ? AppColors.darkBorder : AppColors.border),
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Sources in this chat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.navy)),
                const SizedBox(height: 16),
                _buildSourceCard('Cours Reseaux.pdf', 'Pages 12-16', isDark),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add a course'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.turquoise,
                    side: const BorderSide(color: AppColors.turquoise),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(BuildContext context, bool isDark) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildAiMessage(
                'Think of subnetting as splitting one large street into smaller blocks...',
                ['p. 14 · Cours Reseaux.pdf'],
                isDark,
              ),
              const SizedBox(height: 16),
              _buildUserMessage('Can you explain subnetting in a simple way?', isDark),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  _buildSuggestionChip('Another example'),
                  _buildSuggestionChip('Simpler, please'),
                  _buildSuggestionChip('Quiz me'),
                ],
              ),
            ],
          ),
        ),
        _buildChatInput(context, isDark),
      ],
    );
  }

  Widget _buildAiMessage(String text, List<String> citations, bool isDark) {
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CircleAvatar(radius: 16, backgroundColor: AppColors.turquoise, child: Icon(Icons.auto_awesome, size: 18, color: Colors.white)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: TextStyle(color: textColor, height: 1.5)),
              const SizedBox(height: 8),
              ...citations.map((c) => Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.turquoise.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(c, style: const TextStyle(fontSize: 12, color: AppColors.turquoise, fontWeight: FontWeight.w600)),
                ),
              )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUserMessage(String text, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: AppColors.navy,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12), bottomLeft: Radius.circular(12)),
          ),
          child: Text(text, style: const TextStyle(color: Colors.white)),
        ),
      ],
    );
  }

  Widget _buildSuggestionChip(String label) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.navy)),
      backgroundColor: AppColors.white,
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onPressed: () {},
    );
  }

  Widget _buildSourceCard(String title, String pages, bool isDark) {
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final subColor = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final bgColor = isDark ? AppColors.darkSurface : AppColors.white;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          const Icon(Icons.picture_as_pdf, color: Colors.red, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: textColor)),
                Text(pages, style: TextStyle(fontSize: 12, color: subColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatInput(BuildContext context, bool isDark) {
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final hintColor = isDark ? AppColors.darkTextSecondary : AppColors.textMuted;
    final bgColor = isDark ? AppColors.darkSurface : AppColors.white;
    final inputBgColor = isDark ? AppColors.darkBg : AppColors.lightBg;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.attach_file, color: AppColors.textMuted), onPressed: () {}),
          Expanded(
            child: TextField(
              style: TextStyle(color: textColor, fontSize: 16), // EXPLICIT TEXT COLOR
              decoration: InputDecoration(
                hintText: 'Ask a question about your courses...',
                hintStyle: TextStyle(color: hintColor),
                filled: true,
                fillColor: inputBgColor, // EXPLICIT BACKGROUND
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: const BoxDecoration(color: AppColors.turquoise, shape: BoxShape.circle),
            child: IconButton(icon: const Icon(Icons.send, color: Colors.white, size: 20), onPressed: () {}),
          ),
        ],
      ),
    );
  }
}