import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../ops/update_releases.dart';
import '../printer/admin_printer_profile.dart';
import '../printer/admin_printer_service.dart';
import '../state/app_state.dart';

class SystemLanguagePage extends StatelessWidget {
  const SystemLanguagePage({super.key, required this.appState});
  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(appState.t('f.systemLanguage', fallback: '语言')),
              subtitle: Text(appState.t('lang.hint')),
            ),
            _LocaleTile(
              label: appState.t('lang.ui'),
              value: appState.uiLocale,
              onChanged: (v) => appState.setUiLocale(v),
            ),
            _LocaleTile(
              label: appState.t('lang.receipt'),
              value: appState.receiptLocale,
              onChanged: (v) => appState.setReceiptLocale(v),
            ),
            _LocaleTile(
              label: appState.t('lang.menu'),
              value: appState.menuLocale,
              onChanged: (v) => appState.setMenuLocale(v),
            ),
          ],
        );
      },
    );
  }
}

class _LocaleTile extends StatelessWidget {
  const _LocaleTile({required this.label, required this.value, required this.onChanged});
  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: DropdownButton<String>(
        value: L10n.locales.containsKey(value) ? value : 'zh',
        items: [
          for (final e in L10n.locales.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
        ],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }
}

class SystemPrinterPage extends StatefulWidget {
  const SystemPrinterPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<SystemPrinterPage> createState() => _SystemPrinterPageState();
}

class _SystemPrinterPageState extends State<SystemPrinterPage> {
  final _service = AdminPrinterService();
  List<AdminPrinterProfile> _found = [];
  bool _scanning = false;
  bool _busy = false;
  String? _error;

  AppState get appState => widget.appState;

  String _kindLabel(AdminPrinterKind kind) => switch (kind) {
        AdminPrinterKind.builtIn => appState.t('printer.kind.builtIn'),
        AdminPrinterKind.network => appState.t('printer.kind.network'),
        AdminPrinterKind.usb => appState.t('printer.kind.usb'),
        AdminPrinterKind.bluetooth => appState.t('printer.kind.bluetooth'),
        AdminPrinterKind.ble => appState.t('printer.kind.ble'),
      };

