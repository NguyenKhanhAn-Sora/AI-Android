import 'package:flutter_test/flutter_test.dart';

import 'package:lumi_companion/main.dart';

void main() {
  testWidgets('Lumi Companion smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that the home page renders
    expect(find.text('Lumi Companion v1.0'), findsOneWidget);
    expect(find.text('Show Lumi'), findsOneWidget);
  });
}

