import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/widgets/reminder_list_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.example.lumi_companion/overlay');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  testWidgets('hiển thị các trạng thái, chỉ xóa sau khi xác nhận', (
    tester,
  ) async {
    final time = DateTime(2027, 1, 3, 15, 5).millisecondsSinceEpoch;
    final reminders = [
      {
        'id': 1,
        'content': 'Uống nước',
        'triggerAt': time,
        'state': 'scheduled',
      },
      {'id': 2, 'content': 'Nghỉ ngơi', 'triggerAt': time, 'state': 'due'},
      {
        'id': 3,
        'content': 'Uống thuốc',
        'triggerAt': time,
        'state': 'delivered',
      },
    ];
    final deleted = <int>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') return reminders;
      if (call.method == 'deleteReminder') {
        deleted.add(call.arguments as int);
        reminders.removeWhere((reminder) => reminder['id'] == call.arguments);
      }
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    expect(find.text('15:05 · 3/1/2027 · Đang chờ'), findsOneWidget);
    expect(find.textContaining('Chưa hiển thị'), findsOneWidget);
    expect(find.textContaining('Đã thông báo'), findsOneWidget);

    await tester.tap(find.byTooltip('Xóa lời nhắc').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(deleted, isEmpty);
    expect(find.text('Uống nước'), findsOneWidget);

    await tester.tap(find.byTooltip('Xóa lời nhắc').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa'));
    await tester.pumpAndSettle();
    expect(deleted, [1]);
    expect(find.text('Uống nước'), findsNothing);
    expect(find.text('Nghỉ ngơi'), findsOneWidget);
  });

  testWidgets('xóa thất bại hiển thị lỗi và giữ lời nhắc', (tester) async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') {
        return [
          {
            'id': 1,
            'content': 'Uống nước',
            'triggerAt': 1800000000000,
            'state': 'scheduled',
          },
        ];
      }
      if (call.method == 'deleteReminder') {
        throw PlatformException(code: 'FAILED', message: 'Không thể xóa.');
      }
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Xóa lời nhắc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa'));
    await tester.pumpAndSettle();
    expect(find.text('Không thể xóa.'), findsOneWidget);
    expect(find.text('Uống nước'), findsOneWidget);
  });

  testWidgets('lỗi tải có thể thử lại và danh sách rỗng được hiển thị', (
    tester,
  ) async {
    var failed = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (failed)
        throw PlatformException(code: 'FAILED', message: 'Không thể tải.');
      return [];
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Không thể tải.'), findsOneWidget);
    failed = false;
    await tester.tap(find.byTooltip('Làm mới'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có lời nhắc nào.'), findsOneWidget);
  });
}
