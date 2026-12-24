import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nikkoo_curtains/core/theme/nikkoo_colors.dart';
import 'package:nikkoo_curtains/core/theme/nikkoo_theme.dart';
import 'package:nikkoo_curtains/core/widgets/nikkoo_buttons.dart';
import 'package:nikkoo_curtains/core/widgets/nikkoo_error_state.dart';
import 'package:nikkoo_curtains/core/widgets/nikkoo_form_fields.dart';
import 'package:nikkoo_curtains/core/widgets/nikkoo_loading_state.dart';
import 'package:nikkoo_curtains/core/widgets/nikkoo_section_heading.dart';
import 'package:nikkoo_curtains/shared/widgets/nikkoo_product_card.dart';

void main() {
  Widget wrapWithTheme(Widget child) {
    return MaterialApp(
      theme: NikkooTheme.light(useGoogleFonts: false),
      home: Scaffold(
        body: SingleChildScrollView(child: child),
      ),
    );
  }

  testWidgets('NikkooTheme exposes pastel palette extension and warm white scaffold', (tester) async {
    late NikkooPaletteExtension? palette;
    late Color scaffoldColor;

    await tester.pumpWidget(
      MaterialApp(
        theme: NikkooTheme.light(useGoogleFonts: false),
        home: Builder(
          builder: (context) {
            palette = Theme.of(context).extension<NikkooPaletteExtension>();
            scaffoldColor = Theme.of(context).scaffoldBackgroundColor;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(scaffoldColor, NikkooColors.warmWhite);
    expect(palette, isNotNull);
    expect(palette!.pastelPink, NikkooColors.pastelPink);
    expect(palette!.lavender, NikkooColors.lavender);
    expect(palette!.butterYellow, NikkooColors.butterYellow);
    expect(palette!.sageGreen, NikkooColors.sageGreen);
    expect(palette!.lightPeach, NikkooColors.lightPeach);
    expect(palette!.softSkyBlue, NikkooColors.softSkyBlue);
  });

  testWidgets('Design system components render and handle interactions', (tester) async {
    var primaryTapped = false;
    var secondaryTapped = false;
    var retried = false;

    await tester.pumpWidget(
      wrapWithTheme(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const NikkooSectionHeading(
              eyebrow: 'Catalogue',
              title: 'Bespoke Drapery',
              subtitle: 'Crafted to fit every window.',
            ),
            NikkooPrimaryButton(
              label: 'Primary Action',
              onPressed: () => primaryTapped = true,
            ),
            NikkooSecondaryButton(
              label: 'Secondary Action',
              onPressed: () => secondaryTapped = true,
            ),
            const NikkooProductCard(
              title: 'Sheer Linen',
              category: 'Curtains',
              description: 'Soft daylight diffusion.',
              priceHint: 'Custom quote',
              swatches: [NikkooColors.pastelPink, NikkooColors.sageGreen],
            ),
            const NikkooTextField(
              label: 'Full Name',
              hintText: 'Enter name',
            ),
            NikkooDropdownField<String>(
              label: 'Room',
              value: 'living',
              items: const [
                DropdownMenuItem(value: 'living', child: Text('Living Room')),
              ],
              onChanged: (_) {},
            ),
            const NikkooLoadingState(message: 'Loading fabrics...'),
            NikkooErrorState(
              message: 'Could not load catalogue.',
              onRetry: () => retried = true,
            ),
          ],
        ),
      ),
    );

    await tester.ensureVisible(find.text('Primary Action'));
    await tester.tap(find.text('Primary Action'));
    await tester.ensureVisible(find.text('Secondary Action'));
    await tester.tap(find.text('Secondary Action'));
    await tester.ensureVisible(find.text('Try again'));
    await tester.tap(find.text('Try again'));

    expect(primaryTapped, isTrue);
    expect(secondaryTapped, isTrue);
    expect(retried, isTrue);
    expect(find.text('Sheer Linen'), findsOneWidget);
    expect(find.text('Loading fabrics...'), findsOneWidget);
    expect(find.text('Could not load catalogue.'), findsOneWidget);
  });
}
