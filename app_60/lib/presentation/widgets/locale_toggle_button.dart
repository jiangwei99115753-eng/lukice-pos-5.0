import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_locale.dart';
import '../providers/locale/locale_notifier.dart';

/// Single control that shows the current UI language; tap opens a picker.
class LocaleToggleButton extends ConsumerWidget {
  const LocaleToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeControllerProvider).ui;
    final scheme = Theme.of(context).colorScheme;

    return PopupMenuButton<AppLocale>(
      tooltip: current.nativeLabel,
      onSelected: (locale) {
        ref.read(localeControllerProvider.notifier).setUiLocale(locale);
      },
      itemBuilder: (context) => [
        for (final locale in AppLocale.supported)
          CheckedPopupMenuItem<AppLocale>(
            value: locale,
            checked: locale == current,
            child: Text(locale.nativeLabel),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.language, size: 20, color: scheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(
              current.nativeLabel,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            Icon(Icons.arrow_drop_down, size: 20, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
