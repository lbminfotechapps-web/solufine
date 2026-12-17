import 'package:flutter/material.dart';

class ResponsiveBreakpoints {
  ResponsiveBreakpoints._();

  static const double mobile = 600;
  static const double desktop = 1024;
  static const double largeDesktop = 1440;

  static double width(BuildContext context) {
    return MediaQuery.sizeOf(context).width;
  }

  static bool isMobile(BuildContext context) {
    return width(context) < mobile;
  }

  static bool isTablet(BuildContext context) {
    return width(context) >= mobile &&
        width(context) < desktop;
  }

  static bool isDesktop(BuildContext context) {
    return width(context) >= desktop;
  }

  static bool isLargeDesktop(BuildContext context) {
    return width(context) >= largeDesktop;
  }

  static int gridCount(double availableWidth) {
    if (availableWidth >= 1200) return 6;
    if (availableWidth >= 1000) return 5;
    if (availableWidth >= 700) return 4;
    if (availableWidth >= 360) return 3;

    return 2;
  }

  static double pagePadding(BuildContext context) {
    if (isDesktop(context)) return 24;
    if (isTablet(context)) return 16;

    return 10;
  }
}