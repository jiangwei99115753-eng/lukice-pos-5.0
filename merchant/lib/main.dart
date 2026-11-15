import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/di/app_providers.dart';
import 'core/services/database/database_service.dart';
import 'core/services/desktop/desktop_window_service.dart';
import 'core/services/sync/local_ledger_cleanup_service.dart';
import 'core/services/update/app_update_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final initResults = await Future.wait([
    DatabaseService.instance.initialize(),
    SharedPreferences.getInstance(),
  ]);
  final sharedPreferences = initResults[1] as SharedPreferences;
  var androidSdkInt = 0;
  if (Platform.isAndroid) {
    androidSdkInt = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
  }
  await DesktopWindowService.bootstrap(sharedPreferences);
  // After an upgrade, drop cached installer APKs with no UI.
  unawaited(AppUpdateService.cleanupInstalledUpdateApks());
  unawaited(LocalLedgerCleanupService.runIfDue(sharedPreferences));

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        androidSdkIntProvider.overrideWithValue(androidSdkInt),
      ],
      child: const App(),
    ),
  );
}
