import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:edumate_app/app.dart';

void main() {
  testWidgets('EduMateApp builds dashboard with character and Arabic RTL layout', (WidgetTester tester) async {
    // Provide a large enough surface to render dashboard
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const EduMateApp());
    await tester.pump(const Duration(milliseconds: 200));

    // Verify app title or character name in Arabic
    expect(find.textContaining('إيدوميت'), findsWidgets);
    expect(find.textContaining('مشمش'), findsWidgets);

    // Verify privacy banner exists
    expect(find.byIcon(Icons.security), findsOneWidget);

    // Verify 9 character behavior chips exist
    expect(find.byType(ChoiceChip), findsNWidgets(9));
  });
}
