import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/services/database_service.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  databaseFactory = databaseFactorySqflitePlugin;
  const database = MethodChannel('com.tekartik.sqflite');

  test('tạo hồ sơ lần đầu và cập nhật đúng hồ sơ đã có', () async {
    var exists = false;
    var inserts = 0;
    var updates = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(database, (call) async {
      switch (call.method) {
        case 'getDatabasesPath':
          return '/databases';
        case 'openDatabase':
          return 1;
        case 'query':
          final sql = call.arguments['sql'] as String;
          if (sql == 'PRAGMA user_version') {
            return [
              {'user_version': 1},
            ];
          }
          return exists
              ? [
                  {'id': 7},
                ]
              : [];
        case 'execute':
          return null;
        case 'insert':
          final sql = call.arguments['sql'] as String;
          final args = call.arguments['arguments'] as List;
          expect(sql, contains('isSetupComplete'));
          expect(sql, contains('createdAt'));
          expect(args, contains(1));
          inserts++;
          exists = true;
          return 7;
        case 'update':
          final args = call.arguments['arguments'] as List;
          expect(args.last, 7);
          updates++;
          return 1;
        case 'closeDatabase':
          return null;
      }
      throw MissingPluginException(call.method);
    });

    Future<void> save(String name) => DatabaseService().updateUserProfile(
      userName: name,
      lumiNickname: 'Lumi',
      pronouns: 'cậu',
      lumiPersonality: 'dễ thương',
      userHobbies: '',
    );

    try {
      await save('Bạn');
      await save('Tên mới');
      expect(inserts, 1);
      expect(updates, 1);
    } finally {
      await DatabaseService().closeDatabase();
      messenger.setMockMethodCallHandler(database, null);
    }
  });
}
