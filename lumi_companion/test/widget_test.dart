import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lumi_companion/main.dart';
import 'package:lumi_companion/widgets/lumi_splash_screen.dart';

void main() {
  testWidgets('Lumi AI smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
      'Lumi AI',
    );
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .debugShowCheckedModeBanner,
      isFalse,
    );
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('chỉ hiện màn hình chờ khi ứng dụng đang tải', (tester) async {
    const storage = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final pendingRead = Completer<String?>();
    messenger.setMockMethodCallHandler(storage, (call) async {
      if (call.method == 'read') return pendingRead.future;
      throw MissingPluginException(call.method);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(storage, null));

    await tester.pumpWidget(const MyApp());
    expect(find.byType(LumiSplashScreen), findsOneWidget);
    expect(find.text('Người bạn đồng hành của cậu'), findsOneWidget);
    final appearance = find.byKey(const ValueKey('lumi-splash-appearance'));
    final initial = tester.widget<Opacity>(appearance).opacity;
    await tester.pump(const Duration(milliseconds: 260));
    expect(tester.widget<Opacity>(appearance).opacity, greaterThan(initial));

    pendingRead.completeError(PlatformException(code: 'UNAVAILABLE'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(LumiSplashScreen), findsNothing);
    expect(
      find.text('Không thể tải dữ liệu Lumi. Hãy thử lại.'),
      findsOneWidget,
    );
  });

  testWidgets('màn hình chờ hỗ trợ giảm chuyển động và chữ lớn', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: const TextScaler.linear(2),
          ),
          child: child!,
        ),
        home: const LumiSplashScreen(),
      ),
    );
    await tester.pump();
    expect(
      tester
          .widget<Opacity>(find.byKey(const ValueKey('lumi-splash-appearance')))
          .opacity,
      1,
    );
    expect(find.text('Lumi AI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
