
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/screens/child_list_screen.dart';

void main() {
  testWidgets('Child List Screen displays correctly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChildListScreen(),
      ),
    );

    // Allow the initial loading request to finish.
    await tester.pumpAndSettle();

    // Check the screen title.
    expect(find.text('My Children'), findsOneWidget);

    // Check the Add Child floating button.
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.text('Add Child'), findsOneWidget);

    // Open the Add Child screen.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    // Verify navigation.
    expect(find.text('Child Name'), findsOneWidget);
  });
}
