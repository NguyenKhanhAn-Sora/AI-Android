import 'package:flutter/material.dart';
import 'package:lumi_companion/services/preferences_service.dart';
import 'package:lumi_companion/services/memory_service.dart';

class MemoryStatsScreen extends StatefulWidget {
  const MemoryStatsScreen({super.key});

  @override
  State<MemoryStatsScreen> createState() => _MemoryStatsScreenState();
}

class _MemoryStatsScreenState extends State<MemoryStatsScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _memory;

  @override
  void initState() {
    super.initState();
    _loadMemoryStats();
  }

  Future<void> _loadMemoryStats() async {
    try {
      final memory = await MemoryService.buildUserContext();
      setState(() {
        _memory = memory;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _clearHistory() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa lịch sử?'),
        content: const Text('Cậu chắc chắn muốn xóa toàn bộ lịch sử chat? Lumi sẽ quên hết!'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          TextButton(
            onPressed: () async {
              await PreferencesService.clearAll();
              Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đã xóa lịch sử 🧹')),
                );
                _loadMemoryStats();
              }
            },
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final conversationCount = _memory?['conversationCount'] ?? 0;
    final hobbies = List<String>.from(_memory?['hobbies'] ?? []);
    final recentTopics = List<String>.from(_memory?['recentTopics'] ?? []);
    final mood = _memory?['mood'] ?? 'neutral';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kỷ Niệm Của Chúng Mình 💜'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.purple[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.purple[300]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Xin chào! 👋',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (conversationCount > 0)
                    Text(
                      'Lumi đã biết cậu qua $conversationCount lần trò chuyện. '
                      'Mình thực sự yêu thích những kỷ niệm này! 💜',
                      style: const TextStyle(fontSize: 14),
                    )
                  else
                    const Text(
                      'Đây là lần đầu Lumi gặp cậu. Mình rất vui! 😊',
                      style: TextStyle(fontSize: 14),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Conversation Stats
            _buildSection(
              'Thống Kê Hội Thoại 📊',
              [
                _buildStatItem('Số lần trò chuyện', '$conversationCount lần'),
                _buildStatItem('Tâm trạng gần đây', mood),
              ],
            ),
            const SizedBox(height: 20),

            // Hobbies
            if (hobbies.isNotEmpty) ...[
              _buildSection(
                'Sở Thích Của Cậu ❤️',
                [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: hobbies
                        .map(
                          (hobby) => Chip(
                            label: Text(hobby),
                            backgroundColor: Colors.orange[100],
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],

            // Recent Topics
            if (recentTopics.isNotEmpty) ...[
              _buildSection(
                'Những Chủ Đề Gần Đây 💭',
                [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: recentTopics
                        .map(
                          (topic) => Chip(
                            label: Text(topic),
                            backgroundColor: Colors.blue[100],
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],

            // Memory Info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                border: Border.all(color: Colors.green[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '✨ Cách Lumi Nhớ Cậu',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '• Mỗi lần cậu chat, Lumi sẽ lưu lại\n'
                    '• Lumi phân tích sở thích, tâm trạng của cậu\n'
                    '• Lần sau gặp, Lumi sẽ nhắc tới những điều cũ\n'
                    '• Cầu giúp cậu cảm thấy được yêu thương 💜',
                    style: TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Clear History Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _clearHistory,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Xóa Toàn Bộ Lịch Sử 🧹'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red[300],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        Text(value, style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
