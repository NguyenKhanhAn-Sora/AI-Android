import 'dart:async';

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

  testWidgets('tạo lời nhắc một lần và làm mới danh sách', (tester) async {
    final reminders = <Map<String, Object>>[];
    final requests = <Map>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') return reminders;
      if (call.method == 'createReminder') {
        final args = call.arguments as Map;
        requests.add(args);
        reminders.add({
          'id': 1,
          'content': args['content'] as String,
          'triggerAt': args['triggerAt'] as int,
          'days': List<int>.from(args['days'] as List),
          'state': 'scheduled',
          'parentId': 0,
        });
      }
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(requests, isEmpty);
    expect(
      find.text('Nhập nội dung lời nhắc, tối đa 120 ký tự.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), '  Uống   nước  ');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(1));
    expect(requests.single['content'], 'Uống nước');
    expect(requests.single['days'], isEmpty);
    final target = DateTime.fromMillisecondsSinceEpoch(
      requests.single['triggerAt'] as int,
    );
    expect(
      target.isAfter(DateTime.now().add(const Duration(minutes: 1))),
      isTrue,
    );
    expect(find.text('Uống nước'), findsOneWidget);
  });

  testWidgets('tạo lịch lặp, giữ nội dung khi thiếu quyền và có thể thử lại', (
    tester,
  ) async {
    final requests = <Map>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') return [];
      if (call.method == 'createReminder') {
        requests.add(call.arguments as Map);
        if (requests.length == 1) {
          throw PlatformException(
            code: 'PERMISSION',
            message: 'Cần bật thông báo.',
          );
        }
      }
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Uống nước');
    await tester.tap(find.text('Một lần').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chọn các thứ trong tuần').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Chọn ít nhất một ngày lặp.'), findsOneWidget);
    expect(requests, isEmpty);
    await tester.tap(find.widgetWithText(FilterChip, 'T2'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'T4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Cần bật thông báo.'), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      'Uống nước',
    );
    expect(requests.single['days'], [1, 3]);
    final target = DateTime.fromMillisecondsSinceEpoch(
      requests.single['triggerAt'] as int,
    );
    expect([1, 3], contains(target.weekday));
    expect(
      target.isAfter(DateTime.now().add(const Duration(minutes: 1))),
      isTrue,
    );
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(requests, hasLength(2));
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('chọn ngày và giờ khi tạo một lần', (tester) async {
    final now = DateTime.now();
    final initial = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute + 10,
    );
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    Map? request;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') return [];
      if (call.method == 'createReminder') request = call.arguments as Map;
      return null;
    });
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
        home: const ReminderListScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Nghỉ ngơi');
    await tester.tap(
      find.text('Ngày ${initial.day}/${initial.month}/${initial.year}'),
    );
    await tester.pumpAndSettle();
    if (initial.month != tomorrow.month || initial.year != tomorrow.year) {
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('${tomorrow.day}').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Giờ '));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final inputs = find.descendant(
      of: find.byType(TimePickerDialog),
      matching: find.byType(TextField),
    );
    expect(inputs, findsNWidgets(2));
    await tester.enterText(inputs.at(0), '07');
    await tester.enterText(inputs.at(1), '45');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(request?['days'], isEmpty);
    expect(
      DateTime.fromMillisecondsSinceEpoch(request!['triggerAt'] as int),
      DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 7, 45),
    );
  });

  testWidgets('hủy biểu mẫu không tạo lời nhắc', (tester) async {
    var calls = 0;
    var loads = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') {
        loads++;
        return [];
      }
      if (call.method == 'createReminder') calls++;
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Uống nước');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(loads, 1);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(loads, 2);
    expect(find.text('Chưa có lời nhắc nào.'), findsOneWidget);
  });

  testWidgets('không gửi hai yêu cầu khi đang tạo lời nhắc', (tester) async {
    final result = Completer<void>();
    var calls = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') return [];
      if (call.method == 'createReminder') {
        calls++;
        await result.future;
      }
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Uống nước');
    await tester.tap(find.text('Lưu'));
    await tester.pump();
    expect(calls, 1);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Đang lưu...'))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Hủy'))
          .onPressed,
      isNull,
    );
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(AlertDialog), findsOneWidget);
    result.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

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
    await tester.enterText(find.byType(TextField), 'Uống nước ấm');
    await tester.tap(find.widgetWithText(FilterChip, 'T2'));
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(edited?['id'], 42);
    expect(edited?['content'], 'Uống nước ấm');
    expect(edited?['scheduleChanged'], isTrue);
    expect(edited?['days'], [3]);
    final result = DateTime.fromMillisecondsSinceEpoch(
      edited!['triggerAt'] as int,
    );
    expect(result.weekday, 3);
    expect(result.hour, future.hour);
    expect(result.minute, future.minute);
    expect(find.text('Uống nước'), findsOneWidget);
  });

  testWidgets('chỉ sửa nội dung lời nhắc đã đến hạn hoặc sắp đến', (
    tester,
  ) async {
    for (final state in ['delivered', 'scheduled']) {
      final time = DateTime.now().add(
        state == 'delivered'
            ? const Duration(days: -2)
            : const Duration(seconds: 20),
      );
      final reminder = <String, Object>{
        'id': 42,
        'content': 'Uống nước',
        'triggerAt': time.millisecondsSinceEpoch,
        'state': state,
        'days': <int>[],
        'parentId': 0,
      };
      final requests = <Map>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'listReminders') return [reminder];
        if (call.method == 'editReminder') {
          final args = call.arguments as Map;
          requests.add(args);
          reminder['content'] = args['content'] as String;
        }
        return null;
      });
      await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Chỉnh sửa lời nhắc'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Uống nước',
      );
      if (state == 'delivered') {
        expect(
          find.text('Ngày ${time.day}/${time.month}/${time.year}'),
          findsOneWidget,
        );
        await tester.tap(
          find.text('Ngày ${time.day}/${time.month}/${time.year}'),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      await tester.enterText(find.byType(TextField), '  Uống  nước  ấm  ');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      expect(requests, [
        {'id': 42, 'content': 'Uống nước ấm', 'scheduleChanged': false},
      ]);
      expect(reminder['triggerAt'], time.millisecondsSinceEpoch);
      expect(reminder['state'], state);
      expect(find.text('Uống nước ấm'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('chỉ sửa nội dung lịch lặp, giữ các lượt nhắc trước', (
    tester,
  ) async {
    final time = DateTime.now().add(const Duration(days: 3));
    final reminders = <Map<String, Object>>[
      {
        'id': 7,
        'content': 'Uống nước',
        'triggerAt': time.millisecondsSinceEpoch,
        'state': 'scheduled',
        'days': [1, 3],
        'parentId': 0,
      },
      {
        'id': 8,
        'content': 'Uống nước',
        'triggerAt': time
            .subtract(const Duration(days: 1))
            .millisecondsSinceEpoch,
        'state': 'scheduled',
        'days': <int>[],
        'parentId': 7,
      },
    ];
    Map? request;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') return reminders;
      if (call.method == 'editReminder') {
        request = call.arguments as Map;
        reminders.first['content'] = request!['content'] as String;
      }
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chỉnh sửa lời nhắc'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Uống nước ấm');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(request, {
      'id': 7,
      'content': 'Uống nước ấm',
      'scheduleChanged': false,
    });
    expect(find.text('Uống nước ấm'), findsOneWidget);
    expect(find.text('Uống nước'), findsOneWidget);
  });

  testWidgets('không lưu nội dung trống hoặc khi hủy sửa', (tester) async {
    var edits = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') {
        return [
          {
            'id': 1,
            'content': 'Uống nước',
            'triggerAt': DateTime.now()
                .add(const Duration(hours: 2))
                .millisecondsSinceEpoch,
            'state': 'scheduled',
            'days': <int>[],
            'parentId': 0,
          },
        ];
      }
      if (call.method == 'editReminder') edits++;
      return null;
    });

    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chỉnh sửa lời nhắc'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nhập nội dung lời nhắc, tối đa 120 ký tự.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'Nội dung mới');
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(edits, 0);
    expect(find.text('Uống nước'), findsOneWidget);
    await tester.tap(find.byTooltip('Chỉnh sửa lời nhắc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(edits, 0);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('báo nội dung đã lưu nếu không cập nhật được thông báo', (
    tester,
  ) async {
    final reminder = <String, Object>{
      'id': 1,
      'content': 'Uống nước',
      'triggerAt': DateTime.now()
          .subtract(const Duration(minutes: 1))
          .millisecondsSinceEpoch,
      'state': 'delivered',
      'days': <int>[],
      'parentId': 0,
    };
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'listReminders') return [reminder];
      if (call.method == 'editReminder') {
        reminder['content'] = (call.arguments as Map)['content'] as String;
        throw PlatformException(
          code: 'REMINDER_NOTIFICATION_UPDATE',
          message: 'Đã lưu nội dung, nhưng không cập nhật được thông báo đang hiển thị.',
        );
      }
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: ReminderListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chỉnh sửa lời nhắc'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Uống nước ấm');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Đã lưu nội dung, nhưng không cập nhật được thông báo đang hiển thị.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Đóng'));
    await tester.pumpAndSettle();
    expect(find.text('Uống nước ấm'), findsOneWidget);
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
    await tester.enterText(find.byType(TextField), 'Uống nước ấm');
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
    expect(edited?['content'], 'Uống nước ấm');
    expect(edited?['scheduleChanged'], isTrue);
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
    await tester.enterText(find.byType(TextField), 'Uống nước ấm');
    await tester.tap(find.text('Một lần').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mỗi ngày').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Không thể lưu.'), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      'Uống nước ấm',
    );
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Một lần'), findsOneWidget);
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
