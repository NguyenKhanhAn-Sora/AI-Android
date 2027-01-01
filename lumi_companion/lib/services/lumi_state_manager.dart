import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/lumi_emotion.dart';

class LumiStateManager extends ChangeNotifier implements TickerProvider {
  LumiStateManager() {
    _emotionController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
  }

  LumiEmotion _currentEmotion = LumiEmotion.neutral;
  bool _isAnimating = false;
  double _scaleX = 1.0;
  double _opacity = 1.0;
  late AnimationController _emotionController;
  bool _disposed = false;

  LumiEmotion get currentEmotion => _currentEmotion;
  bool get isAnimating => _isAnimating;
  double get scaleX => _scaleX;
  double get opacity => _opacity;
  AnimationController get emotionController => _emotionController;

  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);

  @override
  void dispose() {
    _disposed = true;
    _emotionController.dispose();
    super.dispose();
  }

  Future<void> playEmotion(LumiEmotion emotion) async {
    _currentEmotion = emotion;
    _isAnimating = true;
    notifyListeners();

    _emotionController.forward(from: 0.0);

    await Future.delayed(const Duration(milliseconds: 600));

    if (_disposed) return;
    _isAnimating = false;
    notifyListeners();
  }

  Future<void> playTapAnimation() async {
    _isAnimating = true;
    _scaleX = -1.0;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 200));

    if (_disposed) return;
    _scaleX = 1.0;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 200));

    if (_disposed) return;
    _isAnimating = false;
    notifyListeners();
  }

  Future<void> playBounceAnimation() async {
    _isAnimating = true;
    notifyListeners();

    _emotionController.forward(from: 0.0);

    await Future.delayed(const Duration(milliseconds: 600));

    if (_disposed) return;
    _isAnimating = false;
    notifyListeners();
  }

  Future<void> fadeOut() async {
    _isAnimating = true;
    _opacity = 0.0;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 300));

    if (_disposed) return;
    _isAnimating = false;
    notifyListeners();
  }

  Future<void> fadeIn() async {
    _opacity = 0.0;
    _isAnimating = true;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 50));

    if (_disposed) return;
    _opacity = 1.0;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 300));

    if (_disposed) return;
    _isAnimating = false;
    notifyListeners();
  }

  void resetState() {
    _currentEmotion = LumiEmotion.neutral;
    _isAnimating = false;
    _scaleX = 1.0;
    _opacity = 1.0;
    _emotionController.reset();
    notifyListeners();
  }

  void updateEmotion(LumiEmotion emotion) {
    _currentEmotion = emotion;
    notifyListeners();
  }
}
