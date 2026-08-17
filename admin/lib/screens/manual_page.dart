import 'package:flutter/material.dart';

import '../l10n/manual_doc.dart';
import '../state/app_state.dart';

class AdminManualPage extends StatelessWidget {
  const AdminManualPage({super.key, required this.appState, this.onlyId});
  final AppState appState;
  final String? onlyId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final chapters = onlyId == null
            ? AdminManual.chapters(appState.uiLocale)
            : [AdminManual.onboard(appState.uiLocale)];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Text(appState.t('manual.hint'), style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            for (final c in chapters)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ExpansionTile(
                  initiallyExpanded: onlyId != null || c.id == 'overview',
                  title: Text(c.title),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SelectableText(c.body),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