  Future<void> _scan() async {
    setState(() {
      _scanning = true;
      _error = null;
    });
    try {
      final current = appState.printerProfile;
      final found = await _service.scan(
        priorityHost: current?.kind == AdminPrinterKind.network ? current?.address : null,
      );
      if (!mounted) return;
      setState(() => _found = found);
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = '$err');
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<AdminPrinterProfile?> _confirm(AdminPrinterProfile draft) async {
    var paper = draft.paperWidth;
    return showDialog<AdminPrinterProfile>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          return AlertDialog(
            title: Text(appState.t('printer.confirm')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(draft.name, style: Theme.of(ctx).textTheme.titleMedium),
                  Text('${_kindLabel(draft.kind)}${draft.address == null ? '' : ' · ${draft.address}'}'),
                  const SizedBox(height: 12),
                  Text(appState.t('printer.paper')),
                  for (final w in const ['mm58', 'mm72', 'mm80'])
                    RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(w == 'mm58' ? '58mm' : w == 'mm72' ? '72mm' : '80mm'),
                      value: w,
                      groupValue: paper,
                      onChanged: (v) => setLocal(() => paper = v ?? paper),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appState.t('cancel'))),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, draft.copyWith(paperWidth: paper)),
                child: Text(appState.t('save')),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _select(AdminPrinterProfile draft) async {
    final confirmed = await _confirm(draft);
    if (confirmed == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await _service.connect(confirmed);
      await appState.setPrinterProfile(confirmed);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(appState.t('printer.saved'))));
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${appState.t('printer.connectFailed')}: $err')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addManual() async {
    final name = TextEditingController();
    final host = TextEditingController();
    final port = TextEditingController(text: '9100');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(appState.t('printer.manualIp')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: InputDecoration(labelText: appState.t('printer.name'))),
            TextField(
              controller: host,
              decoration: InputDecoration(labelText: appState.t('printer.host'), hintText: appState.t('printer.hostHint')),
            ),
            TextField(
              controller: port,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: appState.t('printer.port')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(appState.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(appState.t('save'))),
        ],
      ),
    );
    final hostText = host.text.trim();
    final nameText = name.text.trim();
    final portText = port.text.trim();
    name.dispose();
    host.dispose();
    port.dispose();
    if (ok != true || hostText.isEmpty || !mounted) return;
    final p = int.tryParse(portText) ?? 9100;
    await _select(
      AdminPrinterProfile(
        id: 'network:$hostText:$p',
        name: nameText.isEmpty ? 'Network $hostText' : nameText,
        kind: AdminPrinterKind.network,
        address: hostText,
        port: p,
        paperWidth: 'mm72',
      ),
    );
  }

  Future<void> _testPrint(AdminPrinterProfile profile) async {
    setState(() => _busy = true);
    try {
      await _service.printText(profile, _sampleReceipt(appState, profile.name));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(appState.t('printed'))));
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${appState.t('printFailed')}: $err')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final current = appState.printerProfile;
        return Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(appState.t('printer.title')),
                  subtitle: Text(appState.t('printer.hint')),
                  trailing: PopupMenuButton<String>(
                    tooltip: appState.t('more'),
                    onSelected: (v) {
                      if (v == 'manual') _addManual();
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'manual', child: Text(appState.t('printer.manualIp'))),
                    ],
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: Icon(current == null ? Icons.print_disabled_outlined : Icons.print_outlined),
                    title: Text(current?.name ?? appState.t('printer.none')),
                    subtitle: Text(
                      current == null
                          ? appState.t('printer.currentHint')
                          : '${_kindLabel(current.kind)} · ${current.paperLabel}${current.address == null ? '' : ' · ${current.address}'}',
                    ),
                    trailing: current == null
                        ? null
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: appState.t('printer.test'),
                                onPressed: _busy ? null : () => _testPrint(current),
                                icon: const Icon(Icons.receipt_long_outlined),
                              ),
                              IconButton(
                                tooltip: appState.t('printer.clear'),
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        await appState.setPrinterProfile(null);
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text(appState.t('printer.cleared'))),
                                          );
                                        }
                                      },
                                icon: const Icon(Icons.clear),
                              ),
                            ],
                          ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: ListTile(leading: const Icon(Icons.error_outline), title: Text(_error!)),
                  ),
                ],
                const SizedBox(height: 16),
                Text(appState.t('printer.scanResults'), style: Theme.of(context).textTheme.titleMedium),
                if (_scanning)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
                        const SizedBox(width: 12),
                        Expanded(child: Text(appState.t('printer.scanning'))),
                      ],
                    ),
                  ),
                if (!_scanning && _found.isEmpty)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.search_off_outlined),
                      title: Text(appState.t('printer.notFound')),
                      subtitle: Text(appState.t('printer.scanHint')),
                    ),
                  )
                else
                  ..._groupedTiles(current?.id),
              ],
            ),
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton.extended(
                onPressed: _scanning || _busy ? null : _scan,
                icon: _scanning
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.search),
                label: Text(_scanning ? appState.t('printer.scanning') : appState.t('printer.scan')),
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _groupedTiles(String? currentId) {
    final groups = <AdminPrinterKind, List<AdminPrinterProfile>>{};
    for (final p in _found) {
      groups.putIfAbsent(p.kind, () => []).add(p);
    }
    const order = [
      AdminPrinterKind.builtIn,
      AdminPrinterKind.network,
      AdminPrinterKind.usb,
      AdminPrinterKind.bluetooth,
      AdminPrinterKind.ble,
    ];
    final widgets = <Widget>[];
    for (final kind in order) {
      final list = groups[kind];
      if (list == null || list.isEmpty) continue;
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text('${_kindLabel(kind)} (${list.length})', style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      );
      for (final p in list) {
        final selected = currentId == p.id;
        widgets.add(
          Card(
            child: ListTile(
              leading: Icon(selected ? Icons.check_circle : Icons.print_outlined),
              title: Text(p.name),
              subtitle: Text(
                [
                  _kindLabel(p.kind),
                  if ((p.address ?? '').isNotEmpty) p.address,
                ].join(' · '),
              ),
              trailing: selected ? Chip(label: Text(appState.t('printer.current'))) : Text(appState.t('printer.tapToUse')),
              onTap: _busy ? null : () => _select(p),
            ),
          ),
        );
      }
    }
    return widgets;
  }
}

