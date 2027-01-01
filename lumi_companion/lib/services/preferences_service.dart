import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_profile.dart';
import 'database_service.dart';

class PreferencesService {
  static const _storage = FlutterSecureStorage();
  static final _db = DatabaseService();

  // ========== USER PROFILE (SQLite) ==========

  static Future<void> saveUserProfile(UserProfile profile) async {
    try {
      await _db.insertUserProfile(
        userName: profile.userName ?? '',
        lumiNickname: profile.lumiNickname ?? 'Lumi',
        pronouns: profile.pronouns ?? 'cậu',
        lumiPersonality: profile.lumiPersonality ?? 'dễ thương',
        userHobbies: profile.userHobbies ?? '',
      );
    } catch (e) {
      throw Exception('Lỗi lưu profile: $e');
    }
  }

  static Future<UserProfile?> getUserProfile() async {
    try {
      final profileMap = await _db.getUserProfile();
      if (profileMap == null) return null;
      return UserProfile.fromMap(profileMap);
    } catch (e) {
      throw Exception('Lỗi đọc profile: $e');
    }
  }

  static Future<bool> isSetupComplete() async {
    try {
      final profile = await getUserProfile();
      return profile != null && profile.isSetupComplete;
    } catch (e) {
      return false;
    }
  }

  static Future<void> updateUserProfile({
    required String userName,
    required String lumiNickname,
    required String pronouns,
    required String lumiPersonality,
    required String userHobbies,
  }) async {
    try {
      await _db.updateUserProfile(
        userName: userName,
        lumiNickname: lumiNickname,
        pronouns: pronouns,
        lumiPersonality: lumiPersonality,
        userHobbies: userHobbies,
      );
    } catch (e) {
      throw Exception('Lỗi cập nhật profile: $e');
    }
  }

  // ========== CHAT HISTORY (SQLite) ==========

  static Future<void> saveChatMessage({
    required String userMessage,
    required String aiResponse,
    required String emotion,
  }) async {
    try {
      await _db.saveChatMessage(
        userMessage: userMessage,
        aiResponse: aiResponse,
        emotion: emotion,
      );
    } catch (e) {
      throw Exception('Lỗi lưu tin nhắn: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> getChatHistory({int limit = 50}) async {
    try {
      return await _db.getChatHistory(limit: limit);
    } catch (e) {
      throw Exception('Lỗi đọc lịch sử: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> getChatHistoryByDate(DateTime date) async {
    try {
      return await _db.getChatHistoryByDate(date);
    } catch (e) {
      throw Exception('Lỗi đọc lịch sử theo ngày: $e');
    }
  }

  static Future<int> getChatHistoryCount() async {
    try {
      return await _db.getChatHistoryCount();
    } catch (e) {
      return 0;
    }
  }

  // ========== API KEY (Secure Storage) ==========

  static Future<void> saveApiKey(String apiKey) async {
    try {
      await _storage.write(key: 'gemini_api_key', value: apiKey);
    } catch (e) {
      throw Exception('Lỗi lưu API Key: $e');
    }
  }

  static Future<String?> getApiKey() async {
    try {
      return await _storage.read(key: 'gemini_api_key');
    } catch (e) {
      throw Exception('Lỗi đọc API Key: $e');
    }
  }

  // ========== CLEAR ALL ==========

  static Future<void> clearAll() async {
    try {
      await _storage.delete(key: 'gemini_api_key');
      await _db.clearAllData();
    } catch (e) {
      throw Exception('Lỗi xóa dữ liệu: $e');
    }
  }

  static Future<void> closeDatabase() async {
    await _db.closeDatabase();
  }
}

