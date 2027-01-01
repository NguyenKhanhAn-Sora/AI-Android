import 'package:flutter/material.dart';
import 'package:lumi_companion/models/message_model.dart';
import 'package:lumi_companion/services/gemini_service.dart';
import 'package:lumi_companion/services/tts_service.dart';
import 'package:lumi_companion/services/animation_service.dart';
import 'package:lumi_companion/services/preferences_service.dart';
import 'package:lumi_companion/services/memory_service.dart';
import 'package:lumi_companion/screens/memory_stats_screen.dart';

class ChatScreen extends StatefulWidget {
  final String apiKey;

  const ChatScreen({
    super.key,
    required this.apiKey,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen>
    with TickerProviderStateMixin {
  late GeminiService _geminiService;
  late TTSService _ttsService;
  late AnimationService _animationService;
  final List<Message> _messages = [];
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = false;
  bool _isSpeaking = false;
  LumiEmotion _currentEmotion = LumiEmotion.neutral;

  @override
  void initState() {
    super.initState();
    _geminiService = GeminiService(apiKey: widget.apiKey);
    _ttsService = TTSService();
    _animationService = AnimationService(vsync: this);
    _loadUserProfileAndMemory();
  }

  Future<void> _loadUserProfileAndMemory() async {
    try {
      // Load user profile
      final profile = await PreferencesService.getUserProfile();
      
      // Load memory từ chat history
      final userMemory = await MemoryService.buildUserContext();
      
      // Initialize Gemini với profile + memory
      await _geminiService.initializeChat(
        userProfile: profile,
        userMemory: userMemory,
      );
      
      // Greeting message personalized
      String greeting = 'Chào bạn! 💜 Mình là ${profile?.lumiNickname ?? 'Lumi'}. Cậu khỏe không?';
      
      // Nếu có history, thêm một dòng nhắc tới kỷ niệm
      if ((userMemory['conversationCount'] as int) > 5) {
        final conversationCount = userMemory['conversationCount'];
        greeting += '\n(Cậu và mình đã trò chuyện $conversationCount lần rồi! 💜)';
      }
      
      _addMessage(greeting, MessageType.assistant);
      _setEmotion(LumiEmotion.happy);
    } catch (e) {
      // Default greeting if error
      _addMessage(
        'Chào bạn! 💜 Mình là Lumi. Cậu khỏe không? Có gì mình có thể giúp cậu không?',
        MessageType.assistant,
      );
      _setEmotion(LumiEmotion.happy);
    }
  }

  void _addMessage(String content, MessageType type) {
    setState(() {
      _messages.add(Message(content: content, type: type));
    });
  }

  void _setEmotion(LumiEmotion emotion) {
    setState(() {
      _currentEmotion = emotion;
    });
    _animationService.triggerEmotion(emotion);
  }

  Future<void> _sendMessage() async {
    if (_controller.text.isEmpty) return;

    final userMessage = _controller.text;
    _controller.clear();

    _addMessage(userMessage, MessageType.user);

    setState(() => _isLoading = true);

    try {
      final response = await _geminiService.sendMessage(userMessage);
      _addMessage(response, MessageType.assistant);

      // Determine emotion based on response
      LumiEmotion detectedEmotion = LumiEmotion.neutral;
      if (response.contains('😊') || response.contains('vui')) {
        detectedEmotion = LumiEmotion.happy;
        _setEmotion(LumiEmotion.happy);
      } else if (response.contains('😢') || response.contains('buồn')) {
        detectedEmotion = LumiEmotion.sad;
        _setEmotion(LumiEmotion.sad);
      } else if (response.contains('😮') || response.contains('ngạc nhiên')) {
        detectedEmotion = LumiEmotion.surprised;
        _setEmotion(LumiEmotion.surprised);
      } else if (response.contains('😠') || response.contains('giận')) {
        detectedEmotion = LumiEmotion.angry;
        _setEmotion(LumiEmotion.angry);
      } else {
        _setEmotion(LumiEmotion.neutral);
      }

      // Save to database
      await PreferencesService.saveChatMessage(
        userMessage: userMessage,
        aiResponse: response,
        emotion: detectedEmotion.name,
      );

      // Auto-speak response
      if (mounted && _isSpeaking) {
        await _ttsService.speak(response);
      }
    } catch (e) {
      _addMessage('Lỗi: $e', MessageType.system);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _ttsService.stop();
    _animationService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text('💜 Chat với Lumi'),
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
            onPressed: () => setState(() => _isSpeaking = !_isSpeaking),
            tooltip: _isSpeaking ? 'Tắt giọng nói' : 'Bật giọng nói',
          ),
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
        ],
      ),
      body: Column(
        children: [
          // Messages list with idle animation
          Expanded(
            child: _messages.isEmpty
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
          // Input area
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.grey[300]!),
              ),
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
                    enabled: !_isLoading,
                  ),
                ),
                const SizedBox(width: 12),
                ScaleTransition(
                  scale: _animationService.tapScale,
                  child: FloatingActionButton(
                    mini: true,
                    onPressed: _isLoading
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