String _sampleReceipt(AppState appState, String printerName) {
  return '''
======== Lukice POS 管理端 5.0 ========
${appState.identity?.displayName ?? '管理端'}
电话 ${appState.identity?.phone ?? '-'}
打印机 $printerName
界面 ${L10n.locales[appState.uiLocale] ?? appState.uiLocale}
小票 ${L10n.locales[appState.receiptLocale] ?? appState.receiptLocale}
----------------------------
示例商品 A          10,000
示例商品 B          25,000
----------------------------
合计                35,000
======== 谢谢惠顾 ========
''';
}

class SystemReceiptSamplePage extends StatelessWidget {
  const SystemReceiptSamplePage({super.key, required this.appState});
  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final printer = appState.printerName.isEmpty ? appState.t('printer.none') : appState.printerName;
    final sample = _sampleReceipt(appState, printer);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(appState.t('receipt.title')),
          subtitle: Text(appState.t('receipt.hint')),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText(sample, style: const TextStyle(fontFamily: 'monospace', height: 1.4)),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () async {
            try {
              final profile = appState.printerProfile;
              if (profile == null) throw Exception(appState.t('printer.none'));
              await AdminPrinterService().printText(profile, sample);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(appState.t('printed'))));
              }
            } catch (err) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${appState.t('printFailed')}: $err')));
              }
            }
          },
          icon: const Icon(Icons.print_outlined),
          label: Text(appState.t('print')),
        ),
      ],
    );
  }
}

class SystemUpdatesPage extends StatefulWidget {
  const SystemUpdatesPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<SystemUpdatesPage> createState() => _SystemUpdatesPageState();
}

class _SystemUpdatesPageState extends State<SystemUpdatesPage> {
  late Future<Map<String, dynamic>> _future = widget.appState.client.appUpdates();

  void _reload() => setState(() => _future = widget.appState.client.appUpdates());

