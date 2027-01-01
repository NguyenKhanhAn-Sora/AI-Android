import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/models/user_profile.dart';
import 'package:lumi_companion/screens/chat_screen.dart';
import 'package:lumi_companion/screens/overlay_chat_screen.dart';
import 'package:lumi_companion/services/database_service.dart';
import 'package:lumi_companion/services/gemini_service.dart';
import 'package:sqflite/sqflite.dart';

class FakeGemini extends GeminiService {
  FakeGemini() : super(apiKey: 'fake-key');

  bool fail = false;
  List<Map<String, dynamic>> receivedHistory = [];

  @override
  Future<void> initializeChat({
    UserProfile? userProfile,
    Map<String, dynamic>? userMemory,
    List<Map<String, dynamic>> recentHistory = const [],
  }) async {
    receivedHistory = recentHistory;
  }

  @override
  Future<String> sendMessage(
    String userMessage, {
    String? systemContext,
  }) async {
    if (fail) throw StateError('Mất kết nối thử nghiệm');
    return 'Chào cậu từ Lumi!';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  databaseFactory = databaseFactorySqflitePlugin;
  const database = MethodChannel('com.tekartik.sqflite');
  const battery = MethodChannel('dev.fluttercommunity.plus/battery');
  const secure = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  const overlay = MethodChannel('com.example.lumi_companion/overlay_chat');
  const speech = MethodChannel('com.example.lumi_companion/speech_input');
  const tts = MethodChannel('flutter_tts');

  testWidgets('chưa có API key vẫn có thể thu nhỏ chat nổi', (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var minimized = false;
    messenger.setMockMethodCallHandler(secure, (call) async => null);
    messenger.setMockMethodCallHandler(overlay, (call) async {
      if (call.method == 'minimize') {
        minimized = true;
        return null;
      }
      throw MissingPluginException(call.method);
    });
    await tester.pumpWidget(const OverlayChatApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('thêm Gemini API key'), findsOneWidget);
    await tester.tap(find.byTooltip('Thu nhỏ'));
    await tester.pump();
    expect(minimized, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    messenger.setMockMethodCallHandler(secure, null);
    messenger.setMockMethodCallHandler(overlay, null);
  });

  testWidgets('chat nổi tải lịch sử, giữ bản nháp khi lỗi và lưu câu trả lời', (
    tester,
  ) async {
    final history = <Map<String, dynamic>>[
      {
        'userMessage': 'Tin nhắn cũ',
        'aiResponse': 'Trả lời cũ',
        'emotion': 'happy',
        'timestamp': '2027-01-01T00:00:00.000',
      },
    ];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var speechCalls = 0;
    var speechFails = false;
    String? speechResult = 'xin chào Lumi';
    messenger.setMockMethodCallHandler(speech, (call) async {
      speechCalls++;
      if (speechFails) {
        throw PlatformException(code: 'SPEECH_ERROR', message: 'Thử lại micro');
      }
      return speechResult;
    });
    messenger.setMockMethodCallHandler(tts, (call) async {
      if (call.method == 'setLanguage') return 0;
      return 1;
    });
    messenger.setMockMethodCallHandler(battery, (call) async {
      if (call.method == 'getBatteryLevel') return 80;
      if (call.method == 'getBatteryState') return 'discharging';
      throw MissingPluginException(call.method);
    });
    messenger.setMockMethodCallHandler(database, (call) async {
      switch (call.method) {
        case 'getDatabasesPath':
          return '/databases';
        case 'openDatabase':
          return 1;
        case 'query':
          final sql = call.arguments['sql'] as String;
          if (sql == 'PRAGMA user_version') {
            return [
              {'user_version': 1},
            ];
          }
          if (sql.contains('chat_history')) return history.reversed.toList();
          return [
            {
              'userName': 'Bạn',
              'lumiNickname': 'Lumi',
              'pronouns': 'cậu',
              'lumiPersonality': 'dễ thương',
              'userHobbies': '',
              'isSetupComplete': 1,
              'createdAt': '2027-01-01T00:00:00.000',
            },
          ];
        case 'insert':
          final values = call.arguments['arguments'] as List;
          history.add({
            'userMessage': values[0],
            'aiResponse': values[1],
            'emotion': values[2],
            'timestamp': values[3],
          });
          return history.length;
        case 'execute':
        case 'closeDatabase':
          return null;
      }
      throw MissingPluginException(call.method);
    });

    final fake = FakeGemini();
    final voiceEvents = StreamController<Map<String, String?>>.broadcast();
    var minimized = false;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          apiKey: 'fake-key',
          compact: true,
          geminiService: fake,
          voiceEvents: voiceEvents.stream,
          onMinimize: () => minimized = true,
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(fake.receivedHistory.single['userMessage'], 'Tin nhắn cũ');
    expect(find.text('Tin nhắn cũ'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Bản nháp');
    await tester.tap(find.byTooltip('Nhập bằng giọng nói'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Hủy'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(speechCalls, 0);
    await tester.tap(find.byTooltip('Nhập bằng giọng nói'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Tiếp tục'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(speechCalls, 1);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Bản nháp xin chào Lumi',
    );
    expect(history, hasLength(1));
    speechResult = null;
    await tester.tap(find.byTooltip('Nhập bằng giọng nói'));
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Bản nháp xin chào Lumi',
    );
    speechFails = true;
    await tester.tap(find.byTooltip('Nhập bằng giọng nói'));
    await tester.pump();
    expect(find.text('Thử lại micro'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Bản nháp xin chào Lumi',
    );
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    await tester.pump(const Duration(milliseconds: 300));

    fake.fail = true;
    await tester.enterText(find.byType(TextField), 'Tin thử');
    await tester.tap(find.byIcon(Icons.send));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Không thể gửi tin nhắn'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Tin thử',
    );
    expect(history, hasLength(1));

    fake.fail = false;
    await tester.tap(find.byTooltip('Bật giọng nói'));
    await tester.tap(find.byIcon(Icons.send));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Chào cậu từ Lumi!'), findsOneWidget);
    expect(history.last['userMessage'], 'Tin thử');
    expect(history.last['aiResponse'], 'Chào cậu từ Lumi!');
    expect(find.text('Tin thử'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    expect(find.textContaining('Không thể đọc câu trả lời'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Nháp chưa gửi');
    voiceEvents.add({'type': 'started'});
    voiceEvents.add({'type': 'user', 'text': 'Lời nói thử'});
    voiceEvents.add({'type': 'assistant', 'text': 'Đáp lời thử'});
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(find.text('Lời nói thử'), findsOneWidget);
    expect(find.text('Đáp lời thử'), findsOneWidget);
    expect(
      await tester
          .state<ChatScreenState>(find.byType(ChatScreen))
          .prepareForVoice(),
      isFalse,
    );
    voiceEvents.add({'type': 'ended'});
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Nháp chưa gửi',
    );

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(380, 420);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.getBottomLeft(find.byType(TextField)).dy, lessThan(420));
    expect(
      tester.getBottomLeft(find.byTooltip('Gửi tin nhắn')).dy,
      lessThan(420),
    );

    tester.view.physicalSize = const Size(380, 560);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.getBottomLeft(find.byType(TextField)).dy, lessThan(560));
    await tester.tap(find.byTooltip('Thu nhỏ'));
    expect(minimized, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await voiceEvents.close();
    await DatabaseService().closeDatabase();
    messenger.setMockMethodCallHandler(database, null);
    messenger.setMockMethodCallHandler(battery, null);
    messenger.setMockMethodCallHandler(speech, null);
    messenger.setMockMethodCallHandler(tts, null);
  });
}
