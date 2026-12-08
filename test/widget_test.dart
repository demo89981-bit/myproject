import 'package:flutter_test/flutter_test.dart';

import 'package:myproject/main.dart';

void main() {
  testWidgets(
    'Smart Notes+ app starts',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const SmartNotesApp(),
      );

      await tester.pump();

      expect(
        find.byType(SmartNotesApp),
        findsOneWidget,
      );
    },
  );
}