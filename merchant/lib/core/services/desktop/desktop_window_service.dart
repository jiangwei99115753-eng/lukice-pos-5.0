import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import '../../app_brand.dart';

/// Desktop-only borderless fullscreen (kiosk) preference.
class DesktopWindowService {
  DesktopWindowService._();

  static const prefsKey = 'desktop_kiosk_mode';

  static bool get isDesktop {
    if (kIsWeb) {
      return false;
    }
    return Platform.isLinux || Platform.isWindows || Platform.isMacOS;
  }

  static bool readKioskEnabled(SharedPreferences prefs) {
    return prefs.getBool(prefsKey) ?? false;
  }

  /// Call once after [WidgetsFlutterBinding.ensureInitialized], before [runApp].
  static Future<void> bootstrap(SharedPreferences prefs) async {
    if (!isDesktop) {
      return;
    }
    await windowManager.ensureInitialized();
    final kiosk = readKioskEnabled(prefs);
    const defaultSize = Size(1280, 800);
    final options = WindowOptions(
      size: defaultSize,
      minimumSize: const Size(960, 600),
      center: true,
      backgroundColor: const Color(0x00000000),
      skipTaskbar: false,
      title: kAppDisplayName,
      titleBarStyle: kiosk ? TitleBarStyle.hidden : TitleBarStyle.normal,
      fullScreen: kiosk,
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      await applyKioskMode(enabled: kiosk, prefs: prefs, persist: false);
      await windowManager.show();
      await windowManager.focus();
    });
  }

  /// Toggle borderless fullscreen. Persist when [persist] is true.
  static Future<void> applyKioskMode({
    required bool enabled,
    required SharedPreferences prefs,
    bool persist = true,
  }) async {
    if (!isDesktop) {
      return;
    }
    if (persist) {
      await prefs.setBool(prefsKey, enabled);
    }
    if (enabled) {
      await windowManager.setTitleBarStyle(TitleBarStyle.hidden);
      await windowManager.setFullScreen(true);
    } else {
      await windowManager.setFullScreen(false);
      await windowManager.setTitleBarStyle(TitleBarStyle.normal);
      await windowManager.setSize(const Size(1280, 800));
      await windowManager.center();
    }
  }
}
