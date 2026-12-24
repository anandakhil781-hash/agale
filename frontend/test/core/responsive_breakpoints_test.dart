import 'package:flutter_test/flutter_test.dart';
import 'package:nikkoo_curtains/core/utils/responsive_breakpoints.dart';

void main() {
  group('ResponsiveBreakpoints', () {
    test('classifies mobile, tablet, and desktop widths accurately', () {
      expect(ResponsiveBreakpoints.classify(375), DeviceScreenType.mobile);
      expect(ResponsiveBreakpoints.classify(599), DeviceScreenType.mobile);
      expect(ResponsiveBreakpoints.classify(600), DeviceScreenType.tablet);
      expect(ResponsiveBreakpoints.classify(900), DeviceScreenType.tablet);
      expect(ResponsiveBreakpoints.classify(1023), DeviceScreenType.tablet);
      expect(ResponsiveBreakpoints.classify(1024), DeviceScreenType.desktop);
      expect(ResponsiveBreakpoints.classify(1440), DeviceScreenType.desktop);
    });

    test('returns expected grid columns and horizontal padding per breakpoint', () {
      expect(ResponsiveBreakpoints.gridColumns(390), 1);
      expect(ResponsiveBreakpoints.gridColumns(768), 2);
      expect(ResponsiveBreakpoints.gridColumns(1280), 3);

      expect(ResponsiveBreakpoints.horizontalPadding(390), 16);
      expect(ResponsiveBreakpoints.horizontalPadding(768), 32);
      expect(ResponsiveBreakpoints.horizontalPadding(1280), 48);
    });
  });
}
