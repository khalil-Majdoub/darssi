import 'package:flutter/material.dart';
import 'package:darssi/core/theme/app_colors.dart';

class StudyWorkspaceScreen extends StatefulWidget {
  const StudyWorkspaceScreen({Key? key}) : super(key: key);

  @override
  State<StudyWorkspaceScreen> createState() => _StudyWorkspaceScreenState();
}

class _StudyWorkspaceScreenState extends State<StudyWorkspaceScreen> {
  int _selectedTabIndex = 0;
  final List<String> _tabs = ['Structured Summary', 'Key Definitions', 'Formulas', 'Revision Sheet'];

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('My subjects / Reseaux', style: TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.normal)),
            Text('Cours Reseaux.pdf', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.copy_all, size: 18),
            label: const Text('Copy summary'),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text('Ask about this section'),
            onPressed: () {},
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.turquoise, foregroundColor: AppColors.navy),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: isDesktop ? _buildDesktopSplitView() : _buildMobileStackedView(),
    );
  }

  Widget _buildDesktopSplitView() {
    return Row(
      children: [
        // Left: PDF Viewer
        Expanded(
          flex: 3,
          child: Container(
            color: Colors.grey[200],
            child: Column(
              children: [
                const SizedBox(height: 16),
                // PDF Placeholder
                Expanded(
                  child: Center(
                    child: Container(
                      width: 400,
                      height: 500,
                      color: Colors.white,
                      child: const Center(child: Text('PDF Page 14/42 Viewer', style: TextStyle(color: Colors.grey))),
                    ),
                  ),
                ),
                // PDF Controls
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.border))),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(icon: const Icon(Icons.chevron_left), onPressed: () {}),
                      const Text('14 / 42', style: TextStyle(fontWeight: FontWeight.w600)),
                      IconButton(icon: const Icon(Icons.chevron_right), onPressed: () {}),
                      const SizedBox(width: 24),
                      IconButton(icon: const Icon(Icons.zoom_out), onPressed: () {}),
                      const Text('100%'),
                      IconButton(icon: const Icon(Icons.zoom_in), onPressed: () {}),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const VerticalDivider(width: 1, color: AppColors.border),
        // Right: AI Summary
        Expanded(
          flex: 2,
          child: Column(
            children: [
              // Tabs
              Container(
                height: 50,
                decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.border))),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _tabs.length,
                  itemBuilder: (context, index) {
                    final isSelected = _selectedTabIndex == index;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedTabIndex = index),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: isSelected ? AppColors.turquoise : Colors.transparent, width: 3)),
                        ),
                        child: Text(
                          _tabs[index],
                          style: TextStyle(
                            color: isSelected ? AppColors.turquoise : AppColors.textSecondary,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              // Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppColors.turquoise.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: const Row(
                          children: [
                            Icon(Icons.auto_awesome, size: 18, color: AppColors.turquoise),
                            SizedBox(width: 8),
                            Text('AI note · Generated from pages 12-16', style: TextStyle(fontSize: 13, color: AppColors.turquoise, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text('Le protocole TCP', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.navy)),
                      const SizedBox(height: 12),
                      const Text('TCP (Transmission Control Protocol) est un protocole de transport orienté connexion. Il permet à deux hôtes d\'échanger des données de manière fiable et dans le bon ordre.', style: TextStyle(height: 1.6)),
                      const SizedBox(height: 24),
                      const Text('Definitions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.navy)),
                      const SizedBox(height: 12),
                      _buildDefinitionCard('Three-way handshake', 'The three-message exchange TCP uses to establish a connection.'),
                      _buildDefinitionCard('Sequence number', 'A value used to identify the order of data in the TCP stream.'),
                      _buildDefinitionCard('Acknowledgement (ACK)', 'A confirmation that data has been received successfully.'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileStackedView() {
    // Simplified stacked view for mobile to prevent horizontal overflow
    return DefaultTabController(
      length: _tabs.length,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: const TabBar(
              labelColor: AppColors.turquoise,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.turquoise,
              isScrollable: true,
              tabs: [
                Tab(text: 'Summary'),
                Tab(text: 'Definitions'),
                Tab(text: 'Formulas'),
                Tab(text: 'Revision'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('PDF Page 14/42', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
                      const SizedBox(height: 16),
                      Container(height: 200, color: Colors.grey[200], child: const Center(child: Text('PDF Preview'))),
                      const SizedBox(height: 16),
                      const Text('Le protocole TCP', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      const Text('TCP est un protocole de transport orienté connexion...', style: TextStyle(height: 1.5)),
                    ],
                  ),
                ),
                // Other tabs would go here
                const Center(child: Text('Key Definitions Content')),
                const Center(child: Text('Formulas Content')),
                const Center(child: Text('Revision Sheet Content')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDefinitionCard(String term, String definition) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(term, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.navy)),
          const SizedBox(height: 4),
          Text(definition, style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
        ],
      ),
    );
  }
}