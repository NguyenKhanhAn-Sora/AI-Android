import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/widgets/lumi_home_dashboard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.example.lumi_companion/overlay');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getReminderStatus') {
        return {
          'quiet': false,
          'exact': true,
          'notifications': true,
          'pending': 0,
          'due': 0,
          'error': '',
        };
      }
      if (call.method == 'listReminders') return [];
      throw MissingPluginException(call.method);
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  LumiHomeDashboard dashboard({
    bool? overlayActive = false,
    bool overlayBusy = false,
    String? overlayError,
    VoidCallback? onOverlay,
    VoidCallback? onChat,
    VoidCallback? onInApp,
    VoidCallback? onEmotions,
    VoidCallback? onDevice,
    VoidCallback? onKey,
  }) => LumiHomeDashboard(
    isAndroid: true,
    overlayActive: overlayActive,
    overlayBusy: overlayBusy,
    overlayError: overlayError,
    wakeActive: false,
    wakeBusy: false,
    wakeError: null,
    onToggleOverlay: onOverlay ?? () {},
    onToggleWake: (_) {},
    onChat: onChat ?? () {},
    onInApp: onInApp ?? () {},
    onEmotions: onEmotions ?? () {},
    onDeviceInfo: onDevice ?? () {},
    onEditKey: onKey ?? () {},
  );

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('giữ đủ các hành động và bỏ thông tin phiên bản', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: dashboard(
          onOverlay: () => calls.add('overlay'),
          onChat: () => calls.add('chat'),
          onInApp: () => calls.add('app'),
          onEmotions: () => calls.add('emotions'),
          onDevice: () => calls.add('device'),
          onKey: () => calls.add('key'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Version'), findsNothing);
    expect(find.textContaining('v1.0'), findsNothing);
    expect(find.text('API Key đã được lưu ✓'), findsNothing);
    await tapVisible(tester, find.byTooltip('Cài đặt'));
    await tapVisible(tester, find.text('Đổi API key'));
    await tapVisible(tester, find.text('Hiển thị Lumi (Android)'));
    await tapVisible(tester, find.text('Chat'));
    await tapVisible(tester, find.text('Trong app'));
    await tapVisible(tester, find.text('Emotions'));
    await tapVisible(tester, find.text('Thông tin thiết bị'));
    expect(calls, ['key', 'overlay', 'chat', 'app', 'emotions', 'device']);
    await tapVisible(tester, find.text('Xem lời nhắc'));
    expect(find.text('Chưa có lời nhắc nào.'), findsOneWidget);
  });

  testWidgets('trạng thái, lỗi và nút Lumi phản ánh dữ liệu thực', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: dashboard(overlayActive: true)));
    await tester.pumpAndSettle();
    expect(find.text('Lumi đang nổi trên màn hình 👀'), findsOneWidget);
    expect(find.text('Ẩn Lumi'), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: dashboard(
          overlayActive: null,
          overlayError: 'Không thể kiểm tra Lumi.',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Không thể kiểm tra Lumi.'), findsOneWidget);
    expect(find.text('Kiểm tra lại Lumi'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(home: dashboard(overlayBusy: true)));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Hiển thị Lumi (Android)'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('giao diện nhỏ, chữ lớn vẫn cuộn và sử dụng được', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: dashboard(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Xem lời nhắc'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Thông tin thiết bị'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
