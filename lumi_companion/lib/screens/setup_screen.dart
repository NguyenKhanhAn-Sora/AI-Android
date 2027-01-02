import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/preferences_service.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.onSetupComplete});

  final VoidCallback onSetupComplete;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  static const _pronounsOptions = ['cậu', 'bạn', 'anh', 'chị', 'em'];
  static const _personalityOptions = [
    'dễ thương',
    'vui nhộn',
    'hợp lý',
    'trêu tức',
    'trầm lặng',
  ];

  final _userNameController = TextEditingController();
  final _lumiNicknameController = TextEditingController(text: 'Lumi');
  final _customPronounsController = TextEditingController();
  final _userHobbiesController = TextEditingController();

  String _selectedPronouns = 'cậu';
  String _selectedPersonality = 'dễ thương';
  bool _customPronounsSelected = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _userNameController.dispose();
    _lumiNicknameController.dispose();
    _customPronounsController.dispose();
    _userHobbiesController.dispose();
    super.dispose();
  }

  Future<void> _saveSetup() async {
    final userName = _userNameController.text.trim();
    if (userName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tên của cậu')),
      );
      return;
    }

    final pronouns = _customPronounsSelected
        ? _customPronounsController.text.trim()
        : _selectedPronouns;
    if (pronouns.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập cách xưng hô')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final nickname = _lumiNicknameController.text.trim();
      await PreferencesService.updateUserProfile(
        userName: userName,
        lumiNickname: nickname.isEmpty ? 'Lumi' : nickname,
        pronouns: pronouns,
        lumiPersonality: _selectedPersonality,
        userHobbies: _userHobbiesController.text,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thiết lập thành công! 💜')),
        );
        widget.onSetupComplete();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Lỗi: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _inputDecoration(String label, String hint, IconData icon) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: Color(0xFFD8C9E5)),
      hintStyle: const TextStyle(color: Color(0xFFB4A3C4)),
      prefixIcon: Icon(icon, size: 21, color: const Color(0xFFD9B2FF)),
      filled: true,
      fillColor: const Color(0xFF211431),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF49375D)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD19AFF), width: 1.5),
      ),
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1B102A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF49335D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFF352047),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: const Color(0xFFE0B5FF), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFFCFC0DE),
                        height: 1.35,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _choice(String label, bool selected, VoidCallback onSelected) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: _isLoading ? null : (_) => onSelected(),
      backgroundColor: const Color(0xFF211431),
      selectedColor: const Color(0xFF7951B1),
      side: BorderSide(
        color: selected ? const Color(0xFFDDB9FF) : const Color(0xFF554369),
      ),
      labelStyle: TextStyle(
        color: selected ? Colors.white : const Color(0xFFE1D6EA),
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final darkTheme = Theme.of(context).copyWith(
      textTheme: Theme.of(context).textTheme
          .apply(bodyColor: Colors.white, displayColor: Colors.white),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFFD9B2FF),
        onPrimary: Color(0xFF261138),
        surface: Color(0xFF1B102A),
        onSurface: Colors.white,
      ),
    );
    return Theme(
      data: darkTheme,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: const Color(0xFF10071C),
          systemNavigationBarColor: const Color(0xFF10071C),
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        child: Scaffold(
          backgroundColor: const Color(0xFF10071C),
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF251037),
                  Color(0xFF10071C),
                  Color(0xFF160A28),
                ],
                stops: [0, 0.48, 1],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 62,
                              height: 62,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(19),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFB36BFF)
                                        .withValues(alpha: 0.28),
                                    blurRadius: 28,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(19),
                                child: Image.asset(
                                  'assets/images/lumi_splash.png',
                                  fit: BoxFit.cover,
                                  excludeFromSemantics: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'LUMI AI  ✦  DÀNH RIÊNG CHO CẬU',
                                    style: TextStyle(
                                      color: Color(0xFFDCB7FF),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Chào cậu, mình là Lumi!',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Cùng tạo nên một người bạn đồng hành thật đặc biệt nhé.',
                          style: TextStyle(
                            color: Color(0xFFD2C2E0),
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        _section(
                          icon: Icons.auto_awesome_outlined,
                          title: 'Làm quen một chút',
                          subtitle: 'Cho Lumi biết nên gọi cậu thế nào nhé.',
                          child: Column(
                            children: [
                              TextField(
                                controller: _userNameController,
                                enabled: !_isLoading,
                                textCapitalization: TextCapitalization.words,
                                decoration: _inputDecoration(
                                  'Tên của cậu',
                                  'Nhập tên của cậu',
                                  Icons.person_outline_rounded,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: _lumiNicknameController,
                                enabled: !_isLoading,
                                textCapitalization: TextCapitalization.words,
                                decoration: _inputDecoration(
                                  'Tên của Lumi',
                                  'Mặc định: Lumi',
                                  Icons.edit_outlined,
                                ),
                              ),
                              const SizedBox(height: 18),
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Lumi sẽ xưng hô với cậu là',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    for (final pronoun in _pronounsOptions)
                                      _choice(
                                        pronoun,
                                        !_customPronounsSelected &&
                                            _selectedPronouns == pronoun,
                                        () => setState(() {
                                          _selectedPronouns = pronoun;
                                          _customPronounsSelected = false;
                                        }),
                                      ),
                                    _choice(
                                      'Tự nhập',
                                      _customPronounsSelected,
                                      () => setState(
                                        () => _customPronounsSelected = true,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_customPronounsSelected) ...[
                                const SizedBox(height: 14),
                                TextField(
                                  controller: _customPronounsController,
                                  enabled: !_isLoading,
                                  decoration: _inputDecoration(
                                    'Cách xưng hô của cậu',
                                    'Ví dụ: chủ nhân',
                                    Icons.chat_bubble_outline_rounded,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _section(
                          icon: Icons.favorite_border_rounded,
                          title: 'Một Lumi rất riêng',
                          subtitle: 'Chọn tính cách và chia sẻ điều cậu thích.',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tính cách của Lumi',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  for (final personality in _personalityOptions)
                                    _choice(
                                      personality,
                                      _selectedPersonality == personality,
                                      () => setState(
                                        () =>
                                            _selectedPersonality = personality,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              TextField(
                                controller: _userHobbiesController,
                                enabled: !_isLoading,
                                minLines: 2,
                                maxLines: 3,
                                decoration: _inputDecoration(
                                  'Sở thích của cậu (tùy chọn)',
                                  'Chơi game, lập trình, đọc sách...',
                                  Icons.favorite_border_rounded,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _isLoading ? null : _saveSetup,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFC693F7),
                              foregroundColor: const Color(0xFF271139),
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Bắt đầu cùng Lumi  ✦',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
