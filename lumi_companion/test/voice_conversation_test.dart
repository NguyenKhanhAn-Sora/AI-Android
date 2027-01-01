import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/services/voice_conversation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/voice_conversation');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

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
}
