import 'package:flutter_tts/flutter_tts.dart';

class TTSService {
  late final FlutterTts _flutterTts;

  TTSService() {
    _flutterTts = FlutterTts();
    _initializeTTS();
  }

  Future<void> _initializeTTS() async {
    await _flutterTts.setLanguage('vi-VN');
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
  }

  Future<void> speak(String text) async {
    try {
      // Set Vietnamese language
      await _flutterTts.setLanguage('vi-VN');
      await _flutterTts.speak(text);
    } catch (e) {
      // TTS error handling
    }
  }

  Future<void> stop() async {
    await _flutterTts.stop();
  }

  Future<void> pause() async {
    await _flutterTts.pause();
  }
}
