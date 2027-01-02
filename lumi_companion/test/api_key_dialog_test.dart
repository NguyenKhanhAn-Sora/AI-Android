import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/main.dart';
import 'package:lumi_companion/screens/api_key_setup_screen.dart';
import 'package:lumi_companion/screens/floating_overlay_screen.dart';
import 'package:lumi_companion/screens/setup_screen.dart';
import 'package:lumi_companion/services/database_service.dart';
import 'package:lumi_companion/widgets/draggable_character.dart';
import 'package:lumi_companion/widgets/api_key_edit_dialog.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  databaseFactory = databaseFactorySqflitePlugin;
  const database = MethodChannel('com.tekartik.sqflite');
  const storage = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  const overlay = MethodChannel('com.example.lumi_companion/overlay');
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  String? savedKey;
  var profileComplete = true;
  var failWrite = false;
  var failRead = false;
  var failProfile = false;
  var writes = 0;

  setUp(() {
    savedKey = null;
    profileComplete = true;
    failWrite = false;
    failRead = false;
    failProfile = false;
    writes = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(storage, (call) async {
      switch (call.method) {
        case 'read':
          if (failRead) throw PlatformException(code: 'FAILED');
          return call.arguments['key'] == 'gemini_api_key' ? savedKey : null;
        case 'write':
          writes++;
          if (failWrite) throw PlatformException(code: 'FAILED');
          savedKey = call.arguments['value'] as String;
          return null;
      }
      throw MissingPluginException(call.method);
    });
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
          if (sql.contains('chat_history')) return [];
          if (sql.contains('SELECT id FROM user_profile')) return [];
          if (failProfile) throw PlatformException(code: 'FAILED');
          if (!profileComplete) return [];
          return [
            {
              'userName': 'Bạn',
              'lumiNickname': 'Lumi',
              'pronouns': 'cậu',
              'lumiPersonality': 'dễ thương',
              'userHobbies': '',
              'isSetupComplete': 1,
              'createdAt': '2027-01-01T00:00:00.000',
            },
          ];
        case 'execute':
        case 'closeDatabase':
          return null;
        case 'insert':
          profileComplete = true;
          return 1;
      }
      throw MissingPluginException(call.method);
    });
  });

  tearDown(() async {
    await DatabaseService().closeDatabase();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(storage, null);
    messenger.setMockMethodCallHandler(database, null);
    messenger.setMockMethodCallHandler(overlay, null);
    messenger.setMockMethodCallHandler(permissions, null);
    debugDefaultTargetPlatformOverride = null;
  });

  Future<void> tapSaveKey(WidgetTester tester) async {
    tester.binding.focusManager.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final button = find.text('Lưu và bắt đầu');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('hồ sơ xong phải nhập key trước khi vào giao diện chính', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byType(ApiKeySetupScreen), findsOneWidget);
    expect(find.text('Hiển thị Lumi (Android)'), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isTrue);
    expect(field.maxLines, 1);
    expect(field.decoration?.hintText, 'Nhập API key');
    expect(find.textContaining('Gemini'), findsNothing);
    expect(find.textContaining('aistudio'), findsNothing);
    expect(find.textContaining('bộ nhớ'), findsNothing);
    await tester.enterText(find.byType(TextField), '   ');
    await tapSaveKey(tester);
    expect(find.text('Vui lòng nhập API key.'), findsOneWidget);
    expect(writes, 0);
    await tester.enterText(find.byType(TextField), '  test-api-key  ');
    await tapSaveKey(tester);
    expect(savedKey, 'test-api-key');
    expect(writes, 1);
    expect(find.byType(ApiKeySetupScreen), findsNothing);
    expect(find.byTooltip('Cài đặt'), findsOneWidget);
    expect(find.text('API Key đã được lưu ✓'), findsNothing);
  });

  testWidgets('lưu hồ sơ trước rồi mới nhập key', (tester) async {
    profileComplete = false;
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byType(SetupScreen), findsOneWidget);
    expect(find.byType(ApiKeySetupScreen), findsNothing);
    await tester.enterText(find.widgetWithText(TextField, 'Tên của cậu'), 'An');
    tester.binding.focusManager.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bắt đầu cùng Lumi  ✦'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu cùng Lumi  ✦'));
    await tester.pumpAndSettle();
    expect(profileComplete, isTrue);
    expect(find.byType(ApiKeySetupScreen), findsOneWidget);
    expect(writes, 0);
  });

  testWidgets('key đã lưu cho phép vào chính và chỉnh sửa', (tester) async {
    savedKey = 'test-api-key';
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byType(ApiKeySetupScreen), findsNothing);
    expect(writes, 0);
    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đổi API key'));
    await tester.pumpAndSettle();
    expect(find.text('API key'), findsOneWidget);
    expect(find.textContaining('aistudio'), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isTrue,
    );
    await tester.enterText(find.byType(TextField), 'test-new-key');
    failWrite = true;
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(savedKey, 'test-api-key');
    expect(find.text('Không thể lưu API key. Hãy thử lại.'), findsOneWidget);
    expect(find.byType(ApiKeyEditDialog), findsOneWidget);
    failWrite = false;
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(savedKey, 'test-new-key');
    expect(find.byType(ApiKeyEditDialog), findsNothing);
  });

  testWidgets('đã có key nhưng chưa có hồ sơ vẫn thiết lập hồ sơ trước', (
    tester,
  ) async {
    profileComplete = false;
    savedKey = 'test-api-key';
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byType(SetupScreen), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Tên của cậu'), 'An');
    tester.binding.focusManager.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bắt đầu cùng Lumi  ✦'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu cùng Lumi  ✦'));
    await tester.pumpAndSettle();
    expect(find.byType(ApiKeySetupScreen), findsNothing);
    expect(find.byTooltip('Cài đặt'), findsOneWidget);
    expect(writes, 0);
  });

  testWidgets('key rỗng đã lưu không cho qua; lỗi lưu có thể thử lại', (
    tester,
  ) async {
    savedKey = '   ';
    failWrite = true;
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byType(ApiKeySetupScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'test-api-key');
    await tapSaveKey(tester);
    expect(find.text('Không thể lưu API key. Hãy thử lại.'), findsOneWidget);
    expect(find.byType(ApiKeySetupScreen), findsOneWidget);
    expect(savedKey, '   ');
    failWrite = false;
    await tapSaveKey(tester);
    expect(savedKey, 'test-api-key');
    expect(find.byType(ApiKeySetupScreen), findsNothing);
  });

  testWidgets('lỗi đọc key hiện thử lại, không bỏ qua bước thiết lập', (
    tester,
  ) async {
    failRead = true;
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(
      find.text('Không thể tải dữ liệu Lumi. Hãy thử lại.'),
      findsOneWidget,
    );
    expect(find.byType(ApiKeySetupScreen), findsNothing);
    failRead = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.byType(ApiKeySetupScreen), findsOneWidget);
  });

  testWidgets('lỗi đọc hồ sơ không chuyển sang tạo hồ sơ mới', (tester) async {
    failProfile = true;
    savedKey = 'test-api-key';
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(
      find.text('Không thể tải dữ liệu Lumi. Hãy thử lại.'),
      findsOneWidget,
    );
    expect(find.byType(SetupScreen), findsNothing);
    failProfile = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Cài đặt'), findsOneWidget);
  });

  testWidgets('bước nhập key dùng được trên màn hình nhỏ và chữ lớn', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: ApiKeySetupScreen(onSave: (_) async {}),
      ),
    );
    await tester.ensureVisible(find.text('Lưu và bắt đầu'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('mở lại Floating và mở màn hình cảm xúc không lỗi trạng thái', (
    tester,
  ) async {
    savedKey = 'test-api-key';
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Emotions'));
    await tester.tap(find.text('Emotions'));
    await tester.pumpAndSettle();
    expect(find.text('Lumi Emotion Showcase'), findsOneWidget);
    await tester.tap(find.text('happy'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pageBack();
    await tester.pumpAndSettle();

    for (var i = 0; i < 2; i++) {
      await tester.ensureVisible(find.text('Trong app'));
      await tester.tap(find.text('Trong app'));
      await tester.pumpAndSettle();
      expect(find.byType(FloatingOverlayScreen), findsOneWidget);
      expect(find.byType(DraggableCharacterWidget), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Chat Nhanh Với Lumi 💬'), findsOneWidget);
      await tester.ensureVisible(find.text('Đóng'));
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(FloatingOverlayScreen));
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('chỉ báo Lumi nổi sau khi khởi động thành công', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    savedKey = 'test-api-key';
    var active = false;
    var startFails = false;
    var starts = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(permissions, (call) async {
      if (call.method == 'checkPermissionStatus') return 1;
      throw MissingPluginException(call.method);
    });
    messenger.setMockMethodCallHandler(overlay, (call) async {
      switch (call.method) {
        case 'isOverlayActive':
          return active;
        case 'startOverlay':
          starts++;
          if (startFails)
            throw PlatformException(code: 'FAILED', message: 'lỗi thử nghiệm');
          active = true;
          return true;
        case 'stopOverlay':
          active = false;
          return true;
      }
      throw MissingPluginException(call.method);
    });

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('Lumi chưa hiển thị trên màn hình 💤'), findsOneWidget);
    expect(starts, 0);

    await tester.tap(find.text('Hiển thị Lumi (Android)'));
    await tester.pumpAndSettle();
    expect(find.text('Lumi đang nổi trên màn hình 👀'), findsOneWidget);
    expect(starts, 1);
    await tester.tap(find.text('Ẩn Lumi'));
    await tester.pumpAndSettle();
    expect(find.text('Lumi chưa hiển thị trên màn hình 💤'), findsOneWidget);

    startFails = true;
    await tester.tap(find.text('Hiển thị Lumi (Android)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Không thể bật hoặc ẩn Lumi'), findsOneWidget);
    expect(find.text('Ẩn Lumi'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('không bật Lumi nếu người dùng từ chối quyền nổi', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    savedKey = 'test-api-key';
    var starts = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(permissions, (call) async {
      if (call.method == 'checkPermissionStatus') return 0;
      if (call.method == 'requestPermissions') {
        return {for (final value in call.arguments as List) value: 0};
      }
      throw MissingPluginException(call.method);
    });
    messenger.setMockMethodCallHandler(overlay, (call) async {
      if (call.method == 'isOverlayActive') return false;
      if (call.method == 'startOverlay') starts++;
      return true;
    });
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hiển thị Lumi (Android)'));
    await tester.pumpAndSettle();
    expect(starts, 0);
    expect(find.textContaining('Hãy cho phép Lumi'), findsOneWidget);
    expect(find.text('Ẩn Lumi'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets(
    'chỉ bật nghe câu gọi sau đồng ý, cấp quyền và Android xác nhận',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      savedKey = 'test-api-key';
      var wakeActive = false;
      var microphoneGranted = false;
      var startFails = false;
      var starts = 0;
      var requests = 0;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(permissions, (call) async {
        if (call.method == 'checkPermissionStatus') return 1;
        if (call.method == 'requestPermissions') {
          requests++;
          return {
            for (final value in call.arguments as List)
              value: microphoneGranted ? 1 : 0,
          };
        }
        throw MissingPluginException(call.method);
      });
      messenger.setMockMethodCallHandler(overlay, (call) async {
        switch (call.method) {
          case 'isOverlayActive':
            return true;
          case 'isWakeActive':
            return wakeActive;
          case 'startWake':
            starts++;
            if (startFails) {
              throw PlatformException(code: 'FAILED', message: 'lỗi mở micro');
            }
            wakeActive = true;
            return true;
          case 'stopWake':
            wakeActive = false;
            return true;
        }
        throw MissingPluginException(call.method);
      });

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      final toggle = find.text('Gọi “Lumi ơi”');
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(requests, 0);
      expect(starts, 0);

      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bật'));
      await tester.pumpAndSettle();
      expect(starts, 0);
      expect(find.textContaining('Cần cho phép micro'), findsOneWidget);

      microphoneGranted = true;
      startFails = true;
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bật'));
      await tester.pumpAndSettle();
      expect(find.text('lỗi mở micro'), findsOneWidget);
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Gọi “Lumi ơi”'),
            )
            .value,
        isFalse,
      );

      startFails = false;
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bật'));
      await tester.pumpAndSettle();
      expect(wakeActive, isTrue);
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Gọi “Lumi ơi”'),
            )
            .value,
        isTrue,
      );

      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(wakeActive, isFalse);
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Gọi “Lumi ơi”'),
            )
            .value,
        isFalse,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
