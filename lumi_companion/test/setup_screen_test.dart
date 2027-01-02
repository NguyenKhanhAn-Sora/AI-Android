import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumi_companion/screens/setup_screen.dart';
import 'package:lumi_companion/services/database_service.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  databaseFactory = databaseFactorySqflitePlugin;
  const database = MethodChannel('com.tekartik.sqflite');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  List<Object?>? savedArguments;
  var saveFails = false;

  setUp(() {
    savedArguments = null;
    saveFails = false;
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
          return [];
        case 'execute':
        case 'closeDatabase':
          return null;
        case 'insert':
          if (saveFails) throw PlatformException(code: 'FAILED');
          savedArguments = List<Object?>.from(
            call.arguments['arguments'] as List,
          );
          return 1;
      }
      throw MissingPluginException(call.method);
    });
  });

  tearDown(() async {
    await DatabaseService().closeDatabase();
    messenger.setMockMethodCallHandler(database, null);
  });

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    tester.binding.focusManager.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('lưu xưng hô tự nhập và tính cách vào hồ sơ', (tester) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(home: SetupScreen(onSetupComplete: () => completed = true)),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Tên của cậu'),
      '  An  ',
    );
    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Tự nhập'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Cách xưng hô của cậu'),
      '  đồng đội  ',
    );
    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'vui nhộn'));
    await tapVisible(tester, find.text('Bắt đầu cùng Lumi  ✦'));
    expect(completed, isTrue);
    expect(savedArguments, containsAll(['An', 'Lumi', 'đồng đội', 'vui nhộn']));
  });

  testWidgets('không lưu xưng hô tự nhập trống; chuyển lựa chọn vẫn giữ chữ', (
    tester,
  ) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(home: SetupScreen(onSetupComplete: () => completed = true)),
    );
    await tester.enterText(find.widgetWithText(TextField, 'Tên của cậu'), 'An');
    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Tự nhập'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Cách xưng hô của cậu'),
      '   ',
    );
    await tapVisible(tester, find.text('Bắt đầu cùng Lumi  ✦'));
    expect(find.text('Vui lòng nhập cách xưng hô'), findsOneWidget);
    expect(completed, isFalse);
    expect(savedArguments, isNull);
    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Tự nhập'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Cách xưng hô của cậu'),
      'đồng đội',
    );
    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'bạn'));
    expect(
      find.widgetWithText(TextField, 'Cách xưng hô của cậu'),
      findsNothing,
    );
    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Tự nhập'));
    expect(
      tester
          .widget<TextField>(
            find.widgetWithText(TextField, 'Cách xưng hô của cậu'),
          )
          .controller!
          .text,
      'đồng đội',
    );
    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'bạn'));
    await tapVisible(tester, find.text('Bắt đầu cùng Lumi  ✦'));
    expect(savedArguments, contains('bạn'));
    expect(savedArguments, isNot(contains('đồng đội')));
    expect(completed, isTrue);
  });

  testWidgets('nút chọn không có dấu tick và không đổi kích thước', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: SetupScreen(onSetupComplete: () {})),
    );
    final first = find.widgetWithText(ChoiceChip, 'cậu');
    final second = find.widgetWithText(ChoiceChip, 'bạn');
    await tester.ensureVisible(first);
    await tester.pumpAndSettle();
    final before = [tester.getRect(first), tester.getRect(second)];
    await tester.tap(second);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(first).showCheckmark, isFalse);
    expect(tester.widget<ChoiceChip>(second).showCheckmark, isFalse);
    expect(tester.widget<ChoiceChip>(second).selected, isTrue);
    expect([tester.getRect(first), tester.getRect(second)], before);
    final firstPersonality = find.widgetWithText(ChoiceChip, 'dễ thương');
    final secondPersonality = find.widgetWithText(ChoiceChip, 'vui nhộn');
    await tester.ensureVisible(firstPersonality);
    await tester.pumpAndSettle();
    final positions = [
      tester.getRect(firstPersonality),
      tester.getRect(secondPersonality),
    ];
    await tester.tap(secondPersonality);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(firstPersonality).showCheckmark, isFalse);
    expect(tester.widget<ChoiceChip>(secondPersonality).showCheckmark, isFalse);
    expect([
      tester.getRect(firstPersonality),
      tester.getRect(secondPersonality),
    ], positions);
  });

  testWidgets('chữ nhập có màu sáng và tên không được để trống', (
    tester,
  ) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(home: SetupScreen(onSetupComplete: () => completed = true)),
    );
    final name = find.widgetWithText(TextField, 'Tên của cậu');
    expect(
      Theme.of(tester.element(name)).textTheme.bodyLarge?.color,
      Colors.white,
    );
    await tester.enterText(name, '   ');
    await tapVisible(tester, find.text('Bắt đầu cùng Lumi  ✦'));
    expect(find.text('Vui lòng nhập tên của cậu'), findsOneWidget);
    expect(completed, isFalse);
    expect(savedArguments, isNull);
  });

  testWidgets('không hoàn thành khi lưu hồ sơ thất bại', (tester) async {
    saveFails = true;
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(home: SetupScreen(onSetupComplete: () => completed = true)),
    );
    await tester.enterText(find.widgetWithText(TextField, 'Tên của cậu'), 'An');
    await tapVisible(tester, find.text('Bắt đầu cùng Lumi  ✦'));
    expect(completed, isFalse);
    expect(find.textContaining('Lỗi:'), findsOneWidget);
    expect(find.byType(SetupScreen), findsOneWidget);
  });

  testWidgets('màn hình nhỏ và chữ lớn vẫn có thể cuộn và sử dụng', (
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
        home: SetupScreen(onSetupComplete: () {}),
      ),
    );
    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Tự nhập'));
    expect(
      find.widgetWithText(TextField, 'Cách xưng hô của cậu'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Bắt đầu cùng Lumi  ✦'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
