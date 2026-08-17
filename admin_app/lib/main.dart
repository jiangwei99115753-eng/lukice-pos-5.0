import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'brand.dart';
import 'l10n/l10n.dart';
import 'ops/background_op.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'state/app_state.dart';

void main() {
  final appState = AppState();
  appState.restore();
  runApp(LukicePosAdminApp(appState: appState));
}

class LukicePosAdminApp extends StatelessWidget {
  const LukicePosAdminApp({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final loc = L10n.materialLocale(appState.uiLocale);
        return MaterialApp(
          title: appState.t('app.title', fallback: kAdminDisplayNameZh),
          scaffoldMessengerKey: adminMessengerKey,
          debugShowCheckedModeBanner: false,
          locale: Locale(loc),
          supportedLocales: const [
            Locale('zh'),
            Locale('en'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00695C)),
            useMaterial3: true,
          ),
          home: appState.restoring
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : appState.isLoggedIn
                  ? HomeScreen(appState: appState)
                  : LoginScreen(appState: appState),
        );
      },
    );
  }
}
