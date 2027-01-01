import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lumi_companion/models/message_model.dart';
import 'package:lumi_companion/services/gemini_service.dart';
import 'package:lumi_companion/services/tts_service.dart';
import 'package:lumi_companion/services/animation_service.dart';
import 'package:lumi_companion/services/preferences_service.dart';
import 'package:lumi_companion/services/memory_service.dart';
import 'package:lumi_companion/screens/memory_stats_screen.dart';
import 'package:lumi_companion/screens/emotion_showcase_screen.dart';
import 'package:lumi_companion/models/lumi_emotion.dart';
import 'package:lumi_companion/services/battery_service.dart';
import 'package:lumi_companion/services/system_event_listener.dart';
import 'package:lumi_companion/services/time_awareness_service.dart';
import 'package:battery_plus/battery_plus.dart';

class ChatScreen extends StatefulWidget {
  final String apiKey;
  final bool compact;
  final VoidCallback? onMinimize;
  final GeminiService? geminiService;
  final Stream<Map<String, String?>>? voiceEvents;
  final Future<void> Function()? onVoiceReady;

  const ChatScreen({
    super.key,
    required this.apiKey,
    this.compact = false,
    this.onMinimize,
    this.geminiService,
    this.voiceEvents,
    this.onVoiceReady,
  });

  @override
  State<ChatScreen> createState() => ChatScreenState();
}

