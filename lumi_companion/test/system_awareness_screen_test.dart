import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/screens/system_awareness_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.fluttercommunity.plus/battery');
  var level = 50;
  var state = 'discharging';
  var fail = false;

  setUp(() {
    level = 50;
    state = 'discharging';
    fail = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (fail) throw PlatformException(code: 'UNAVAILABLE');
          switch (call.method) {
            case 'getBatteryLevel':
              return level;
            case 'getBatteryState':
              return state;
          }
          throw MissingPluginException();
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('cập nhật pin và hiển thị sự kiện khi bắt đầu sạc', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SystemAwarenessScreen()));
    await tester.pumpAndSettle();
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('Chưa sạc'), findsWidgets);

    level = 19;
    state = 'charging';
    await tester.ensureVisible(find.text('Cập Nhật Thông Tin'));
    await tester.tap(find.text('Cập Nhật Thông Tin'));
    await tester.pumpAndSettle();
    expect(find.text('19%'), findsOneWidget);
    expect(find.text('Pin yếu rồi! Cậu nhớ sạc nhé. 🔋'), findsOneWidget);
    expect(find.text('Điện thoại đang sạc rồi! 🔌'), findsOneWidget);
  });

  testWidgets('hiển thị lỗi thay vì thông tin pin giả khi đọc thất bại', (
    tester,
  ) async {
    fail = true;
    await tester.pumpWidget(const MaterialApp(home: SystemAwarenessScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Không rõ'), findsWidgets);
    expect(find.text('Không có dữ liệu pin'), findsOneWidget);
    expect(
      find.textContaining('Không thể cập nhật thông tin thiết bị'),
      findsOneWidget,
    );
    expect(find.text('100%'), findsNothing);
  });
}
