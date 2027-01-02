import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'reminder_settings.dart';

class LumiHomeDashboard extends StatelessWidget {
  const LumiHomeDashboard({
    super.key,
    required this.isAndroid,
    required this.overlayActive,
    required this.overlayBusy,
    required this.overlayError,
    required this.wakeActive,
    required this.wakeBusy,
    required this.wakeError,
    required this.onToggleOverlay,
    required this.onToggleWake,
    required this.onChat,
    required this.onInApp,
    required this.onEmotions,
    required this.onDeviceInfo,
    required this.onEditKey,
  });

  final bool isAndroid;
  final bool? overlayActive;
  final bool overlayBusy;
  final String? overlayError;
  final bool? wakeActive;
  final bool wakeBusy;
  final String? wakeError;
  final VoidCallback onToggleOverlay;
  final ValueChanged<bool> onToggleWake;
  final VoidCallback onChat;
  final VoidCallback onInApp;
  final VoidCallback onEmotions;
  final VoidCallback onDeviceInfo;
  final VoidCallback onEditKey;

  String get _overlayStatus => !isAndroid
      ? 'Lumi nổi chỉ hỗ trợ Android'
      : overlayError ??
            (overlayActive == null
                ? 'Đang kiểm tra Lumi...'
                : overlayActive!
                ? 'Lumi đang nổi trên màn hình 👀'
                : 'Lumi chưa hiển thị trên màn hình 💤');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(
          bodyColor: Colors.white,
          displayColor: Colors.white,
        ),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFD8B2FF),
          onPrimary: Color(0xFF2C1743),
          surface: Color(0xFF211431),
          onSurface: Colors.white,
          secondary: Color(0xFFFFC2DD),
        ),
      ),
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
                  Color(0xFF26123B),
                  Color(0xFF10071C),
                  Color(0xFF170B29),
                ],
                stops: [0, 0.48, 1],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: Image.asset(
                                'assets/images/lumi_splash.png',
                                width: 42,
                                height: 42,
                                fit: BoxFit.cover,
                                excludeFromSemantics: true,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Lumi AI',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'Người bạn đồng hành của cậu',
                                    style: TextStyle(
                                      color: Color(0xFFCCBADD),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Cài đặt',
                              onSelected: (_) => onEditKey(),
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'api_key',
                                  child: Text('Đổi API key'),
                                ),
                              ],
                              style: IconButton.styleFrom(
                                shape: const CircleBorder(
                                  side: BorderSide(color: Color(0xFF665174)),
                                ),
                              ),
                              iconColor: const Color(0xFFE5D3F4),
                              icon: const Icon(Icons.settings_outlined),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        _hero(context),
                        const SizedBox(height: 26),
                        const _SectionTitle(
                          title: 'Kết nối với Lumi',
                          subtitle: 'Chọn cách cậu muốn đồng hành',
                        ),
                        const SizedBox(height: 14),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final vertical =
                                constraints.maxWidth < 320 ||
                                MediaQuery.textScalerOf(context).scale(1) > 1.3;
                            final actions = [
                              _ActionCard(
                                icon: Icons.chat_bubble_outline_rounded,
                                title: 'Chat',
                                subtitle: 'Trò chuyện cùng Lumi',
                                color: const Color(0xFFC9A3FF),
                                onTap: onChat,
                              ),
                              _ActionCard(
                                icon: Icons.auto_awesome_outlined,
                                title: 'Trong app',
                                subtitle: 'Gặp Lumi trong ứng dụng',
                                color: const Color(0xFFFFBDD9),
                                onTap: onInApp,
                              ),
                            ];
                            if (vertical) {
                              return Column(
                                children: [
                                  actions[0],
                                  const SizedBox(height: 12),
                                  actions[1],
                                ],
                              );
                            }
                            return IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: actions[0]),
                                  const SizedBox(width: 12),
                                  Expanded(child: actions[1]),
                                ],
                              ),
                            );
                          },
                        ),
                        if (isAndroid) ...[
                          const SizedBox(height: 28),
                          const _SectionTitle(
                            title: 'Đồng hành mỗi ngày',
                            subtitle: 'Tùy chỉnh theo cách của cậu',
                          ),
                          const SizedBox(height: 14),
                          _panel(
                            child: Column(
                              children: [
                                SwitchListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  title: const Text('Gọi “Lumi ơi”'),
                                  subtitle: Text(
                                    wakeError ??
                                        (wakeBusy
                                            ? 'Đang thay đổi trạng thái...'
                                            : wakeActive == true
                                            ? 'Chế độ gọi Lumi đang bật'
                                            : 'Chỉ nghe khi cậu bật tính năng này'),
                                    style: const TextStyle(
                                      color: Color(0xFFCEBFDC),
                                    ),
                                  ),
                                  value: wakeActive == true,
                                  onChanged: wakeBusy || wakeActive == null
                                      ? null
                                      : onToggleWake,
                                ),
                                const Divider(
                                  height: 1,
                                  color: Color(0xFF443353),
                                ),
                                const ReminderSettings(),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 28),
                        const _SectionTitle(
                          title: 'Khám phá thêm',
                          subtitle: 'Những điều thú vị khác của Lumi',
                        ),
                        const SizedBox(height: 14),
                        _panel(
                          child: Column(
                            children: [
                              _link(
                                icon: Icons.sentiment_satisfied_alt_rounded,
                                title: 'Emotions',
                                subtitle: 'Khám phá cảm xúc của Lumi',
                                onTap: onEmotions,
                              ),
                              const Divider(
                                height: 1,
                                color: Color(0xFF443353),
                              ),
                              _link(
                                icon: Icons.phone_android_rounded,
                                title: 'Thông tin thiết bị',
                                subtitle: 'Xem trạng thái điện thoại',
                                onTap: onDeviceInfo,
                              ),
                            ],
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

  Widget _hero(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF51336F), Color(0xFF28183C), Color(0xFF21122F)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF75548E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MỘT NGƯỜI BẠN NHỎ',
                      style: TextStyle(
                        color: Color(0xFFE0BDFF),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Chào cậu,\nmình là Lumi!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Sẵn sàng đồng hành cùng cậu.',
                      style: TextStyle(color: Color(0xFFE1D3EB), height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 120,
                height: 185,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFB36BFF).withValues(alpha: 0.25),
                        blurRadius: 60,
                      ),
                    ],
                  ),
                  child: ClipRect(
                    child: Image.asset(
                      'assets/images/lumi_master.png',
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Icon(
                  Icons.circle,
                  size: 9,
                  color: overlayError != null
                      ? const Color(0xFFFFB4AB)
                      : overlayActive == true
                      ? const Color(0xFF8DE9C0)
                      : const Color(0xFFC6ADD9),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _overlayStatus,
                  style: const TextStyle(
                    color: Color(0xFFE8DAF0),
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: isAndroid && !overlayBusy ? onToggleOverlay : null,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD6AEFF),
                foregroundColor: const Color(0xFF2A153C),
                disabledBackgroundColor: const Color(0xFF59456A),
                disabledForegroundColor: const Color(0xFFD1C2DB),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              icon: Icon(
                overlayActive == true
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              label: Text(
                overlayActive == null
                    ? 'Kiểm tra lại Lumi'
                    : overlayActive!
                    ? 'Ẩn Lumi'
                    : 'Hiển thị Lumi (Android)',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _panel({required Widget child}) => Material(
    color: const Color(0xFF211431),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: Color(0xFF4A375D)),
    ),
    child: child,
  );

  static Widget _link({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => ListTile(
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
    leading: Icon(icon, color: const Color(0xFFD9B2FF)),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: Text(subtitle, style: const TextStyle(color: Color(0xFFCEBFDC))),
    trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFC6B1D7)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        subtitle,
        style: const TextStyle(color: Color(0xFFCEBFDC), fontSize: 13),
      ),
    ],
  );
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF211431),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: Color(0xFF4A375D)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                color: Color(0xFFCEBFDC),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
