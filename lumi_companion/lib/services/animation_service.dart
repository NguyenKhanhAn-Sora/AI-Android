import 'package:flutter/animation.dart';
import 'package:flutter/material.dart';

enum LumiEmotion { happy, sad, surprised, neutral, angry }

enum AnimationType { idle, tap, speak, emotion }

extension EmotionColor on LumiEmotion {
  Color getColor() {
    switch (this) {
      case LumiEmotion.happy:
        return const Color(0xFFFFD700); // Gold
      case LumiEmotion.sad:
        return const Color(0xFF87CEEB); // Sky blue
      case LumiEmotion.surprised:
        return const Color(0xFFFF69B4); // Hot pink
      case LumiEmotion.angry:
        return const Color(0xFFFF6347); // Tomato
      case LumiEmotion.neutral:
        return const Color(0xFFD3D3D3); // Light gray
    }
  }

  String getEmoji() {
    switch (this) {
      case LumiEmotion.happy:
        return '😊';
      case LumiEmotion.sad:
        return '😢';
      case LumiEmotion.surprised:
        return '😮';
      case LumiEmotion.angry:
        return '😠';
      case LumiEmotion.neutral:
        return '😐';
    }
  }

  String getEmotionEmoji() {
    return getEmoji();
  }
}

class AnimationService {
  late AnimationController _idleController;
  late AnimationController _tapController;
  late AnimationController _emotionController;

  late Animation<double> _breatheAnimation;
  late Animation<Offset> _shakeAnimation;
  late Animation<double> _scaleAnimation;

  AnimationService({required TickerProvider vsync}) {
    _initializeControllers(vsync);
    _setupAnimations();
  }

  void _initializeControllers(TickerProvider vsync) {
    // Idle breathing animation (continuous, slow)
    _idleController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: vsync,
    )..repeat();

    // Tap/shake animation (quick response)
    _tapController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: vsync,
    );

    // Emotion change animation (smooth transition)
    _emotionController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: vsync,
    );
  }

  void _setupAnimations() {
    // Breathing animation - up/down scale
    _breatheAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _idleController, curve: Curves.easeInOut),
    );

    // Shake animation - left/right offset
    _shakeAnimation = Tween<Offset>(begin: Offset.zero, end: const Offset(0.02, 0))
        .animate(
          CurvedAnimation(parent: _tapController, curve: Curves.elasticIn),
        );

    // Scale animation for tap
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _tapController, curve: Curves.easeOut),
    );
  }

  // Get idle breathing scale
  Animation<double> get idleBreathing => _breatheAnimation;

  // Get tap shake offset
  Animation<Offset> get tapShake => _shakeAnimation;

  // Get tap scale
  Animation<double> get tapScale => _scaleAnimation;

  // Trigger tap animation (shake + scale)
  Future<void> triggerTap() async {
    await _tapController.forward();
    await _tapController.reverse();
  }

  // Trigger emotion change
  Future<void> triggerEmotion(LumiEmotion emotion) async {
    await _emotionController.forward();
    await _emotionController.reverse();
  }

  // Get emotion animation progress (0.0 to 1.0)
  Animation<double> get emotionAnimation => _emotionController;

  // Check if idle animation is running
  bool get isIdleAnimating => _idleController.isAnimating;

  // Dispose all controllers
  void dispose() {
    _idleController.dispose();
    _tapController.dispose();
    _emotionController.dispose();
  }
}

// Emotion state manager
class EmotionState {
  final LumiEmotion emotion;
  final String message;
  final DateTime timestamp;

  EmotionState({
    required this.emotion,
    required this.message,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  // Get emotion color
  Color getEmotionColor() {
    switch (emotion) {
      case LumiEmotion.happy:
        return const Color(0xFFFFD700); // Gold
      case LumiEmotion.sad:
        return const Color(0xFF87CEEB); // Sky blue
      case LumiEmotion.surprised:
        return const Color(0xFFFF69B4); // Hot pink
      case LumiEmotion.angry:
        return const Color(0xFFFF6347); // Tomato
      case LumiEmotion.neutral:
        return const Color(0xFFD3D3D3); // Light gray
    }
  }

  // Get emotion emoji
  String getEmotionEmoji() {
    switch (emotion) {
      case LumiEmotion.happy:
        return '😊';
      case LumiEmotion.sad:
        return '😢';
      case LumiEmotion.surprised:
        return '😮';
      case LumiEmotion.angry:
        return '😠';
      case LumiEmotion.neutral:
        return '😐';
    }
  }
}

// Extension for Color
extension ColorFromString on Color {
  static Color fromEmoji(String emoji) {
    switch (emoji) {
      case '😊':
        return const Color(0xFFFFD700);
      case '😢':
        return const Color(0xFF87CEEB);
      case '😮':
        return const Color(0xFFFF69B4);
      case '😠':
        return const Color(0xFFFF6347);
      default:
        return const Color(0xFFD3D3D3);
    }
  }
}
