import 'package:flutter/foundation.dart';

class PlatformLayout {
  PlatformLayout._();

  static bool get isDesktopLayout {
    if (kIsWeb) {
      return true;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.windows:
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
        return true;

      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        return false;
    }
  }

  static bool get isMobileLayout {
    return !isDesktopLayout;
  }
}