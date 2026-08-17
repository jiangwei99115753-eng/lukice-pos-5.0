import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'manual_page.dart';

class MerchantOnboardPage extends StatelessWidget {
  const MerchantOnboardPage({super.key, required this.appState, this.onCreate});
  final AppState appState;
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (onCreate != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: onCreate,
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: Text(appState.t('onboard.goCreate')),
              ),
            ),
          ),
        Expanded(
          child: AdminManualPage(appState: appState, onlyId: 'merchants'),
        ),
      ],
    );
  }
}
