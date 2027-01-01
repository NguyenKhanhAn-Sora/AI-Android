import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:lumi_companion/models/lumi_emotion.dart';
import 'package:lumi_companion/services/gemini_service.dart';
import 'package:lumi_companion/services/memory_service.dart';
import 'package:lumi_companion/services/preferences_service.dart';

class VoiceConversation {
  VoiceConversation({
    required this.initialize,
    required this.reply,
    required this.save,
    required this.channel,
  });

  final Future<void> Function() initialize;
  final Future<String> Function(String) reply;
  final Future<void> Function(String, String) save;
  final MethodChannel channel;
  bool _active = false;
  bool _processing = false;

  Future<void> handleCall(MethodCall call) async {
    if (call.method == 'stopped') {
      _active = false;
      return;
    }
    if (call.method == 'start') {
      if (_active) return;
      _active = true;
      try {
        await initialize();
        if (_active) await channel.invokeMethod<void>('listen');
      } catch (error) {
        await _fail(error);
      }
    } else if (call.method == 'recognized') {
      if (!_active || _processing) return;
      final text = call.arguments;
      if (text is! String || text.trim().isEmpty) {
        await _fail(StateError('Không nhận được lời nói.'));
        return;
      }
      _processing = true;
      try {
        final response = await reply(text).timeout(const Duration(seconds: 45));
        if (!_active) return;
        try {
          await save(text, response);
        } catch (error) {
          if (_active) {
            await channel.invokeMethod<void>(
              'warning',
              'Không thể lưu lượt trò chuyện vừa rồi.',
            );
          }
        }
        if (!_active) return;
        await channel.invokeMethod<void>('speak', response);
        if (_active) await channel.invokeMethod<void>('listen');
      } catch (error) {
        await _fail(error);
      } finally {
        _processing = false;
      }
    }
  }

  Future<void> _fail(Object error) async {
    if (!_active) return;
    _active = false;
    final message = error is PlatformException
        ? error.message ?? 'Không thể tiếp tục đối thoại.'
        : 'Không thể tiếp tục đối thoại. Kiểm tra API key, mạng và hạn mức Gemini.';
    try {
      await channel.invokeMethod<void>('failed', message);
    } on PlatformException catch (failure) {
      debugPrint('Không thể báo lỗi đối thoại: ${failure.code}');
    } on MissingPluginException {
      debugPrint('Không thể báo lỗi đối thoại: thiếu kênh Android.');
    }
  }
}

void startVoiceConversation() {
  const channel = MethodChannel(
    'com.example.lumi_companion/voice_conversation',
  );
  GeminiService? gemini;
  final conversation = VoiceConversation(
    channel: channel,
    initialize: () async {
      final key = await PreferencesService.getApiKey();
      if (key == null || key.trim().isEmpty) {
        throw StateError('Chưa thiết lập API key.');
      }
      final profile = await PreferencesService.getUserProfile();
      final memory = await MemoryService.buildUserContext();
      final history = await PreferencesService.getChatHistory();
      final service = GeminiService(apiKey: key);
      await service.initializeChat(
        userProfile: profile,
        userMemory: memory,
        recentHistory: history,
      );
      gemini = service;
    },
    reply: (text) => gemini!.sendMessage(text),
    save: (text, response) => PreferencesService.saveChatMessage(
      userMessage: text,
      aiResponse: response,
      emotion: EmotionDetector.detectFromText(response).name,
    ),
  );
  channel.setMethodCallHandler(conversation.handleCall);
  channel.invokeMethod<void>('ready').catchError((Object error) {
    debugPrint('Không thể khởi động kênh đối thoại: $error');
  });
}
