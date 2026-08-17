import 'package:flutter/material.dart';

class AppSizes {
  AppSizes._();

  static const double paddingSmall = 8;
  static const double padding = 16;
  static const double paddingLarge = 24;
  static const double radius = 12;
  static const double desktopNavigationWidth = 220;
  static const double compactBreakpoint = 800;

  static bool isCompact(BuildContext context) {
    return MediaQuery.sizeOf(context).width < compactBreakpoint;
  }
}
