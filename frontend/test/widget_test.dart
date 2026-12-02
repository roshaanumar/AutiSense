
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

    // Check the screen title.
    expect(find.text('My Children'), findsOneWidget);

    // Check the empty-state message.
    expect(find.text('No child profiles yet'), findsOneWidget);

    // Check the Add Child button.
    expect(find.text('Add Child'), findsOneWidget);

    // Open the Add Child screen.
    await tester.tap(
      find.widgetWithText(ElevatedButton, 'Add Child'),
    );

    await tester.pumpAndSettle();

    // Verify navigation.
    expect(find.text('Add Child'), findsOneWidget);
    expect(find.text('Child Name'), findsOneWidget);
  });
}
