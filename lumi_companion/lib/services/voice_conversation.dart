import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:lumi_companion/models/lumi_emotion.dart';
import 'package:lumi_companion/models/animated_reply.dart';
import 'package:lumi_companion/services/alarm_service.dart';
import 'package:lumi_companion/services/gemini_service.dart';
import 'package:lumi_companion/services/memory_service.dart';
import 'package:lumi_companion/services/preferences_service.dart';
import 'package:lumi_companion/services/reminder_service.dart';

class VoiceConversation {
  VoiceConversation({
    required this.initialize,
    required this.reply,
    required this.save,
    required this.channel,
    this.interpretAlarm,
    this.interpretReminder,
    this.animationForReply,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  final Future<void> Function() initialize;
  final Future<String> Function(String) reply;
  final Future<void> Function(String, String) save;
  final MethodChannel channel;
  final Future<AlarmIntent> Function(String, DateTime)? interpretAlarm;
  final Future<ReminderIntent> Function(String, DateTime)? interpretReminder;
  final AnimatedReply? Function()? animationForReply;
  final DateTime Function() now;
  bool _active = false;
  bool _processing = false;
  AlarmDraft? _pendingAlarm;
  String? _alarmClarification;
  ReminderDraft? _pendingReminder;
  String? _reminderClarification;

  static const _cancellations = {
    'hủy',
    'không',
    'không đồng ý',
    'không cần',
    'thôi',
    'hủy đi',
  };
  static const _confirmations = {
    'đồng ý',
    'xác nhận',
    'đúng',
    'đúng rồi',
    'được',
    'được rồi',
    'ừ',
    'vâng',
    'có',
    'ok',
    'ô kê',
  };

  Future<void> handleCall(MethodCall call) async {
    if (call.method == 'stopped') {
      _active = false;
      _pendingAlarm = null;
      _alarmClarification = null;
      _pendingReminder = null;
      _reminderClarification = null;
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
        ({String response, AlarmDraft? alarm})? alarmTurn;
        ({String response, ReminderDraft? reminder})? reminderTurn;
        try {
          if (_pendingReminder != null || _reminderClarification != null) {
            reminderTurn = await _handleReminder(text)
                .timeout(const Duration(seconds: 45));
          } else {
            alarmTurn = await _handleAlarm(text)
                .timeout(const Duration(seconds: 45));
            if (_active && alarmTurn == null) {
              reminderTurn = await _handleReminder(text)
                  .timeout(const Duration(seconds: 45));
            }
          }
        } on FormatException {
          if (_pendingReminder != null ||
              _reminderClarification != null ||
              ReminderInterpreter.mentionsReminder(text)) {
            reminderTurn = (
              response: 'Mình chưa hiểu chính xác lời nhắc. Cậu nói lại nội dung và thời gian nhé.',
              reminder: null,
            );
          } else {
            alarmTurn = (
              response: 'Mình chưa hiểu chính xác báo thức. Cậu nói lại giờ và ngày nhé.',
              alarm: null,
            );
          }
        }
        if (!_active) return;
        var response =
            alarmTurn?.response ??
            reminderTurn?.response ??
            await reply(text).timeout(const Duration(seconds: 45));
        if (!_active) return;
        final reminder = reminderTurn?.reminder;
        if (reminder != null) {
          if (!reminder.canScheduleAt(now())) {
            response =
                'Giờ nhắc đã quá gần hoặc đã qua. Cậu hãy yêu cầu lại nhé.';
          } else {
            try {
              await channel.invokeMethod<void>(
                'scheduleReminder',
                reminder.toPlatformArguments(),
              );
              response = 'Mình đã lên lịch nhắc ${reminder.description}.';
            } on PlatformException catch (error) {
              response = error.message ?? 'Mình không thể lên lịch lời nhắc.';
            } on MissingPluginException {
              response =
                  'Mình không tìm thấy chức năng nhắc việc trên Android.';
            }
          }
        }
        if (!_active) return;
        if (alarmTurn == null && reminderTurn == null) {
          final animation = animationForReply?.call();
          if (animation != null) {
            await channel.invokeMethod<void>('animation', {
              'expression': animation.expression,
              'motion': animation.motion,
            });
          }
        }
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
        final alarm = alarmTurn?.alarm;
        if (_active && alarm != null) {
          if (!alarm.canSetAt(now())) {
            await channel.invokeMethod<void>(
              'speak',
              'Giờ báo thức đã quá gần hoặc không còn phù hợp. Cậu hãy yêu cầu lại nhé.',
            );
          } else {
            try {
              await channel.invokeMethod<void>(
                'openAlarm',
                alarm.toPlatformArguments(),
              );
              return;
            } on PlatformException catch (error) {
              if (_active) {
                await channel.invokeMethod<void>(
                  'speak',
                  error.message ?? 'Mình không thể mở ứng dụng Đồng hồ.',
                );
              }
            }
          }
        }
        if (_active) await channel.invokeMethod<void>('listen');
      } catch (error) {
        await _fail(error);
      } finally {
        _processing = false;
      }
    }
  }

  Future<({String response, AlarmDraft? alarm})?> _handleAlarm(
    String text,
  ) async {
    final answer = text.trim().toLowerCase().replaceAll(
      RegExp(r'[.,!?;:]+$'),
      '',
    );
    final pending = _pendingAlarm;
    if (pending != null) {
      if (_cancellations.contains(answer)) {
        _pendingAlarm = null;
        return (response: 'Mình đã hủy yêu cầu báo thức.', alarm: null);
      }
      if (!_confirmations.contains(answer)) {
        return (
          response: 'Cậu nói “đồng ý” để tiếp tục hoặc “hủy” nhé.',
          alarm: null,
        );
      }
      _pendingAlarm = null;
      if (!pending.canSetAt(now())) {
        return (
          response: 'Giờ này đã quá gần hoặc không thể đặt đúng ngày bằng Đồng hồ. Cậu hãy yêu cầu lại nhé.',
          alarm: null,
        );
      }
      return (
        response: 'Mình sẽ gửi yêu cầu đặt báo thức. Sau đó cậu hãy mở Đồng hồ kiểm tra lại nhé.',
        alarm: pending,
      );
    }

    final interpreter = interpretAlarm;
    final clarification = _alarmClarification;
    if (clarification != null && _cancellations.contains(answer)) {
      _alarmClarification = null;
      return (response: 'Mình đã hủy yêu cầu báo thức.', alarm: null);
    }
    if (interpreter == null ||
        (clarification == null && !AlarmInterpreter.mentionsAlarm(text))) {
      return null;
    }
    final request = clarification == null
        ? text
        : '$clarification\nThông tin bổ sung: $text';
    if (request.length > 1000) {
      _alarmClarification = null;
      return (
        response: 'Cậu hãy nói lại yêu cầu đặt báo thức từ đầu nhé.',
        alarm: null,
      );
    }
    final intent = await interpreter(request, now());
    if (!_active) return null;
    switch (intent.kind) {
      case AlarmIntentKind.other:
        _alarmClarification = null;
        return null;
      case AlarmIntentKind.clarify:
        _alarmClarification = request;
        return (
          response:
              'Cậu nói rõ giờ, buổi sáng hay chiều, và ngày hoặc lịch lặp nhé.',
          alarm: null,
        );
      case AlarmIntentKind.unsupported:
        _alarmClarification = null;
        return (
          response: 'Mình chưa hỗ trợ thao tác hoặc lịch báo thức đó. Cậu hãy mở Đồng hồ để thực hiện nhé.',
          alarm: null,
        );
      case AlarmIntentKind.set:
        _alarmClarification = null;
        final alarm = intent.alarm;
        if (alarm == null) throw const FormatException('Thiếu báo thức.');
        if (!alarm.canSetAt(now())) {
          return (
            response: 'Đồng hồ chỉ nhận lần báo thức tiếp theo hoặc lịch lặp; mình chưa thể đặt đúng ngày này. Cậu hãy chọn giờ khác hoặc đặt trực tiếp trong Đồng hồ nhé.',
            alarm: null,
          );
        }
        _pendingAlarm = alarm;
        return (
          response:
              'Mình sẽ chuyển báo thức ${alarm.description} sang Đồng hồ. Cậu nói “đồng ý” hoặc “hủy” nhé.',
          alarm: null,
        );
    }
  }

  Future<({String response, ReminderDraft? reminder})?> _handleReminder(
    String text,
  ) async {
    final answer = text.trim().toLowerCase().replaceAll(
      RegExp(r'[.,!?;:]+$'),
      '',
    );
    final pending = _pendingReminder;
    if (pending != null) {
      if (_cancellations.contains(answer)) {
        _pendingReminder = null;
        return (response: 'Mình đã hủy yêu cầu nhắc việc.', reminder: null);
      }
      if (!_confirmations.contains(answer)) {
        return (
          response: 'Cậu nói “đồng ý” để lưu lời nhắc hoặc “hủy” nhé.',
          reminder: null,
        );
      }
      _pendingReminder = null;
      if (!pending.canScheduleAt(now())) {
        return (
          response: 'Giờ nhắc đã quá gần hoặc đã qua. Cậu hãy yêu cầu lại nhé.',
          reminder: null,
        );
      }
      return (response: '', reminder: pending);
    }

    final clarification = _reminderClarification;
    if (clarification != null && _cancellations.contains(answer)) {
      _reminderClarification = null;
      return (response: 'Mình đã hủy yêu cầu nhắc việc.', reminder: null);
    }
    final interpreter = interpretReminder;
    if (interpreter == null ||
        (clarification == null &&
            !ReminderInterpreter.mentionsReminder(text))) {
      return null;
    }
    final request = clarification == null
        ? text
        : '$clarification\nThông tin bổ sung: $text';
    if (request.length > 1000) {
      _reminderClarification = null;
      return (
        response: 'Cậu hãy nói lại yêu cầu nhắc việc từ đầu nhé.',
        reminder: null,
      );
    }
    final intent = await interpreter(request, now());
    if (!_active) return null;
    switch (intent.kind) {
      case ReminderIntentKind.other:
        _reminderClarification = null;
        return null;
      case ReminderIntentKind.clarify:
        _reminderClarification = request;
        return (
          response:
              'Cậu nói rõ việc cần nhắc, giờ và ngày hoặc các thứ lặp nhé.',
          reminder: null,
        );
      case ReminderIntentKind.unsupported:
        _reminderClarification = null;
        return (
          response: 'Mình chỉ hỗ trợ lời nhắc một lần hoặc lặp hằng tuần theo các thứ.',
          reminder: null,
        );
      case ReminderIntentKind.set:
        _reminderClarification = null;
        final reminder = intent.reminder;
        if (reminder == null) throw const FormatException('Thiếu lời nhắc.');
        if (!reminder.canScheduleAt(now())) {
          return (
            response: 'Giờ nhắc đã quá gần hoặc đã qua. Cậu chọn giờ khác nhé.',
            reminder: null,
          );
        }
        _pendingReminder = reminder;
        return (
          response:
              'Mình sẽ nhắc ${reminder.description}. Cậu nói “đồng ý” hoặc “hủy” nhé.',
          reminder: null,
        );
    }
  }

  Future<void> _fail(Object error) async {
    if (!_active) return;
    _active = false;
    _pendingAlarm = null;
    _alarmClarification = null;
    _pendingReminder = null;
    _reminderClarification = null;
    final message = error is PlatformException
        ? error.message ?? 'Không thể tiếp tục đối thoại.'
        : error is FormatException
        ? 'Lumi chưa thể xử lý câu trả lời. Cậu hãy thử lại nhé.'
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
  AlarmInterpreter? alarmInterpreter;
  ReminderInterpreter? reminderInterpreter;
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
      final service = GeminiService(apiKey: key, animatedResponses: true);
      await service.initializeChat(
        userProfile: profile,
        userMemory: memory,
        recentHistory: history,
      );
      gemini = service;
      alarmInterpreter = AlarmInterpreter(key);
      reminderInterpreter = ReminderInterpreter(key);
    },
    reply: (text) => gemini!.sendMessage(text),
    animationForReply: () => gemini?.lastAnimatedReply,
    interpretAlarm: (text, now) => alarmInterpreter!.interpret(text, now),
    interpretReminder: (text, now) => reminderInterpreter!.interpret(text, now),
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
