import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_error_codes.dart';
import '../../../../core/themes/app_sizes.dart';
import '../../../providers/auth/auth_notifier.dart';
import '../../../providers/locale/locale_notifier.dart';

/// Lookup table: error code meanings. UI elsewhere shows only Warning codes.
/// Visible to POS admin only.
class ErrorCodesScreen extends ConsumerWidget {
  const ErrorCodesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final user = ref.watch(authNotifierProvider).session?.user;
    final isAuthorized = user?.isPosAdmin == true;

    if (!isAuthorized) {
      return Scaffold(
        appBar: AppBar(title: Text(s.errorCodes)),
        body: Center(child: Text(s.cannotViewErrorCodes)),
      );
    }

    final codes = AppErrors.all;
    final categories = <String>{for (final e in codes) e.category}.toList()..sort();

    return Scaffold(
      appBar: AppBar(title: Text(s.errorCodes)),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.padding),
        children: [
          Text(
            s.errorCodesSupportHint,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSizes.padding),
          for (final category in categories) ...[
            Text(category, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSizes.paddingSmall),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final entry in codes.where((e) => e.category == category))
                    ListTile(
                      dense: true,
                      title: Text(
                        s.warningCopied(entry.code),
                        style: const TextStyle(
                          fontFeatures: [FontFeature.tabularFigures()],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(entry.meaning),
                      onTap: () async {
                        await Clipboard.setData(ClipboardData(text: s.warningCopied(entry.code)));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(s.warningCopied(entry.code))),
                          );
                        }
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.padding),
          ],
        ],
      ),
    );
  }
}
