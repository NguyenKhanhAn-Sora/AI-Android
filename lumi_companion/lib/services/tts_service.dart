import 'package:flutter_tts/flutter_tts.dart';

class TTSService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _initialized = false;

  Future<void> _initializeTTS() async {
    if (_initialized) return;
    if (await _flutterTts.setLanguage('vi-VN') != 1) {
      throw StateError('Điện thoại chưa có giọng đọc tiếng Việt.');
    }
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    _initialized = true;
  }

  Future<void> speak(String text, {bool Function()? shouldSpeak}) async {
    await _initializeTTS();
    if (shouldSpeak != null && !shouldSpeak()) return;
    if (await _flutterTts.speak(text) != 1) {
      throw StateError('Không thể phát giọng nói.');
    }
  }

  Future<void> stop() async {
    await _flutterTts.stop();
  }

  Future<void> pause() async {
    await _flutterTts.pause();
  }
}
