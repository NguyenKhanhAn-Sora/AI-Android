import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  factory DatabaseService() {
    return _instance;
  }

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'lumi_companion.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createTables,
      onUpgrade: _upgradeTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    // Bảng user_profile
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_profile (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userName TEXT NOT NULL,
        lumiNickname TEXT NOT NULL,
        pronouns TEXT NOT NULL,
        lumiPersonality TEXT NOT NULL,
        userHobbies TEXT,
        isSetupComplete INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    // Bảng chat_history
    await db.execute('''
      CREATE TABLE IF NOT EXISTS chat_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userMessage TEXT NOT NULL,
        aiResponse TEXT NOT NULL,
        emotion TEXT NOT NULL,
        timestamp TEXT NOT NULL
      )
    ''');
  }

  Future<void> _upgradeTables(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 1) {
      await _createTables(db, newVersion);
    }
  }

  // ========== USER PROFILE OPERATIONS ==========

  Future<void> insertUserProfile({
    required String userName,
    required String lumiNickname,
    required String pronouns,
    required String lumiPersonality,
    required String userHobbies,
  }) async {
    final db = await database;
    await db.insert('user_profile', {
      'userName': userName,
      'lumiNickname': lumiNickname,
      'pronouns': pronouns,
      'lumiPersonality': lumiPersonality,
      'userHobbies': userHobbies,
      'isSetupComplete': 1,
      'createdAt': DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> getUserProfile() async {
    final db = await database;
    final result = await db.query('user_profile', limit: 1);
    if (result.isEmpty) return null;
    return result.first;
  }

  Future<void> updateUserProfile({
    required String userName,
    required String lumiNickname,
    required String pronouns,
    required String lumiPersonality,
    required String userHobbies,
  }) async {
    final db = await database;
    await db.transaction((transaction) async {
      final existing = await transaction.query(
        'user_profile',
        columns: ['id'],
        limit: 1,
      );
      final now = DateTime.now().toIso8601String();
      final values = {
        'userName': userName,
        'lumiNickname': lumiNickname,
        'pronouns': pronouns,
        'lumiPersonality': lumiPersonality,
        'userHobbies': userHobbies,
        'isSetupComplete': 1,
        'updatedAt': now,
      };
      if (existing.isEmpty) {
        await transaction.insert('user_profile', {...values, 'createdAt': now});
      } else {
        final updated = await transaction.update(
          'user_profile',
          values,
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
        if (updated != 1) {
          throw StateError('Không thể cập nhật hồ sơ cá nhân.');
        }
      }
    });
  }

  // ========== CHAT HISTORY OPERATIONS ==========

  Future<void> saveChatMessage({
    required String userMessage,
    required String aiResponse,
    required String emotion,
  }) async {
    final db = await database;
    await db.insert('chat_history', {
      'userMessage': userMessage,
      'aiResponse': aiResponse,
      'emotion': emotion,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getChatHistory({int limit = 50}) async {
    final db = await database;
    final result = await db.query(
      'chat_history',
      orderBy: 'timestamp DESC',
      limit: limit,
    );
    return result.reversed.toList();
  }

  Future<List<Map<String, dynamic>>> getChatHistoryByDate(DateTime date) async {
    final db = await database;
    final startOfDay = date.copyWith(hour: 0, minute: 0, second: 0);
    final endOfDay = date.copyWith(hour: 23, minute: 59, second: 59);

    final result = await db.query(
      'chat_history',
      where: 'timestamp BETWEEN ? AND ?',
      whereArgs: [startOfDay.toIso8601String(), endOfDay.toIso8601String()],
      orderBy: 'timestamp DESC',
    );
    return result;
  }

  Future<void> deleteChatHistory() async {
    final db = await database;
    await db.delete('chat_history');
  }

  Future<int> getChatHistoryCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM chat_history',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ========== UTILITY ==========

  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('user_profile');
    await db.delete('chat_history');
  }

  Future<void> closeDatabase() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