  Future<void> _copy(String text, {String? label}) async {
    final value = text.trim();
    if (value.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(label == null ? widget.appState.t('copied') : '${widget.appState.t('copied')} · $label')),
    );
  }

  String _allLinks(Map<String, dynamic> body) {
    final folderName = '${body['folderName'] ?? 'LukicePOS-Releases-5.0'}'.trim();
    final folderUrl = '${body['folderUrl'] ?? ''}'.trim();
    final buf = StringBuffer();
    if (folderUrl.isNotEmpty) {
      buf.writeln(folderName);
      buf.writeln(folderUrl);
    }
    final releases = mergeAdminUpdateReleases(
      ((body['releases'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false),
      androidLabel: widget.appState.t('updates.androidAll', fallback: '安卓（手机）'),
      p9Label: widget.appState.t('updates.p9', fallback: 'P9'),
    );
    for (final r in releases) {
      final download = '${r['downloadUrl'] ?? ''}'.trim();
      final fileUrl = '${r['driveFileUrl'] ?? ''}'.trim();
      if (download.isEmpty && fileUrl.isEmpty) continue;
      buf.writeln();
      buf.writeln('${r['label'] ?? r['channel'] ?? ''} ${r['fileName'] ?? ''}'.trim());
      if (fileUrl.isNotEmpty) buf.writeln(fileUrl);
      if (download.isNotEmpty) buf.writeln(download);
    }
    return buf.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                Text('${snap.error}', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton.tonal(onPressed: _reload, child: Text(widget.appState.t('retry'))),
              ],
            );
          }
          final body = snap.data ?? const <String, dynamic>{};
          final folderName = '${body['folderName'] ?? 'LukicePOS-Releases-5.0'}';
          final folderUrl = '${body['folderUrl'] ?? ''}'.trim();
          final configured = body['configured'] == true;
          final hint = '${body['hint'] ?? ''}'.trim();
          final releases = mergeAdminUpdateReleases(
            ((body['releases'] as List?) ?? const [])
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList(growable: false),
            androidLabel: widget.appState.t('updates.androidAll', fallback: '安卓（手机）'),
      p9Label: widget.appState.t('updates.p9', fallback: 'P9'),
          );
          final all = _allLinks(body);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(widget.appState.t('f.systemUpdates', fallback: '升级包')),
                subtitle: const Text(
                  '这是商户 POS（包名 com.lukice.pos.v4），不是管理端。P9（32位）与手机（64位）是两个 APK。'
                  '装到现网 4.0 机会覆盖 4.0 POS。管理端无自更新。',
                ),
              ),
              Card(
                child: ListTile(
                  leading: Icon(
                    configured ? Icons.folder_outlined : Icons.folder_off_outlined,
                    color: configured ? null : Theme.of(context).colorScheme.error,
                  ),
                  title: Text(folderName),
                  subtitle: SelectableText(
                    configured ? (folderUrl.isEmpty ? '已配置，但未返回链接' : folderUrl) : (hint.isEmpty ? '尚未配置 UPDATE_DRIVE_FOLDER_ID' : hint),
                  ),
                  trailing: folderUrl.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '复制文件夹',
                          icon: const Icon(Icons.copy_outlined),
                          onPressed: () => _copy(folderUrl, label: folderName),
                        ),
                ),
              ),
              if (all.isNotEmpty) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: () => _copy(all, label: '全部链接'),
                    icon: const Icon(Icons.copy_all_outlined),
                    label: const Text('复制全部链接'),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              for (final r in releases) _ReleaseCard(row: r, onCopy: _copy),
              if (releases.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Center(child: Text('没有平台信息')),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ReleaseCard extends StatelessWidget {
  const _ReleaseCard({required this.row, required this.onCopy});
  final Map<String, dynamic> row;
  final Future<void> Function(String text, {String? label}) onCopy;

  @override
  Widget build(BuildContext context) {
    final label = '${row['label'] ?? row['channel'] ?? ''}';
    final found = row['found'] == true;
    final fileName = '${row['fileName'] ?? ''}'.trim();
    final versionName = '${row['versionName'] ?? ''}'.trim();
    final versionCode = row['versionCode'];
    final fileUrl = '${row['driveFileUrl'] ?? ''}'.trim();
    final downloadUrl = '${row['downloadUrl'] ?? ''}'.trim();
    final prefix = '${row['prefix'] ?? ''}'.trim();
    final version = [
      if (versionName.isNotEmpty) versionName,
      if (versionCode is num && versionCode > 0) '+$versionCode',
    ].join();
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              found
                  ? [if (fileName.isNotEmpty) fileName, if (version.isNotEmpty) version].join(' · ')
                  : (prefix.isEmpty ? '未填 FILE_ID' : '未填 UPDATE_DRIVE_*_FILE_ID（$prefix）'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (fileUrl.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Drive'),
                subtitle: SelectableText(fileUrl),
                trailing: IconButton(
                  tooltip: '复制 Drive',
                  icon: const Icon(Icons.copy_outlined),
                  onPressed: () => onCopy(fileUrl, label: label),
                ),
              ),
            if (downloadUrl.isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('直链下载'),
                subtitle: SelectableText(downloadUrl),
                trailing: IconButton(
                  tooltip: '复制下载链接',
                  icon: const Icon(Icons.download_outlined),
                  onPressed: () => onCopy(downloadUrl, label: '$label 下载'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ErrorCodesPage extends StatefulWidget {
  const ErrorCodesPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<ErrorCodesPage> createState() => _ErrorCodesPageState();
}

class _ErrorCodesPageState extends State<ErrorCodesPage> {
  late Future<List<Map<String, dynamic>>> _future = widget.appState.client.errorCodes();

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => setState(() => _future = widget.appState.client.errorCodes()),
      child: FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ListView(
              children: [
                const SizedBox(height: 80),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('${snap.error}', textAlign: TextAlign.center),
                ),
              ],
            );
          }
          final rows = snap.data ?? const [];
          if (rows.isEmpty) {
            return ListView(children: const [SizedBox(height: 120), Center(child: Text('服务器未返回错误码'))]);
          }
          return ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final c = rows[i];
              return ListTile(
                leading: Text(
                  '${c['code'] ?? ''}',
                  style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600),
                ),
                title: Text('${c['message'] ?? ''}'),
                subtitle: Text('${c['group'] ?? ''}'),
              );
            },
          );
        },
      ),
    );
  }
}
