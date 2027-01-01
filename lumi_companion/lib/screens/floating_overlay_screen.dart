import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../widgets/draggable_character.dart';
import '../services/lumi_state_manager.dart';
import '../services/gemini_service.dart';
import '../services/preferences_service.dart';
import '../services/memory_service.dart';
import '../models/message_model.dart';
import '../models/lumi_emotion.dart';

class FloatingOverlayScreen extends StatefulWidget {
  final String apiKey;

  const FloatingOverlayScreen({super.key, required this.apiKey});

  @override
  State<FloatingOverlayScreen> createState() => _FloatingOverlayScreenState();
}

class _FloatingOverlayScreenState extends State<FloatingOverlayScreen> {
  late GeminiService _geminiService;
  String _lastResponse = '';
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _geminiService = GeminiService(apiKey: widget.apiKey);
    _initializeAI();
  }

  Future<void> _initializeAI() async {
    try {
      final profile = await PreferencesService.getUserProfile();
      final userMemory = await MemoryService.buildUserContext();

      await _geminiService.initializeChat(
        userProfile: profile,
        userMemory: userMemory,
      );

      if (mounted) setState(() => _isInitialized = true);
    } catch (e) {
      if (mounted) setState(() => _isInitialized = true);
    }
  }

  Future<void> _sendQuickMessage(String message) async {
    try {
      final response = await _geminiService.sendMessage(message);
      if (!mounted) return;
      setState(() {
        _lastResponse = response;
      });

      // Detect emotion from response
      final detectedEmotion = EmotionDetector.detectFromText(response);

      // Save to database
      await PreferencesService.saveChatMessage(
        userMessage: message,
        aiResponse: response,
        emotion: detectedEmotion.name,
      );

      // Trigger animation with emotion
      if (mounted) {
        final lumiState = context.read<LumiStateManager>();
        await lumiState.playEmotion(detectedEmotion);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _lastResponse = 'Lỗi kết nối: $e';
      });
      if (mounted) {
        final lumiState = context.read<LumiStateManager>();
        await lumiState.playEmotion(LumiEmotion.sad);
      }
    }
  }

  void _showQuickChat() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Chat Nhanh Với Lumi 💬',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              // Quick message buttons
              _buildQuickButton('Chào Lumi! 👋', 'Chào Lumi!'),
              _buildQuickButton('Cậu khỏe không? 😊', 'Cậu khỏe không?'),
              _buildQuickButton('Hôm nay thế nào? 🤔', 'Hôm nay thế nào?'),
              _buildQuickButton('Yêu cậu! 💜', 'Yêu cậu!'),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Đóng'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickButton(String label, String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () {
            _sendQuickMessage(message);
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Lumi: $_lastResponse'),
                duration: const Duration(seconds: 3),
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            backgroundColor: Colors.purple,
          ),
          child: Text(label, style: const TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.purple[100]!, Colors.pink[100]!],
              ),
            ),
          ),

          // Draggable Character
          if (_isInitialized)
            DraggableCharacterWidget(
              characterImagePath: 'assets/images/lumi_master.png',
              characterSize: 120,
              onTap: _showQuickChat,
            )
          else
            const Center(child: CircularProgressIndicator()),

          // UI Controls
          if (_isInitialized)
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Center(
                child: Column(
                  children: [
                    if (_lastResponse.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Text(
                          _lastResponse,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    const SizedBox(height: 12),
                    FloatingActionButton(
                      onPressed: _showQuickChat,
                      backgroundColor: Colors.purple,
                      child: const Icon(Icons.chat),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
