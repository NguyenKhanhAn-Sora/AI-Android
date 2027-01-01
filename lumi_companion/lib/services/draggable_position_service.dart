import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';

class DraggablePositionService {
  static const _storage = FlutterSecureStorage();
  static const _positionKey = 'lumi_position';

  static Future<Map<String, double>> getLastPosition() async {
    try {
      final positionJson = await _storage.read(key: _positionKey);
      if (positionJson == null) {
        // Default position: phải dưới, gần cạnh phải
        return {
          'dx': 300.0,
          'dy': 500.0,
        };
      }
      final map = jsonDecode(positionJson) as Map<String, dynamic>;
      return {
        'dx': (map['dx'] as num).toDouble(),
        'dy': (map['dy'] as num).toDouble(),
      };
    } catch (e) {
      return {'dx': 300.0, 'dy': 500.0};
    }
  }

  static Future<void> savePosition({
    required double dx,
    required double dy,
  }) async {
    try {
      final position = jsonEncode({
        'dx': dx,
        'dy': dy,
        'timestamp': DateTime.now().toIso8601String(),
      });
      await _storage.write(key: _positionKey, value: position);
    } catch (e) {
      // Ignore errors
    }
  }

  static Future<void> clearPosition() async {
    try {
      await _storage.delete(key: _positionKey);
    } catch (e) {
      // Ignore errors
    }
  }
}
