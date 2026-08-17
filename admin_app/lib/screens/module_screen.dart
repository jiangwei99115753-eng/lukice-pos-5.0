import 'package:flutter/material.dart';

import '../nav/admin_catalog.dart';
import '../state/app_state.dart';
import '../widgets/icon_grid.dart';
import 'feature_page.dart';

class ModuleScreen extends StatelessWidget {
  const ModuleScreen({super.key, required this.appState, required this.module});

  final AppState appState;
  final AdminModule module;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(appState.t('m.${module.id}', fallback: module.title))),
      body: IconGrid(
        items: [
          for (final item in module.items)
            IconGridItem(
              icon: item.icon,
              label: appState.t('f.${item.id.name}', fallback: item.title),
              color: module.color,
              badge: item.ready == FeatureReady.pending ? '待接线' : null,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => FeaturePage(
                    appState: appState,
                    moduleTitle: module.title,
                    item: item,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
