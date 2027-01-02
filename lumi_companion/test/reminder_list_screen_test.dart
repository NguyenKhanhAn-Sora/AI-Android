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
      if (call.method == 'listReminders') {
        return reminders
            .map((reminder) => {...reminder, 'days': <int>[], 'parentId': 0})
            .toList();
      }
      if (call.method == 'deleteReminder') {
        deleted.add(call.arguments as int);
        reminders.removeWhere((reminder) => reminder['id'] == call.arguments);
      }
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    expect(find.text('15:05 · 3/1/2027 · Đang chờ · Một lần'), findsOneWidget);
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
            'days': <int>[],
            'parentId': 0,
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

  testWidgets('sửa ngày lặp gửi đúng lịch và không xóa lời nhắc', (
    tester,
  ) async {
    final now = DateTime.now();
    final future = now.add(const Duration(hours: 3));
    Map<dynamic, dynamic>? edited;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') {
        return [
          {
            'id': 42,
            'content': 'Uống nước',
            'triggerAt': future.millisecondsSinceEpoch,
            'state': 'scheduled',
            'days': [1, 3],
            'parentId': 0,
          },
        ];
      }
      if (call.method == 'editReminder') edited = call.arguments as Map;
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chỉnh sửa lời nhắc'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'T2'));
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(edited?['id'], 42);
    expect(edited?['days'], [3]);
    final result = DateTime.fromMillisecondsSinceEpoch(
      edited!['triggerAt'] as int,
    );
    expect(result.weekday, 3);
    expect(result.hour, future.hour);
    expect(result.minute, future.minute);
    expect(find.text('Uống nước'), findsOneWidget);
  });

  testWidgets('đổi ngày lời nhắc một lần trong danh sách', (tester) async {
    final now = DateTime.now();
    final original = DateTime(now.year, now.month, now.day + 5, 12, 30);
    final targetDay = original.day == 1 ? 2 : original.day - 1;
    Map<dynamic, dynamic>? edited;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') {
        return [
          {
            'id': 12,
            'content': 'Nghỉ ngơi',
            'triggerAt': original.millisecondsSinceEpoch,
            'state': 'scheduled',
            'days': <int>[],
            'parentId': 0,
          },
        ];
      }
      if (call.method == 'editReminder') edited = call.arguments as Map;
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chỉnh sửa lời nhắc'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Ngày ${original.day}/${original.month}/${original.year}'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('$targetDay').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(edited?['id'], 12);
    expect(edited?['days'], isEmpty);
    expect(
      DateTime.fromMillisecondsSinceEpoch(edited!['triggerAt'] as int),
      DateTime(original.year, original.month, targetDay, 12, 30),
    );
  });

  testWidgets('đổi một lần sang mỗi ngày rồi đổi lại một lần', (tester) async {
    final now = DateTime.now();
    final clock = now.add(const Duration(hours: 3));
    final initial = DateTime(
      now.year,
      now.month,
      now.day + 5,
      clock.hour,
      clock.minute,
    );
    final reminder = <String, Object>{
      'id': 42,
      'content': 'Uống nước',
      'triggerAt': initial.millisecondsSinceEpoch,
      'state': 'scheduled',
      'days': <int>[],
      'parentId': 0,
    };
    final edits = <Map>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') return [reminder];
      if (call.method == 'editReminder') {
        final args = call.arguments as Map;
        edits.add(args);
        reminder['days'] = List<int>.from(args['days'] as List);
        reminder['triggerAt'] = args['triggerAt'] as int;
      }
      return null;
    });

    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chỉnh sửa lời nhắc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Một lần').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mỗi ngày').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(edits.single['days'], [1, 2, 3, 4, 5, 6, 7]);
    expect(find.textContaining('Mỗi ngày'), findsOneWidget);

    await tester.tap(find.byTooltip('Chỉnh sửa lời nhắc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mỗi ngày').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Một lần').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Ngày '), findsOneWidget);
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(edits.last['days'], isEmpty);
    expect(find.textContaining('Một lần'), findsOneWidget);
  });

  testWidgets('chọn thứ cụ thể phải có ít nhất một ngày', (tester) async {
    final initial = DateTime.now().add(const Duration(hours: 3));
    Map? edited;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') {
        return [
          {
            'id': 9,
            'content': 'Uống nước',
            'triggerAt': initial.millisecondsSinceEpoch,
            'state': 'scheduled',
            'days': <int>[],
            'parentId': 0,
          },
        ];
      }
      if (call.method == 'editReminder') edited = call.arguments as Map;
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chỉnh sửa lời nhắc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Một lần').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chọn các thứ trong tuần').last);
    await tester.pumpAndSettle();
    final chips = [
      'T2',
      'T3',
      'T4',
      'T5',
      'T6',
      'T7',
      'CN',
    ].map((day) => find.widgetWithText(FilterChip, day)).toList();
    final positions = chips.map(tester.getRect).toList();
    await tester.tap(chips[0]);
    await tester.pumpAndSettle();
    await tester.tap(chips[2]);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(chips[0]).selected, isTrue);
    expect(tester.widget<FilterChip>(chips[0]).showCheckmark, isFalse);
    expect(chips.map(tester.getRect).toList(), positions);
    await tester.tap(chips[0]);
    await tester.pumpAndSettle();
    await tester.tap(chips[2]);
    await tester.pumpAndSettle();
    expect(chips.map(tester.getRect).toList(), positions);
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(edited, isNull);
    expect(find.text('Chọn ít nhất một ngày lặp.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilterChip, 'T2'));
    await tester.tap(find.widgetWithText(FilterChip, 'T4'));
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(edited?['days'], [1, 3]);
  });

  testWidgets('không đổi tần suất khi Android báo lỗi lưu', (tester) async {
    final time = DateTime.now().add(const Duration(hours: 3));
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') {
        return [
          {
            'id': 5,
            'content': 'Uống nước',
            'triggerAt': time.millisecondsSinceEpoch,
            'state': 'scheduled',
            'days': <int>[],
            'parentId': 0,
          },
        ];
      }
      if (call.method == 'editReminder') {
        throw PlatformException(code: 'FAILED', message: 'Không thể lưu.');
      }
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chỉnh sửa lời nhắc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Một lần').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mỗi ngày').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Không thể lưu.'), findsOneWidget);
    expect(find.textContaining('Một lần'), findsOneWidget);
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
