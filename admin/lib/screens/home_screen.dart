import 'package:flutter/material.dart';

import '../api/admin_api_client.dart';
import '../nav/admin_catalog.dart';
import '../state/app_state.dart';
import '../widgets/icon_grid.dart';
import 'feature_page.dart';
import 'module_screen.dart';
import 'ops_pages.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  OpsAlertsInfo? _alerts;
  Object? _alertError;

  AppState get appState => widget.appState;

  @override
  void initState() {
    super.initState();
    _loadAlerts();
  }

  Future<void> _loadAlerts() async {
    try {
      final info = await appState.client.opsAlerts();
      if (!mounted) return;
      setState(() {
        _alerts = info;
        _alertError = null;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _alertError = err);
    }
  }

  void _openSync() {
    final system = adminModules.where((m) => m.id == 'system').firstOrNull;
    final item = system?.items.where((i) => i.id == AdminFeature.systemSync).firstOrNull;
    if (system == null || item == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FeaturePage(appState: appState, moduleTitle: system.title, item: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final identity = appState.identity;
    return Scaffold(
      appBar: AppBar(
        title: const Text('管理端'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Center(
              child: Text(
                identity?.isSuper == true
                    ? '超管'
                    : (identity?.displayName.isNotEmpty == true ? identity!.displayName : (identity?.role ?? '')),
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ),
          IconButton(
            tooltip: '退出',
            onPressed: () => appState.logout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_alertError != null)
            Material(
              color: Colors.red.shade50,
              child: ListTile(
                leading: const Icon(Icons.cloud_off, color: Colors.red),
                title: const Text('无法连接服务器 / Sheet 状态'),
                subtitle: Text('$_alertError', maxLines: 2, overflow: TextOverflow.ellipsis),
                onTap: _loadAlerts,
              ),
            )
          else
            HomeAlertsBanner(info: _alerts, onOpenSync: _openSync),
          Expanded(
            child: IconGrid(
              items: [
                for (final m in modulesFor(identity?.isSuper ?? false, identity?.permissions ?? const []))
                  IconGridItem(
                    icon: m.icon,
                    label: m.title,
                    color: m.color,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ModuleScreen(appState: appState, module: m),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
