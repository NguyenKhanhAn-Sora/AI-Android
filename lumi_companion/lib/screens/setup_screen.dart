import 'package:flutter/material.dart';
import '../services/preferences_service.dart';

class SetupScreen extends StatefulWidget {
  final VoidCallback onSetupComplete;

  const SetupScreen({
    super.key,
    required this.onSetupComplete,
  }) : super();

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late TextEditingController _userNameController;
  late TextEditingController _lumiNicknameController;
  late TextEditingController _userHobbiesController;

  String _selectedPronouns = 'cậu';
  String _selectedPersonality = 'dễ thương';
  bool _isLoading = false;

  final List<String> _pronounsOptions = ['cậu', 'bạn', 'anh', 'chị', 'em'];
  final List<String> _personalityOptions = [
    'dễ thương',
    'vui nhộn',
    'hợp lý',
    'trêu tức',
    'trầm lặng'
  ];

  @override
  void initState() {
    super.initState();
    _userNameController = TextEditingController();
    _lumiNicknameController = TextEditingController(text: 'Lumi');
    _userHobbiesController = TextEditingController();
  }

  @override
  void dispose() {
    _userNameController.dispose();
    _lumiNicknameController.dispose();
    _userHobbiesController.dispose();
    super.dispose();
  }

  Future<void> _saveSetup() async {
    if (_userNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tên của cậu')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await PreferencesService.updateUserProfile(
        userName: _userNameController.text,
        lumiNickname: _lumiNicknameController.text.isEmpty
            ? 'Lumi'
            : _lumiNicknameController.text,
        pronouns: _selectedPronouns,
        lumiPersonality: _selectedPersonality,
        userHobbies: _userHobbiesController.text,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Setup thành công! 💜')),
        );
        widget.onSetupComplete();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cá nhân hoá Lumi'),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '👋 Chào mừng! Hãy để Lumi hiểu bạn hơn',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),

            // Tên user
            Text(
              'Tên của cậu là gì?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _userNameController,
              decoration: InputDecoration(
                hintText: 'Nhập tên của cậu...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 20),

            // Tên gọi Lumi
            Text(
              'Lumi tên gì? (Hoặc đặt tên mới cho nó)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _lumiNicknameController,
              decoration: InputDecoration(
                hintText: 'Mặc định: Lumi',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.edit),
              ),
            ),
            const SizedBox(height: 20),

            // Cách xưng hô
            Text(
              'Lumi sẽ xưng hô với bạn như thế nào?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _pronounsOptions.map((pronoun) {
                return ChoiceChip(
                  label: Text(pronoun),
                  selected: _selectedPronouns == pronoun,
                  onSelected: (selected) {
                    setState(() => _selectedPronouns = pronoun);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Tính cách Lumi
            Text(
              'Lumi sẽ có tính cách thế nào?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _personalityOptions.map((personality) {
                return ChoiceChip(
                  label: Text(personality),
                  selected: _selectedPersonality == personality,
                  onSelected: (selected) {
                    setState(() => _selectedPersonality = personality);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Sở thích
            Text(
              'Sở thích của cậu là gì? (Tùy chọn)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _userHobbiesController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Ví dụ: chơi game, lập trình, đọc sách...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.favorite),
              ),
            ),
            const SizedBox(height: 30),

            // Nút lưu
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveSetup,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  backgroundColor: Colors.purple,
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Hoàn thành 💜',
                        style: TextStyle(fontSize: 16, color: Colors.white),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Sau này bạn có thể thay đổi lại ở cài đặt',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
