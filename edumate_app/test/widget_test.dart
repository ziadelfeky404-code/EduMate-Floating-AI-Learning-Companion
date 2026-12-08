import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:edumate_app/app.dart';

void main() {
  testWidgets('EduMateApp completes onboarding and builds the Arabic dashboard',
      (WidgetTester tester) async {
    // Provide a large enough surface to render dashboard
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const EduMateApp());
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('رفيق صغير، تعلّم كبير'), findsOneWidget);
    await tester.tap(find.text('متابعة'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('متابعة'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('ابدأ التعلّم'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('إيدوميت'), findsWidgets);
    expect(find.textContaining('رفيقك في التعلّم'), findsWidgets);
    expect(find.byIcon(Icons.shield_rounded), findsOneWidget);

    // Character states are shown as ChoiceChips on the dashboard.
    expect(find.byType(ChoiceChip), findsNWidgets(10));
  });
}