class ChatScreenState extends State<ChatScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const _speechChannel = MethodChannel(
    'com.example.lumi_companion/speech_input',
  );
  late GeminiService _geminiService;
  TTSService? _ttsService;
  late AnimationService _animationService;
  final List<Message> _messages = [];
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = false;
  bool _isInitializing = true;
  String? _initializationError;
  bool _isSpeaking = false;
  bool _isListening = false;
  bool _speechConsentGiven = false;
  bool _voiceMode = false;
  StreamSubscription<Map<String, String?>>? _voiceSubscription;
  LumiEmotion _currentEmotion = LumiEmotion.neutral;
  final BatteryService _batteryService = BatteryService();
  final SystemEventListener _eventListener = SystemEventListener();
  Timer? _systemTimer;
  Future<void>? _systemRefresh;
  int? _batteryLevel;
  BatteryState _batteryState = BatteryState.unknown;
  String? _systemError;

  @override
  void initState() {
    super.initState();
    _geminiService =
        widget.geminiService ?? GeminiService(apiKey: widget.apiKey);
    _animationService = AnimationService(vsync: this);
    WidgetsBinding.instance.addObserver(this);
    _voiceSubscription = widget.voiceEvents?.listen(_handleVoiceEvent);
    _loadUserProfileAndMemory();
    _startSystemMonitoring();
  }

  void _startSystemMonitoring() {
    _systemTimer?.cancel();
    _refreshSystemInfo();
    _systemTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _refreshSystemInfo(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startSystemMonitoring();
    } else {
      _systemTimer?.cancel();
      _systemTimer = null;
    }
  }

  Future<void> _refreshSystemInfo() {
    if (_systemRefresh != null) return _systemRefresh!;
    final refresh = _readSystemInfo();
    _systemRefresh = refresh;
    return refresh.whenComplete(() => _systemRefresh = null);
  }

  Future<void> _readSystemInfo() async {
    try {
      final level = await _batteryService.getBatteryLevel();
      final state = await _batteryService.getBatteryState();
      if (!mounted) return;
      final events = _eventListener.checkSystemEvents(
        batteryLevel: level,
        batteryState: state,
        now: DateTime.now(),
      );
      setState(() {
        _batteryLevel = level;
        _batteryState = state;
        _systemError = null;
        for (final event in events) {
          if (event != SystemEvent.timeChanged) {
            _messages.add(
              Message(
                content: _eventListener.getEventMessage(event),
                type: MessageType.system,
              ),
            );
          }
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _batteryLevel = null;
        _batteryState = BatteryState.unknown;
        _systemError = 'Không thể đọc thông tin pin: $error';
      });
    }
  }

  Future<void> _loadUserProfileAndMemory() async {
    if (mounted) {
      setState(() {
        _isInitializing = true;
        _initializationError = null;
      });
    }
    try {
      // Load user profile
      final profile = await PreferencesService.getUserProfile();

      // Load memory từ chat history
      final userMemory = await MemoryService.buildUserContext();
      final history = await PreferencesService.getChatHistory();

      // Initialize Gemini với profile + memory
      await _geminiService.initializeChat(
        userProfile: profile,
        userMemory: userMemory,
        recentHistory: history,
      );

      if (!mounted) return;
      final restored = <Message>[];
      for (final row in history) {
        final user = row['userMessage'];
        final response = row['aiResponse'];
        final date = row['timestamp'];
        final timestamp = date is String ? DateTime.tryParse(date) : null;
        if (user is String && response is String) {
          restored.add(
            Message(
              content: user,
              type: MessageType.user,
              timestamp: timestamp,
            ),
          );
          restored.add(
            Message(
              content: response,
              type: MessageType.assistant,
              timestamp: timestamp,
            ),
          );
        }
      }
      if (restored.isEmpty) {
        restored.add(
          Message(
            content:
                'Chào bạn! 💜 Mình là ${profile?.lumiNickname ?? 'Lumi'}. Cậu khỏe không?',
            type: MessageType.assistant,
          ),
        );
      }
      setState(() {
        _messages.insertAll(0, restored);
        _isInitializing = false;
      });
      _setEmotion(LumiEmotion.happy);
      if (widget.onVoiceReady != null) {
        await widget.onVoiceReady!();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _initializationError = 'Không thể tải hội thoại: $e';
      });
    }
  }

  void _handleVoiceEvent(Map<String, String?> event) {
    if (!mounted) return;
    switch (event['type']) {
      case 'started':
        setState(() => _voiceMode = true);
        break;
      case 'user':
      case 'assistant':
        final text = event['text'];
        if (text != null && text.isNotEmpty) {
          _addMessage(
            text,
            event['type'] == 'user' ? MessageType.user : MessageType.assistant,
          );
        }
        break;
      case 'ended':
        _refreshAfterVoice();
        break;
    }
  }

  Future<void> _refreshAfterVoice() async {
    setState(() {
      _voiceMode = false;
      _isInitializing = true;
      _initializationError = null;
    });
    try {
      final profile = await PreferencesService.getUserProfile();
      final memory = await MemoryService.buildUserContext();
      final history = await PreferencesService.getChatHistory();
      await _geminiService.initializeChat(
        userProfile: profile,
        userMemory: memory,
        recentHistory: history,
      );
      if (mounted) setState(() => _isInitializing = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _initializationError = 'Không thể cập nhật hội thoại: $error';
      });
    }
  }

  Future<bool> prepareForVoice() async {
    if (_isInitializing ||
        _isLoading ||
        _isListening ||
        _voiceMode ||
        _initializationError != null) {
      return false;
    }
    if (_isSpeaking) {
      setState(() => _isSpeaking = false);
      try {
        await _ttsService?.stop();
      } catch (error) {
        if (mounted) _showVoiceError('Không thể dừng giọng nói: $error');
        return false;
      }
    }
    return mounted &&
        !_isLoading &&
        !_isListening &&
        !_isInitializing &&
        !_voiceMode &&
        _initializationError == null;
  }

  void _addMessage(String content, MessageType type) {
    if (!mounted) return;
    setState(() {
      _messages.add(Message(content: content, type: type));
    });
  }

  void _setEmotion(LumiEmotion emotion) {
    if (!mounted) return;
    setState(() {
      _currentEmotion = emotion;
    });
    _animationService.triggerEmotion(emotion);
  }

  Future<void> _sendMessage() async {
    if (_isLoading ||
        _isInitializing ||
        _isListening ||
        _voiceMode ||
        _initializationError != null) {
      return;
    }
    if (_controller.text.trim().isEmpty) return;

    final userMessage = _controller.text.trim();
    _controller.clear();

    final outgoing = Message(content: userMessage, type: MessageType.user);
    setState(() {
      _messages.add(outgoing);
      _isLoading = true;
    });

    try {
      await _refreshSystemInfo();
      if (!mounted) return;
      final timeService = TimeAwarenessService();
      final battery = _batteryLevel == null
          ? 'không đọc được thông tin pin'
          : 'pin $_batteryLevel%, ${_batteryService.getChargingStateText(_batteryState)}';
      final response = await _geminiService.sendMessage(
        userMessage,
        systemContext:
            '${timeService.getFormattedDate()}, '
            '${timeService.getFormattedTime()}; $battery.',
      );
      // Detect emotion from response
      final detectedEmotion = EmotionDetector.detectFromText(response);
      Object? saveError;
      try {
        await PreferencesService.saveChatMessage(
          userMessage: userMessage,
          aiResponse: response,
          emotion: detectedEmotion.name,
        );
      } catch (error) {
        saveError = error;
      }
      if (!mounted) return;
      _addMessage(response, MessageType.assistant);
      _setEmotion(detectedEmotion);
      if (saveError != null) {
        _addMessage(
          'Không thể lưu lịch sử trò chuyện: $saveError',
          MessageType.system,
        );
      }

      // Auto-speak response
      if (mounted && _isSpeaking) {
        try {
          await _ttsService?.speak(
            response,
            shouldSpeak: () => mounted && _isSpeaking,
          );
        } catch (error) {
          if (mounted) _showVoiceError('Không thể đọc câu trả lời: $error');
        }
      }
    } catch (e) {
      if (!mounted) return;
      _controller.text = userMessage;
      setState(() => _messages.remove(outgoing));
      _addMessage(
        'Không thể gửi tin nhắn. Kiểm tra mạng, API key và hạn mức Gemini: $e',
        MessageType.system,
      );
      _setEmotion(LumiEmotion.sad);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showVoiceError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleSpeaking() async {
    final enabled = !_isSpeaking;
    setState(() {
      _isSpeaking = enabled;
      if (enabled) _ttsService ??= TTSService();
    });
    if (!enabled) {
      try {
        await _ttsService?.stop();
      } catch (error) {
        if (mounted) _showVoiceError('Không thể dừng giọng nói: $error');
      }
    }
  }

  Future<void> _listen() async {
    if (_isListening ||
        _isLoading ||
        _isInitializing ||
        _voiceMode ||
        _initializationError != null) {
      return;
    }
    setState(() => _isListening = true);
    try {
      if (!_speechConsentGiven) {
        final accepted = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Nhập bằng giọng nói'),
            content: const Text(
              'Điện thoại sẽ mở dịch vụ nhận dạng giọng nói; âm thanh có thể '
              'được dịch vụ đó xử lý trực tuyến. Cậu có thể sửa nội dung trước '
              'khi tự gửi cho Gemini.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Hủy'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Tiếp tục'),
              ),
            ],
          ),
        );
        if (!mounted || accepted != true) return;
        _speechConsentGiven = true;
      }
      FocusManager.instance.primaryFocus?.unfocus();
      final recognized = await _speechChannel.invokeMethod<String>('recognize');
      if (!mounted || recognized == null || recognized.trim().isEmpty) return;
      final existing = _controller.text;
      final separator = existing.isEmpty || RegExp(r'\s$').hasMatch(existing)
          ? ''
          : ' ';
      final text = '$existing$separator${recognized.trim()}';
      _controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    } on PlatformException catch (error) {
      if (mounted) {
        _showVoiceError(error.message ?? 'Không thể nhận giọng nói.');
      }
    } on MissingPluginException {
      if (mounted) _showVoiceError('Chức năng giọng nói chỉ hỗ trợ Android.');
    } finally {
      if (mounted) setState(() => _isListening = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _systemTimer?.cancel();
    _voiceSubscription?.cancel();
    _controller.dispose();
    _ttsService?.stop();
    _animationService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.compact,
        title: Row(
          children: [
            Flexible(
              child: Text('💜 Chat với Lumi', overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 8),
            ScaleTransition(
              scale: _animationService.emotionAnimation,
              child: Text(
                _currentEmotion.getEmotionEmoji(),
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(_isSpeaking ? Icons.volume_up : Icons.volume_off),
            onPressed: _toggleSpeaking,
            tooltip: _isSpeaking ? 'Tắt giọng nói' : 'Bật giọng nói',
          ),
          if (!widget.compact)
            IconButton(
              icon: const Icon(Icons.emoji_emotions),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const EmotionShowcaseScreen(),
                  ),
                );
              },
              tooltip: 'Xem cảm xúc',
            ),
          if (!widget.compact)
            IconButton(
              icon: const Icon(Icons.favorite),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MemoryStatsScreen(),
                  ),
                );
              },
              tooltip: 'Xem kỷ niệm',
            ),
          if (widget.compact)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: widget.onMinimize,
              tooltip: 'Thu nhỏ',
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              _systemError ??
                  (_batteryLevel == null
                      ? 'Đang đọc thông tin pin...'
                      : 'Pin $_batteryLevel% · ${_batteryService.getChargingStateText(_batteryState)}'),
              style: TextStyle(
                color: _systemError == null ? Colors.grey[700] : Colors.red,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Tin nhắn, hồ sơ, một phần lịch sử và giờ/pin được gửi tới Gemini.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          if (_voiceMode) const Text('Đang đối thoại bằng giọng nói'),
          // Messages list with idle animation
          Expanded(
            child: _isInitializing
                ? const Center(child: CircularProgressIndicator())
                : _initializationError != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _initializationError!,
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: _loadUserProfileAndMemory,
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  )
                : _messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ScaleTransition(
                          scale: _animationService.idleBreathing,
                          child: Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.purple[200],
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                _currentEmotion.getEmotionEmoji(),
                                style: const TextStyle(fontSize: 40),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Lumi đang chờ cậu... 💜',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    reverse: true,
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[_messages.length - 1 - index];
                      return _buildMessageBubble(message);
                    },
                  ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Lumi đang trả lời...'),
              ),
            ),
          // Input area
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey[300]!)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: 'Nói với Lumi...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.grey[100],
                    ),
                    onSubmitted: (_) => _sendMessage(),
                    enabled:
                        !_isLoading &&
                        !_isInitializing &&
                        !_voiceMode &&
                        _initializationError == null,
                  ),
                ),
                IconButton(
                  tooltip: 'Nhập bằng giọng nói',
                  onPressed:
                      _voiceMode ||
                          _isListening ||
                          _isLoading ||
                          _isInitializing ||
                          _initializationError != null
                      ? null
                      : _listen,
                  icon: _isListening
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.mic),
                ),
                ScaleTransition(
                  scale: _animationService.tapScale,
                  child: FloatingActionButton(
                    tooltip: 'Gửi tin nhắn',
                    mini: true,
                    onPressed:
                        _isLoading ||
                            _isInitializing ||
                            _isListening ||
                            _voiceMode ||
                            _initializationError != null
                        ? null
                        : () {
                            _animationService.triggerTap();
                            _sendMessage();
                          },
                    backgroundColor: Colors.purple,
                    child: const Icon(Icons.send),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Message message) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isUser ? Colors.purple[300] : Colors.grey[300],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          message.content,
          style: TextStyle(
            color: isUser ? Colors.white : Colors.black87,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
