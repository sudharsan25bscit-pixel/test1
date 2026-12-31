import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rainwater_calculator/app.dart';

void main() {
  testWidgets('IdeaNest renders homepage and navigation destinations',
      (tester) async {
    await tester.pumpWidget(const IdeaNestApp());
    await tester.pumpAndSettle();

    expect(find.text('IdeaNest'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('Saved'), findsWidgets);
    expect(find.text('Workspace'), findsOneWidget);
    expect(find.text('New Idea'), findsWidgets);
  });

  testWidgets('Category filter updates visible ideas', (tester) async {
    await tester.pumpWidget(const IdeaNestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Design').first);
    await tester.pumpAndSettle();

    expect(find.text('Design Ideas'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Gesture-Driven 3D UI Wireframer'), findsOneWidget);
  });
}
