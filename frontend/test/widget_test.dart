import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nikkoo_curtains/app/app.dart';

void main() {
  Future<void> pumpAppAtSize(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: NikkooApp(useGoogleFonts: false),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Desktop layout renders nav links and navigates across routes', (tester) async {
    await pumpAppAtSize(tester, const Size(1280, 900));

    expect(find.text('Nikkoo Curtains'), findsAtLeastNWidgets(1));
    expect(find.text('Windows deserve a little more love.'), findsOneWidget);
    expect(find.text('Book a Free Home Appointment'), findsAtLeastNWidgets(1));
    expect(find.text('Explore Collections'), findsAtLeastNWidgets(1));

    final curtainsNav = find.widgetWithText(TextButton, 'Curtains');
    await tester.ensureVisible(curtainsNav);
    await tester.tap(curtainsNav);
    await tester.pumpAndSettle();
    expect(find.text('Tailored Curtains & Sheer Drapery'), findsOneWidget);

    final romanNav = find.widgetWithText(TextButton, 'Roman Blinds');
    await tester.ensureVisible(romanNav);
    await tester.tap(romanNav);
    await tester.pumpAndSettle();
    expect(find.text('Soft-Fold Roman Blinds'), findsOneWidget);

    await tester.tap(find.text('Free Consultation').first);
    await tester.pumpAndSettle();
    expect(find.text('1. Personal Details'), findsOneWidget);
  });

  testWidgets('Tablet and mobile layouts use menu drawer and sticky booking CTA without overflow',
      (tester) async {
    await pumpAppAtSize(tester, const Size(800, 900));
    expect(find.byIcon(Icons.menu_rounded), findsOneWidget);

    await pumpAppAtSize(tester, const Size(390, 844));
    expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
    expect(find.text('Book Free Appointment'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Book Free Consultation'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'PVC Blinds'));
    await tester.pumpAndSettle();
    expect(find.text('Moisture-Safe PVC Blinds'), findsOneWidget);
  });
}
