import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nikkoo_curtains/app/app.dart';

void main() {
  Future<void> pumpDesktop(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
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

  testWidgets('Homepage renders all required sections and sample badges', (tester) async {
    await pumpDesktop(tester);

    expect(find.text('Windows deserve a little more love.'), findsOneWidget);
    expect(
      find.text(
        'Discover beautiful curtains and blinds, carefully selected for your home. From fabric selection to final installation, we take care of everything.',
      ),
      findsOneWidget,
    );
    expect(find.text('Explore Collections'), findsAtLeastNWidgets(1));
    expect(find.text('WHY CHOOSE NIKKOO?'), findsOneWidget);
    expect(find.text('Design to Done in 4 Steps'), findsOneWidget);
    expect(find.text('Appointment'), findsOneWidget);
    expect(find.text('Home Visit'), findsOneWidget);
    expect(find.text('Customisation'), findsOneWidget);
    expect(find.text('Installation'), findsOneWidget);
    expect(find.text('Curated Sample Pairings'), findsOneWidget);
    expect(find.text('Sample Room Concepts'), findsOneWidget);
    expect(find.text('Sample Placeholders'), findsOneWidget);
    expect(find.text('Frequently Asked Questions'), findsOneWidget);
  });

  testWidgets('Product pages render all required product sections', (tester) async {
    await pumpDesktop(tester);

    for (final navLabel in ['Curtains', 'Roman Blinds', 'PVC Blinds', 'Wooden Blinds']) {
      final nav = find.widgetWithText(TextButton, navLabel);
      await tester.ensureVisible(nav);
      await tester.tap(nav);
      await tester.pumpAndSettle();

      expect(find.text('Types & Variations'), findsOneWidget);
      expect(find.text('Features & Benefits'), findsOneWidget);
      expect(find.text('Fabric & Material Guide'), findsOneWidget);
      expect(find.text('Sample Colours & Finishes'), findsOneWidget);
      expect(find.text('Suitable Rooms'), findsOneWidget);
      expect(find.text('Maintenance Instructions'), findsOneWidget);
      expect(find.text('Sample Room Photographs'), findsOneWidget);
    }
  });

  testWidgets('Projects filter, About, Contact, and Booking form work cleanly', (tester) async {
    await pumpDesktop(tester);

    final projectsNav = find.widgetWithText(TextButton, 'Projects');
    await tester.ensureVisible(projectsNav);
    await tester.tap(projectsNav);
    await tester.pumpAndSettle();
    expect(find.text('Room Inspiration & Sample Concepts'), findsOneWidget);
    final pvcChip = find.widgetWithText(ChoiceChip, 'PVC Blinds');
    await tester.ensureVisible(pvcChip);
    await tester.tap(pvcChip);
    await tester.pumpAndSettle();
    expect(find.text('Bright Kitchen Moisture-Safe PVC Blinds'), findsOneWidget);

    final aboutNav = find.widgetWithText(TextButton, 'About');
    await tester.ensureVisible(aboutNav);
    await tester.tap(aboutNav);
    await tester.pumpAndSettle();
    expect(find.text('Principles Behind Every Window'), findsOneWidget);

    final contactNav = find.widgetWithText(TextButton, 'Contact');
    await tester.ensureVisible(contactNav);
    await tester.tap(contactNav);
    await tester.pumpAndSettle();
    expect(find.text('Let’s Talk About Your Windows'), findsOneWidget);

    await tester.tap(find.text('Free Consultation').first);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Your home consultation and measurement appointment is completely free. Our team will visit your location, understand your requirements and help you choose the right products.',
      ),
      findsOneWidget,
    );
    expect(find.text('Submit Free Consultation Request'), findsOneWidget);
  });

  testWidgets('Category page opens ProductDetailPage and Projects opens Before/After modal',
      (tester) async {
    await pumpDesktop(tester);

    final curtainsNav = find.widgetWithText(TextButton, 'Curtains');
    await tester.ensureVisible(curtainsNav);
    await tester.tap(curtainsNav);
    await tester.pumpAndSettle();

    final productCard = find.text('Cloud Linen Sheer Curtain');
    await tester.ensureVisible(productCard);
    await tester.tap(productCard);
    await tester.pumpAndSettle();

    expect(find.text('Belgian Linen-Poly Blend (190 GSM)'), findsOneWidget);
    expect(find.text('Maintenance Instructions'), findsOneWidget);

    final projectsNav = find.widgetWithText(TextButton, 'Projects');
    await tester.ensureVisible(projectsNav);
    await tester.tap(projectsNav);
    await tester.pumpAndSettle();

    final projectCard = find.text('Sunlit Living Room Sheer & Linen Pair');
    await tester.ensureVisible(projectCard);
    await tester.tap(projectCard);
    await tester.pumpAndSettle();

    expect(find.text('Before & After'), findsOneWidget);
    await tester.tap(find.text('Before & After'));
    await tester.pumpAndSettle();
    expect(find.text('Before (Sample)'), findsOneWidget);
    expect(find.text('After (Sample)'), findsOneWidget);
  });
}
