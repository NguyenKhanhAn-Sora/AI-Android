import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/services/alarm_service.dart';
import 'package:lumi_companion/services/reminder_service.dart';
import 'package:lumi_companion/services/voice_conversation.dart';
import 'package:lumi_companion/models/animated_reply.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/voice_conversation');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  group('nhắc việc', () {
    final now = DateTime(2027, 1, 3, 14);
    final draft = ReminderDraft(
      content: 'uống nước',
      time: DateTime(2027, 1, 3, 15),
    );

    test('xác nhận nêu ngày lặp và chuyển lịch sang Android', () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });
      final reminder = ReminderDraft(
        content: 'uống nước',
        time: DateTime(2027, 1, 4, 8),
        days: [1, 3],
      );
      final voice = VoiceConversation(
        initialize: () async {},
        reply: (_) async => fail('Không gửi dưới dạng chat thường'),
        save: (_, _) async {},
        channel: channel,
        now: () => now,
        interpretReminder: (_, _) async =>
            ReminderIntent(ReminderIntentKind.set, reminder: reminder),
      );
      await voice.handleCall(const MethodCall('start'));
      await voice.handleCall(
        const MethodCall('recognized', 'nhắc uống nước thứ hai và thứ tư'),
      );
      expect(calls.where((call) => call.method == 'scheduleReminder'), isEmpty);
      expect(
        calls.where((call) => call.method == 'speak').last.arguments,
        contains('thứ 2, thứ 4'),
      );
      await voice.handleCall(const MethodCall('recognized', 'đồng ý'));
      expect(
        calls
            .singleWhere((call) => call.method == 'scheduleReminder')
            .arguments,
        reminder.toPlatformArguments(),
      );
    });

    test('hỏi rõ và chỉ lên lịch sau khi xác nhận', () async {
      final calls = <MethodCall>[];
      final requests = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });
      final voice = VoiceConversation(
        initialize: () async {},
        reply: (_) async => fail('Không được trả lời như chat thường'),
        save: (_, _) async {},
        channel: channel,
        now: () => now,
        interpretReminder: (text, _) async {
          requests.add(text);
          return requests.length == 1
              ? const ReminderIntent(ReminderIntentKind.clarify)
              : ReminderIntent(ReminderIntentKind.set, reminder: draft);
        },
      );
      await voice.handleCall(const MethodCall('start'));
      await voice.handleCall(const MethodCall('recognized', 'nhắc uống nước'));
      await voice.handleCall(const MethodCall('recognized', '3 giờ chiều'));
      await voice.handleCall(const MethodCall('recognized', 'chưa chắc'));
      expect(calls.where((call) => call.method == 'scheduleReminder'), isEmpty);
      expect(requests.last, contains('nhắc uống nước'));
      expect(requests.last, contains('3 giờ chiều'));
      await voice.handleCall(const MethodCall('recognized', 'đồng ý'));
      expect(
        calls
            .singleWhere((call) => call.method == 'scheduleReminder')
            .arguments,
        draft.toPlatformArguments(),
      );
      expect(
        calls.where((call) => call.method == 'speak').last.arguments,
        contains('đã lên lịch'),
      );
    });

    test('hủy và từ chối quyền không báo đã đặt', () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'scheduleReminder') {
          throw PlatformException(
            code: 'PERMISSION',
            message: 'Cần bật thông báo.',
          );
        }
        return null;
      });
      final voice = VoiceConversation(
        initialize: () async {},
        reply: (_) async => 'Chào cậu',
        save: (_, _) async {},
        channel: channel,
        now: () => now,
        interpretReminder: (_, _) async =>
            ReminderIntent(ReminderIntentKind.set, reminder: draft),
      );
      await voice.handleCall(const MethodCall('start'));
      await voice.handleCall(const MethodCall('recognized', 'nhắc uống nước'));
      await voice.handleCall(const MethodCall('recognized', 'hủy'));
      expect(calls.where((call) => call.method == 'scheduleReminder'), isEmpty);
      await voice.handleCall(const MethodCall('recognized', 'nhắc uống nước'));
      await voice.handleCall(const MethodCall('recognized', 'đồng ý'));
      expect(
        calls.where((call) => call.method == 'scheduleReminder'),
        hasLength(1),
      );
      expect(
        calls.where((call) => call.method == 'speak').last.arguments,
        'Cần bật thông báo.',
      );
    });

    test('dừng khi đang phân tích không lưu hoặc lên lịch', () async {
      final pending = Completer<ReminderIntent>();
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });
      final voice = VoiceConversation(
        initialize: () async {},
        reply: (_) async => fail('Không trả lời sau khi dừng'),
        save: (_, _) async => fail('Không lưu sau khi dừng'),
        channel: channel,
        now: () => now,
        interpretReminder: (_, _) => pending.future,
      );
      await voice.handleCall(const MethodCall('start'));
      final turn = voice.handleCall(
        const MethodCall('recognized', 'nhắc uống nước'),
      );
      await voice.handleCall(const MethodCall('stopped'));
      pending.complete(ReminderIntent(ReminderIntentKind.set, reminder: draft));
      await turn;
      expect(calls.map((call) => call.method), ['listen']);
    });

    test('không lên lịch nếu thời gian quá gần khi xác nhận', () async {
      final calls = <MethodCall>[];
      var current = now;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });
      final voice = VoiceConversation(
        initialize: () async {},
        reply: (_) async => 'Chào cậu',
        save: (_, _) async {},
        channel: channel,
        now: () => current,
        interpretReminder: (_, _) async =>
            ReminderIntent(ReminderIntentKind.set, reminder: draft),
      );
      await voice.handleCall(const MethodCall('start'));
      await voice.handleCall(const MethodCall('recognized', 'nhắc uống nước'));
      current = DateTime(2027, 1, 3, 14, 59);
      await voice.handleCall(const MethodCall('recognized', 'đồng ý'));
      expect(calls.where((call) => call.method == 'scheduleReminder'), isEmpty);
      expect(
        calls.where((call) => call.method == 'speak').last.arguments,
        contains('quá gần'),
      );
    });
  });

  test('tự nghe tiếp sau khi trả lời và đọc xong', () async {
    final calls = <String>[];
    final spoken = Completer<void>();
    final saved = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'speak') await spoken.future;
      return null;
    });

    final voice = VoiceConversation(
      initialize: () async {},
      reply: (text) async => 'Chào cậu',
      save: (text, response) async => saved.add('$text|$response'),
      channel: channel,
    );
    await voice.handleCall(const MethodCall('start'));
    final turn = voice.handleCall(const MethodCall('recognized', 'Xin chào'));
    await Future<void>.delayed(Duration.zero);
    expect(saved, ['Xin chào|Chào cậu']);
    expect(calls, ['listen', 'speak']);
    spoken.complete();
    await turn;
    expect(calls, ['listen', 'speak', 'listen']);
  });

  test('gửi biểu cảm riêng, chỉ đọc và lưu nội dung câu trả lời', () async {
    final calls = <MethodCall>[];
    final saved = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    const reply = AnimatedReply(
      text: 'Sao cậu buồn thế?',
      expression: 'nervous',
      motion: 'Tilt',
    );
    final voice = VoiceConversation(
      initialize: () async {},
      reply: (_) async => reply.text,
      animationForReply: () => reply,
      save: (_, response) async => saved.add(response),
      channel: channel,
    );
    await voice.handleCall(const MethodCall('start'));
    await voice.handleCall(const MethodCall('recognized', 'Hôm nay mình buồn'));
    expect(calls.map((call) => call.method), [
      'listen',
      'animation',
      'speak',
      'listen',
    ]);
    expect(calls[1].arguments, {'expression': 'nervous', 'motion': 'Tilt'});
    expect(calls[2].arguments, reply.text);
    expect(saved, [reply.text]);
  });

  test('dừng trong lúc trả lời không tự bật lại micro', () async {
    final calls = <String>[];
    final response = Completer<String>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
    final voice = VoiceConversation(
      initialize: () async {},
      reply: (_) => response.future,
      save: (_, _) async => fail('Không lưu sau khi đã dừng'),
      channel: channel,
    );
    await voice.handleCall(const MethodCall('start'));
    final turn = voice.handleCall(const MethodCall('recognized', 'Xin chào'));
    await voice.handleCall(const MethodCall('stopped'));
    response.complete('Chào cậu');
    await turn;
    expect(calls, ['listen']);
  });

  test('báo lỗi lưu nhưng vẫn đọc câu trả lời', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
    final voice = VoiceConversation(
      initialize: () async {},
      reply: (_) async => 'Chào cậu',
      save: (_, _) async => throw StateError('Lỗi cơ sở dữ liệu'),
      channel: channel,
    );
    await voice.handleCall(const MethodCall('start'));
    await voice.handleCall(const MethodCall('recognized', 'Xin chào'));
    expect(calls, ['listen', 'warning', 'speak', 'listen']);
  });

  test('lỗi Gemini dừng phiên thay vì nghe lại', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
    final voice = VoiceConversation(
      initialize: () async {},
      reply: (_) async => throw StateError('Lỗi mạng'),
      save: (_, _) async {},
      channel: channel,
    );
    await voice.handleCall(const MethodCall('start'));
    await voice.handleCall(const MethodCall('recognized', 'Xin chào'));
    expect(calls, ['listen', 'failed']);
  });

  test('chỉ mở Đồng hồ sau khi người dùng xác nhận', () async {
    final calls = <MethodCall>[];
    final saved = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    final voice = VoiceConversation(
      initialize: () async {},
      reply: (_) async => fail('Không gửi yêu cầu báo thức như chat thường'),
      save: (text, response) async => saved.add('$text|$response'),
      channel: channel,
      now: () => DateTime(2027, 1, 2, 20),
      interpretAlarm: (_, _) async => AlarmIntent(
        AlarmIntentKind.set,
        alarm: AlarmDraft(
          hour: 6,
          minute: 30,
          days: [],
          date: DateTime(2027, 1, 3),
        ),
      ),
    );
    await voice.handleCall(const MethodCall('start'));
    await voice.handleCall(
      const MethodCall('recognized', 'Đặt báo thức 6 giờ 30 sáng mai'),
    );
    expect(calls.where((call) => call.method == 'openAlarm'), isEmpty);
    expect(calls.last.method, 'listen');
    expect(saved.single, contains('6 giờ'));

    await voice.handleCall(const MethodCall('recognized', 'đồng ý'));
    final alarm = calls.singleWhere((call) => call.method == 'openAlarm');
    expect(alarm.arguments, {
      'hour': 6,
      'minute': 30,
      'days': <int>[],
      'date': '2027-01-03',
    });
    expect(saved.last, contains('sẽ gửi yêu cầu đặt báo thức'));
    expect(saved.last, isNot(contains('đã đặt báo thức')));
    expect(calls.last.method, 'openAlarm');
  });

  test('hủy hoặc trả lời không rõ không mở báo thức', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    final voice = VoiceConversation(
      initialize: () async {},
      reply: (_) async => 'Chào cậu',
      save: (_, _) async {},
      channel: channel,
      now: () => DateTime(2027, 1, 2, 20),
      interpretAlarm: (_, _) async => AlarmIntent(
        AlarmIntentKind.set,
        alarm: AlarmDraft(
          hour: 7,
          minute: 0,
          days: [],
          date: DateTime(2027, 1, 3),
        ),
      ),
    );
    await voice.handleCall(const MethodCall('start'));
    await voice.handleCall(const MethodCall('recognized', 'đặt báo thức'));
    await voice.handleCall(const MethodCall('recognized', 'không chắc'));
    await voice.handleCall(const MethodCall('recognized', 'hủy'));
    expect(calls.where((call) => call.method == 'openAlarm'), isEmpty);
    expect(
      calls.where((call) => call.method == 'speak').last.arguments,
      contains('hủy'),
    );
  });

  test(
    'không mở báo thức khi ngày không phải lần báo thức tiếp theo',
    () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });
      final voice = VoiceConversation(
        initialize: () async {},
        reply: (_) async => 'Chào cậu',
        save: (_, _) async {},
        channel: channel,
        now: () => DateTime(2027, 1, 2, 2),
        interpretAlarm: (_, _) async => AlarmIntent(
          AlarmIntentKind.set,
          alarm: AlarmDraft(
            hour: 6,
            minute: 30,
            days: [],
            date: DateTime(2027, 1, 3),
          ),
        ),
      );
      await voice.handleCall(const MethodCall('start'));
      await voice.handleCall(
        const MethodCall('recognized', 'báo thức 6 giờ 30 sáng mai'),
      );
      expect(calls.where((call) => call.method == 'openAlarm'), isEmpty);
      expect(
        calls.where((call) => call.method == 'speak').single.arguments,
        contains('chưa thể đặt đúng ngày'),
      );
    },
  );

  test(
    'dừng trong lúc phân tích báo thức không đề nghị hoặc mở Đồng hồ',
    () async {
      final calls = <MethodCall>[];
      final pending = Completer<AlarmIntent>();
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });
      final voice = VoiceConversation(
        initialize: () async {},
        reply: (_) async => fail('Không được trả lời sau khi dừng'),
        save: (_, _) async => fail('Không được lưu sau khi dừng'),
        channel: channel,
        now: () => DateTime(2027, 1, 2, 20),
        interpretAlarm: (_, _) => pending.future,
      );
      await voice.handleCall(const MethodCall('start'));
      final turn = voice.handleCall(
        const MethodCall('recognized', 'đặt báo thức'),
      );
      await voice.handleCall(const MethodCall('stopped'));
      pending.complete(
        AlarmIntent(
          AlarmIntentKind.set,
          alarm: AlarmDraft(
            hour: 7,
            minute: 0,
            days: [],
            date: DateTime(2027, 1, 3),
          ),
        ),
      );
      await turn;
      expect(calls.map((call) => call.method), ['listen']);
    },
  );

  test('không mở Đồng hồ nếu giờ đã quá gần khi xác nhận', () async {
    final calls = <MethodCall>[];
    var time = DateTime(2027, 1, 3, 6, 25);
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    final voice = VoiceConversation(
      initialize: () async {},
      reply: (_) async => 'Chào cậu',
      save: (_, _) async {},
      channel: channel,
      now: () => time,
      interpretAlarm: (_, _) async => AlarmIntent(
        AlarmIntentKind.set,
        alarm: AlarmDraft(
          hour: 6,
          minute: 30,
          days: [],
          date: DateTime(2027, 1, 3),
        ),
      ),
    );
    await voice.handleCall(const MethodCall('start'));
    await voice.handleCall(const MethodCall('recognized', 'đặt báo thức'));
    time = DateTime(2027, 1, 3, 6, 29, 30);
    await voice.handleCall(const MethodCall('recognized', 'đồng ý'));
    expect(calls.where((call) => call.method == 'openAlarm'), isEmpty);
    expect(
      calls.where((call) => call.method == 'speak').last.arguments,
      contains('quá gần'),
    );
  });

  test('báo lỗi Đồng hồ và tiếp tục nghe khi Android không mở được', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'openAlarm') {
        throw PlatformException(
          code: 'ALARM_UNAVAILABLE',
          message: 'Không tìm thấy Đồng hồ.',
        );
      }
      return null;
    });
    final voice = VoiceConversation(
      initialize: () async {},
      reply: (_) async => 'Chào cậu',
      save: (_, _) async {},
      channel: channel,
      now: () => DateTime(2027, 1, 2, 20),
      interpretAlarm: (_, _) async => AlarmIntent(
        AlarmIntentKind.set,
        alarm: AlarmDraft(
          hour: 7,
          minute: 0,
          days: [],
          date: DateTime(2027, 1, 3),
        ),
      ),
    );
    await voice.handleCall(const MethodCall('start'));
    await voice.handleCall(const MethodCall('recognized', 'đặt báo thức'));
    await voice.handleCall(const MethodCall('recognized', 'đồng ý'));
    expect(
      calls.where((call) => call.method == 'speak').last.arguments,
      'Không tìm thấy Đồng hồ.',
    );
    expect(calls.last.method, 'listen');
  });

  test('giữ yêu cầu báo thức khi người dùng bổ sung giờ ở lượt sau', () async {
    final calls = <MethodCall>[];
    final requests = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    final voice = VoiceConversation(
      initialize: () async {},
      reply: (_) async => fail('Không được bỏ qua yêu cầu báo thức'),
      save: (_, _) async {},
      channel: channel,
      now: () => DateTime(2027, 1, 2, 20),
      interpretAlarm: (text, _) async {
        requests.add(text);
        if (requests.length == 1) {
          return const AlarmIntent(AlarmIntentKind.clarify);
        }
        return AlarmIntent(
          AlarmIntentKind.set,
          alarm: AlarmDraft(
            hour: 7,
            minute: 0,
            days: [],
            date: DateTime(2027, 1, 3),
          ),
        );
      },
    );
    await voice.handleCall(const MethodCall('start'));
    await voice.handleCall(const MethodCall('recognized', 'đặt báo thức'));
    await voice.handleCall(const MethodCall('recognized', '7 giờ sáng mai'));
    expect(requests.last, contains('đặt báo thức'));
    expect(requests.last, contains('7 giờ sáng mai'));
    expect(calls.where((call) => call.method == 'openAlarm'), isEmpty);
    await voice.handleCall(const MethodCall('recognized', 'đồng ý'));
    expect(calls.where((call) => call.method == 'openAlarm'), hasLength(1));
  });
}
