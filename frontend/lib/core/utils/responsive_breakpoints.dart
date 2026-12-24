import 'package:flutter/widgets.dart';
import '../constants/app_constants.dart';

/// Device viewport classification for desktop, tablet, and mobile layouts.
enum DeviceScreenType {
  mobile,
  tablet,
  desktop;

  bool get isMobile => this == DeviceScreenType.mobile;
  bool get isTablet => this == DeviceScreenType.tablet;
  bool get isDesktop => this == DeviceScreenType.desktop;
}

/// Breakpoints and responsive helpers for adaptive Flutter Web layouts.
abstract final class ResponsiveBreakpoints {
  static const double mobileMax = 599;
  static const double tabletMax = 1023;

  static DeviceScreenType classify(double width) {
    if (width <= mobileMax) return DeviceScreenType.mobile;
    if (width <= tabletMax) return DeviceScreenType.tablet;
    return DeviceScreenType.desktop;
  }

  static DeviceScreenType of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return classify(width);
  }

  static int gridColumns(double width) {
    return switch (classify(width)) {
      DeviceScreenType.mobile => 1,
      DeviceScreenType.tablet => 2,
      DeviceScreenType.desktop => 3,
    };
  }

  static double horizontalPadding(double width) {
    return switch (classify(width)) {
      DeviceScreenType.mobile => 16,
      DeviceScreenType.tablet => 32,
      DeviceScreenType.desktop => 48,
    };
  }

  static double clampedMaxWidth(double width) {
    return width > AppConstants.maxContentWidth
        ? AppConstants.maxContentWidth
        : width;
  }
}
