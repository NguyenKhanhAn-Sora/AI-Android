import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/widgets/reminder_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.example.lumi_companion/overlay');
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMethodCallHandler(permissions, null);
  });

  testWidgets('mở danh sách và cập nhật trạng thái sau khi quay lại', (
    tester,
  ) async {
    var statusCalls = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getReminderStatus') {
        statusCalls++;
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
      return null;
    });
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ReminderSettings())),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem lời nhắc'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có lời nhắc nào.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(statusCalls, 2);
  });

  testWidgets('bật yên lặng và làm mới trạng thái khi trở lại', (tester) async {
    var quiet = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setReminderQuiet') quiet = call.arguments as bool;
      if (call.method == 'getReminderStatus') {
        return {
          'quiet': quiet,
          'exact': true,
          'notifications': true,
          'pending': 1,
          'due': 0,
          'error': '',
        };
      }
      return null;
    });
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ReminderSettings())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Có 1 lời nhắc đang chờ.'), findsOneWidget);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(quiet, isTrue);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );

    quiet = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
  });

  testWidgets('chỉ mở quyền nhắc đúng giờ khi người dùng bấm', (tester) async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(permissions, (call) async => 1);
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'getReminderStatus') {
        return {
          'quiet': false,
          'exact': false,
          'notifications': true,
          'pending': 0,
          'due': 0,
          'error': '',
        };
      }
      return null;
    });
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ReminderSettings())),
    );
    await tester.pumpAndSettle();
    expect(calls, isNot(contains('openReminderExactSettings')));
    await tester.tap(find.text('Thiết lập quyền nhắc việc'));
    await tester.pumpAndSettle();
    expect(
      calls.where((method) => method == 'openReminderExactSettings'),
      hasLength(1),
    );
  });

  testWidgets('thông báo bị từ chối thì mở cài đặt thông báo', (tester) async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(permissions, (call) async {
      if (call.method == 'checkPermissionStatus') return 0;
      if (call.method == 'requestPermissions') {
        return {for (final id in call.arguments as List) id: 0};
      }
      return null;
    });
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'getReminderStatus') {
        return {
          'quiet': false,
          'exact': true,
          'notifications': false,
          'pending': 0,
          'due': 0,
          'error': '',
        };
      }
      return null;
    });
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ReminderSettings())),
    );
    await tester.pumpAndSettle();
    expect(calls, isNot(contains('openReminderNotificationSettings')));
    await tester.tap(find.text('Thiết lập quyền nhắc việc'));
    await tester.pumpAndSettle();
    expect(
      calls.where((method) => method == 'openReminderNotificationSettings'),
      hasLength(1),
    );
  });
}
