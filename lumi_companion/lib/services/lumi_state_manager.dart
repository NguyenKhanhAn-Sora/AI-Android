import 'package:flutter/material.dart';
import 'animation_service.dart';

class LumiStateManager extends ChangeNotifier {
  LumiEmotion _currentEmotion = LumiEmotion.neutral;
  bool _isAnimating = false;
  double _scaleX = 1.0;
  double _opacity = 1.0;

  LumiEmotion get currentEmotion => _currentEmotion;
  bool get isAnimating => _isAnimating;
  double get scaleX => _scaleX;
  double get opacity => _opacity;

  Future<void> playEmotion(LumiEmotion emotion) async {
    _currentEmotion = emotion;
    _isAnimating = true;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 500));

    _isAnimating = false;
    notifyListeners();
  }

  Future<void> playTapAnimation() async {
    _isAnimating = true;
    _scaleX = -1.0;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 200));

    _scaleX = 1.0;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 200));

    _isAnimating = false;
    notifyListeners();
  }

  Future<void> fadeOut() async {
    _isAnimating = true;
    _opacity = 0.0;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 300));

    _isAnimating = false;
    notifyListeners();
  }

  Future<void> fadeIn() async {
    _opacity = 0.0;
    _isAnimating = true;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 50));

    _opacity = 1.0;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 300));

    _isAnimating = false;
    notifyListeners();
  }

  void resetState() {
    _currentEmotion = LumiEmotion.neutral;
    _isAnimating = false;
    _scaleX = 1.0;
    _opacity = 1.0;
    notifyListeners();
  }
}
