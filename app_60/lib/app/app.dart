import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_brand.dart';
import '../core/l10n/app_locale.dart';
import '../core/themes/app_theme.dart';
import '../presentation/providers/locale/locale_notifier.dart';
import '../presentation/widgets/kiosk_frame.dart';
import 'routes/app_routes.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final uiLocale = ref.watch(localeControllerProvider.select((s) => s.ui));

    return MaterialApp.router(
      title: kAppDisplayName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: uiLocale.asLocale,
      supportedLocales: AppLocale.supported.map((e) => e.asLocale).toList(growable: false),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      localeResolutionCallback: (device, supported) {
        if (device == null) {
          return uiLocale.asLocale;
        }
        for (final locale in supported) {
          if (locale.languageCode == device.languageCode) {
            return locale;
          }
        }
        return uiLocale.asLocale;
      },
      routerConfig: router,
      builder: (context, child) {
        return KioskFrame(child: child ?? const SizedBox.shrink());
      },
    );
  }
}
