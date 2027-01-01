import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lumi_companion/screens/chat_screen.dart';
import 'package:lumi_companion/services/preferences_service.dart';

class OverlayChatApp extends StatefulWidget {
  const OverlayChatApp({super.key});

  @override
  State<OverlayChatApp> createState() => _OverlayChatAppState();
}

class _OverlayChatAppState extends State<OverlayChatApp> {
  static const _channel = MethodChannel(
    'com.example.lumi_companion/overlay_chat',
  );
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  String? _apiKey;
  String? _error;
  bool _loading = true;
  GlobalKey<ChatScreenState> _chatKey = GlobalKey<ChatScreenState>();
  Completer<void> _chatReady = Completer<void>();
  Future<void>? _keyLoading;
  final _voiceEvents = StreamController<Map<String, String?>>.broadcast();

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler(_handleNativeCall);
    _loadApiKey();
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method == 'opened') {
      await _loadApiKey();
    } else if (call.method == 'hidden') {
      FocusManager.instance.primaryFocus?.unfocus();
    } else if (call.method == 'voiceEvent') {
      final args = call.arguments;
      if (args is Map && args['type'] is String) {
        _voiceEvents.add({
          'type': args['type'] as String,
          'text': args['text'] is String ? args['text'] as String : null,
        });
      }
    } else if (call.method == 'prepareVoice') {
      return _prepareVoice();
    }
  }

  Future<void> _loadApiKey() async {
    final pending = _keyLoading;
    if (pending != null) return pending;
    final loading = _readApiKey();
    _keyLoading = loading;
    try {
      await loading;
    } finally {
      _keyLoading = null;
    }
  }

  Future<void> _readApiKey() async {
    try {
      final key = await PreferencesService.getApiKey();
      if (!mounted) return;
      setState(() {
        if (_apiKey != key) {
          _chatKey = GlobalKey<ChatScreenState>();
          _chatReady = Completer<void>();
        }
        _apiKey = key;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _apiKey = null;
        _error = 'Không thể đọc API key: $error';
        _loading = false;
      });
    }
  }

  Future<bool> _prepareVoice() async {
    await _loadApiKey();
    if (!mounted || _apiKey == null || _apiKey!.trim().isEmpty) return false;
    try {
      await _chatReady.future.timeout(const Duration(seconds: 15));
      return await _chatKey.currentState?.prepareForVoice() ?? false;
    } on TimeoutException {
      return false;
    }
  }

  Future<void> _minimize() async {
    try {
      await _channel.invokeMethod<void>('minimize');
    } on PlatformException catch (error) {
      if (!mounted) return;
      _messengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text('Không thể thu nhỏ: ${error.message ?? error.code}'),
        ),
      );
    } on MissingPluginException {
      if (!mounted) return;
      _messengerKey.currentState?.showSnackBar(
        const SnackBar(content: Text('Không thể thu nhỏ khung chat.')),
      );
    }
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
    _voiceEvents.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _chatReady;
    return MaterialApp(
      scaffoldMessengerKey: _messengerKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.purple),
        useMaterial3: true,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(padding: EdgeInsets.zero, viewPadding: EdgeInsets.zero),
        child: ClipRRect(borderRadius: BorderRadius.circular(20), child: child),
      ),
      home: _loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _apiKey == null || _apiKey!.trim().isEmpty
          ? Scaffold(
              appBar: AppBar(
                title: const Text('Chat với Lumi'),
                actions: [
                  IconButton(
                    onPressed: _minimize,
                    icon: const Icon(Icons.close),
                    tooltip: 'Thu nhỏ',
                  ),
                ],
              ),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _error ?? 'Hãy mở ứng dụng Lumi và thêm Gemini API key trước nhé.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          : ChatScreen(
              key: _chatKey,
              apiKey: _apiKey!,
              compact: true,
              onMinimize: _minimize,
              voiceEvents: _voiceEvents.stream,
              onVoiceReady: () async {
                if (!ready.isCompleted) ready.complete();
              },
            ),
    );
  }
}
