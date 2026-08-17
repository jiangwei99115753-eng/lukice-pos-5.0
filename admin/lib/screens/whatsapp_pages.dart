import 'dart:async';

import 'package:flutter/material.dart';

import '../api/admin_api_client.dart';
import '../ops/background_op.dart';
import '../state/app_state.dart';
import '../widgets/merchant_phone_field.dart';
import '../widgets/refreshable_async.dart';

class WaStatusPage extends StatefulWidget {
  const WaStatusPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<WaStatusPage> createState() => _WaStatusPageState();
}

class _WaStatusPageState extends State<WaStatusPage> {
  late Future<_WaView> _future = _load();
  Timer? _poll;
  bool _savingReport = false;

  AdminApiClient get _client => widget.appState.client;
  String t(String key, {Map<String, String>? args}) => widget.appState.t(key, args: args);

  Future<_WaView> _load() async {
    final status = await _client.waStatus();
    WaQrInfo? qr;
    final ready = status.waReady;
    if (!ready || status.hasQr) {
      try {
        qr = await _client.waQr();
      } catch (_) {
        qr = null;
      }
    }
    Map<String, dynamic>? report;
    List<Map<String, dynamic>> targets = const [];
    try {
      final body = await _client.waReportSettings();
      final raw = body['settings'];
      if (raw is Map) report = raw.cast<String, dynamic>();
    } catch (_) {}
    try {
      targets = await _client.waTargets();
    } catch (_) {}
    return _WaView(status: status, qr: qr, report: report, targets: targets);
  }

  void _reload() => setState(() => _future = _load());

  String _scopeLabel(dynamic raw) {
    final s = '${raw ?? ''}'.trim().toLowerCase();
    if (s == 'company') return t('wa.scopeCompany');
    if (s == 'machine') return t('wa.scopeMachine');
    if (s == 'self') return t('wa.scopeSelf');
    return t('wa.scopeDefault');
  }

  String _subSummary(Map<String, dynamic> row) {
    final isSuper = widget.appState.identity?.isSuper == true;
    final parts = <String>[
      '${t('wa.subExpiry')} ${row['send_expiry'] == true ? t('wa.dailyOn') : t('wa.dailyOff')}',
      '${t('wa.subRecharge')} ${row['send_recharge'] == true ? t('wa.dailyOn') : t('wa.dailyOff')}',
      '${t('wa.subSecurity')} ${row['send_security'] == true ? t('wa.dailyOn') : t('wa.dailyOff')}',
      '${t('wa.subOnboard')} ${row['send_onboard'] == true ? t('wa.dailyOn') : t('wa.dailyOff')}',
      if (isSuper) '${t('wa.kindDaily')} ${row['send_daily'] == true ? t('wa.dailyOn') : t('wa.dailyOff')}',
      if (isSuper) '${t('wa.kindMonthly')} ${row['send_monthly'] == true ? t('wa.dailyOn') : t('wa.dailyOff')}',
    ];
    return parts.join(' · ');
  }

  Future<void> _editMachineNo(Map<String, dynamic> row) async {
    final ctrl = TextEditingController(text: '${row['machine_no'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('wa.machineNo')),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(hintText: t('wa.machineHint')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('save'))),
        ],
      ),
    );
    if (ok != true) return;
    await _client.waPatchTarget('${row['shop_key']}', machineNo: ctrl.text.trim());
    if (mounted) _reload();
  }

  Future<void> _previewReport(String shopKey, String kind) async {
    final body = await _client.waPreviewReport(shopKey: shopKey, kind: kind);
    if (!mounted) return;
    final text = '${body['text'] ?? ''}'.trim();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${t('wa.previewTitle', args: {'kind': kind == 'monthly' ? t('wa.kindMonthly') : t('wa.kindDaily')})} · ${body['dateKey'] ?? ''}'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(child: SelectableText(text.isEmpty ? t('wa.noBody') : text)),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('close')))],
      ),
    );
  }

  void _syncPoll(_WaView? view) {
    final needPoll = view != null && !view.status.waReady;
    if (needPoll && _poll == null) {
      _poll = Timer.periodic(const Duration(seconds: 3), (_) {
        if (!mounted) return;
        _reload();
      });
    } else if (!needPoll && _poll != null) {
      _poll!.cancel();
      _poll = null;
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: FutureBuilder<_WaView>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
            return RefreshableAsync.loading();
          }
          if (snap.hasError) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _syncPoll(null);
            });
            return RefreshableAsync.error('${snap.error}', onRetry: _reload, retryLabel: t('retry'));
          }
          final view = snap.data;
          if (view == null) {
            return RefreshableAsync.empty(t('noData'));
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _syncPoll(view);
          });
          final s = view.status;
          final ready = s.waReady;
          final bytes = view.qr?.imageBytes;
          final alreadyLinked = view.qr?.alreadyLinked == true || (ready && bytes == null);
          return ListView(
            physics: RefreshableAsync.physics,
            padding: const EdgeInsets.all(16),
            children: [
              Material(
                color: (ready ? Colors.green : Colors.orange).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                child: ListTile(
                  leading: Icon(ready ? Icons.check_circle_outline : Icons.qr_code_2_outlined),
                  title: Text(ready ? t('wa.ready') : t('wa.waitingQr')),
                  subtitle: Text(
                    ready
                        ? t('wa.readyHint', args: {'role': t('super'), 'phone': s.senderPhone})
                        : t('wa.scanHint', args: {'role': t('super')}),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                title: const Text('waReady'),
                subtitle: Text(ready ? 'true' : 'false'),
                trailing: Text(s.bridgeOk ? t('wa.bridgeOk') : t('wa.bridgeBad')),
              ),
              ListTile(
                title: Text(t('wa.sender')),
                subtitle: Text(
                  '${t('super')} · ${s.senderLabel.isEmpty ? '-' : s.senderLabel} · ${s.senderPhone.isEmpty ? '-' : s.senderPhone}',
                ),
              ),
              SwitchListTile(
                title: Text(t('wa.sendToggle')),
                subtitle: Text(s.enabled ? t('wa.sendOn') : t('wa.sendOff')),
                value: s.enabled,
                onChanged: _savingReport
                    ? null
                    : (on) async {
                        setState(() => _savingReport = true);
                        try {
                          await _client.waPatchReportSettings(sendEnabled: on);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(on ? t('wa.sendOnSnack') : t('wa.sendOffSnack'))),
                          );
                          _reload();
                        } catch (err) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$err')));
                          }
                        } finally {
                          if (mounted) setState(() => _savingReport = false);
                        }
                      },
              ),
              if (s.lastError != null && s.lastError!.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.error_outline, color: Colors.red),
                  title: const Text('lastError'),
                  subtitle: Text(s.lastError!),
                ),
              if (s.reportTimeZone != null)
                ListTile(
                  title: Text(t('wa.schedulerBridge')),
                  subtitle: Text('${s.reportScheduler == true ? 'on' : 'off'} · ${s.reportTimeZone}'),
                ),
              _ReportSettingsCard(
                settings: view.report,
                t: t,
                busy: _savingReport,
                onSave: (enabled, hour, tz) async {
                  setState(() => _savingReport = true);
                  try {
                    await _client.waPatchReportSettings(enabled: enabled, hour: hour, timeZone: tz);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('wa.scheduleSaved'))));
                    _reload();
                  } catch (err) {
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$err')));
                  } finally {
                    if (mounted) setState(() => _savingReport = false);
                  }
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                title: Text(t('wa.shopReports')),
                subtitle: Text(t('wa.shopToggleHint')),
              ),
              if (view.targets.isEmpty)
                ListTile(subtitle: Text(t('wa.noTargets')))
              else
                for (final row in view.targets)
                  ListTile(
                    title: Text('${row['display_name'] ?? row['shop_key']}'),
                    subtitle: Text(
                      '${row['whatsapp_to'] ?? ''}\n'
                      '${_subSummary(row)}\n'
                      '${_scopeLabel(row['report_scope'])}'
                      '${'${row['machine_no'] ?? ''}'.trim().isEmpty ? '' : ' · ${row['machine_no']}'}',
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) async {
                        try {
                          if (v == 'scopeCompany') {
                            await _client.waPatchTarget('${row['shop_key']}', reportScope: 'company');
                          } else if (v == 'scopeSelf') {
                            await _client.waPatchTarget('${row['shop_key']}', reportScope: 'self');
                          } else if (v == 'scopeMachine') {
                            await _client.waPatchTarget('${row['shop_key']}', reportScope: 'machine');
                          } else if (v == 'machineNo') {
                            await _editMachineNo(row);
                          } else if (v == 'previewDaily') {
                            await _previewReport('${row['shop_key']}', 'daily');
                            return;
                          } else if (v == 'previewMonthly') {
                            await _previewReport('${row['shop_key']}', 'monthly');
                            return;
                          } else if (v == 'sendDaily') {
                            runAdminBackgroundOp(
                              widget.appState,
                              title: '发日报',
                              slipText: formatAdminOpSlip(
                                title: '发日报',
                                fields: {'店': '${row['display_name'] ?? row['shop_key']}'},
                              ),
                              run: () => _client.waSendReport(kind: 'daily', shopKey: '${row['shop_key']}'),
                            );
                            return;
                          } else if (v == 'sendMonthly') {
                            runAdminBackgroundOp(
                              widget.appState,
                              title: '发月报',
                              slipText: formatAdminOpSlip(
                                title: '发月报',
                                fields: {'店': '${row['display_name'] ?? row['shop_key']}'},
                              ),
                              run: () => _client.waSendReport(kind: 'monthly', shopKey: '${row['shop_key']}'),
                            );
                            return;
                          }
                          _reload();
                        } catch (err) {
                          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$err')));
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(value: 'scopeCompany', child: Text(this.t('wa.scopeCompany'))),
                        PopupMenuItem(value: 'scopeSelf', child: Text(this.t('wa.scopeSelf'))),
                        PopupMenuItem(value: 'scopeMachine', child: Text(this.t('wa.scopeMachine'))),
                        PopupMenuItem(value: 'machineNo', child: Text(this.t('wa.setMachine'))),
                        PopupMenuItem(value: 'previewDaily', child: Text(this.t('wa.previewDaily'))),
                        PopupMenuItem(value: 'previewMonthly', child: Text(this.t('wa.previewMonthly'))),
                        if (widget.appState.identity?.isSuper == true) ...[
                          PopupMenuItem(value: 'sendDaily', child: Text(this.t('wa.sendDailyNow'))),
                          PopupMenuItem(value: 'sendMonthly', child: Text(this.t('wa.sendMonthlyNow'))),
                        ],
                      ],
                    ),
                  ),
              const SizedBox(height: 8),
              AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).dividerColor),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: alreadyLinked
                      ? Center(child: Text(t('wa.linked'), textAlign: TextAlign.center))
                      : bytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(
                                bytes,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Center(child: Text(t('wa.noQr'), textAlign: TextAlign.center)),
                              ),
                            )
                          : Center(child: Text(t('wa.noQr'), textAlign: TextAlign.center)),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.tonal(onPressed: _reload, child: Text(t('wa.refresh'))),
            ],
          );
        },
      ),
    );
  }
}

class _WaView {
  const _WaView({required this.status, this.qr, this.report, this.targets = const []});
  final WaStatusInfo status;
  final WaQrInfo? qr;
  final Map<String, dynamic>? report;
  final List<Map<String, dynamic>> targets;
}

class _ReportSettingsCard extends StatefulWidget {
  const _ReportSettingsCard({
    required this.settings,
    required this.onSave,
    required this.busy,
    required this.t,
    this.onSendNow,
  });
  final Map<String, dynamic>? settings;
  final bool busy;
  final String Function(String key, {Map<String, String>? args}) t;
  final Future<void> Function(bool enabled, int hour, String timeZone) onSave;
  final Future<void> Function(String kind)? onSendNow;

  @override
  State<_ReportSettingsCard> createState() => _ReportSettingsCardState();
}

class _ReportSettingsCardState extends State<_ReportSettingsCard> {
  late bool _enabled = widget.settings?['enabled'] != false;
  late final TextEditingController _hour = TextEditingController(text: '${widget.settings?['hour'] ?? 23}');
  late final TextEditingController _tz = TextEditingController(text: '${widget.settings?['time_zone'] ?? 'Asia/Vientiane'}');

  @override
  void didUpdateWidget(covariant _ReportSettingsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings != widget.settings) {
      _enabled = widget.settings?['enabled'] != false;
      _hour.text = '${widget.settings?['hour'] ?? 23}';
      _tz.text = '${widget.settings?['time_zone'] ?? 'Asia/Vientiane'}';
    }
  }

  @override
  void dispose() {
    _hour.dispose();
    _tz.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(widget.t('wa.scheduleTitle')),
              subtitle: Text(widget.t('wa.scheduleHint')),
              value: _enabled,
              onChanged: widget.busy ? null : (v) => setState(() => _enabled = v),
            ),
            TextField(
              controller: _hour,
              enabled: !widget.busy,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: widget.t('wa.hour'), isDense: true),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _tz,
              enabled: !widget.busy,
              decoration: InputDecoration(labelText: widget.t('wa.tz'), hintText: 'Asia/Vientiane', isDense: true),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
                children: [
                  if (widget.onSendNow != null) ...[
                    OutlinedButton(
                      onPressed: widget.busy ? null : () => widget.onSendNow!('daily'),
                      child: Text(widget.t('wa.sendDailyNow')),
                    ),
                    OutlinedButton(
                      onPressed: widget.busy ? null : () => widget.onSendNow!('monthly'),
                      child: Text(widget.t('wa.sendMonthlyNow')),
                    ),
                  ],
                  FilledButton(
                    onPressed: widget.busy
                        ? null
                        : () => widget.onSave(_enabled, int.tryParse(_hour.text.trim()) ?? 23, _tz.text.trim()),
                    child: widget.busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(widget.t('wa.saveSchedule')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WaOutboxPage extends StatefulWidget {
  const WaOutboxPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<WaOutboxPage> createState() => _WaOutboxPageState();
}

class _WaOutboxPageState extends State<WaOutboxPage> {
  late Future<List<Map<String, dynamic>>> _future = widget.appState.client.waOutbox();

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => setState(() => _future = widget.appState.client.waOutbox()),
      child: FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return RefreshableAsync.loading();
          }
          if (snap.hasError) {
            return RefreshableAsync.error(
              '${snap.error}',
              onRetry: () => setState(() => _future = widget.appState.client.waOutbox()),
              retryLabel: widget.appState.t('retry'),
            );
          }
          final rows = snap.data ?? const [];
          if (rows.isEmpty) {
            return RefreshableAsync.empty(widget.appState.t('wa.outboxEmpty'));
          }
          return ListView.separated(
            physics: RefreshableAsync.physics,
            itemCount: rows.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final r = rows[i];
              final status = '${r['status'] ?? ''}';
              final err = '${r['last_error'] ?? ''}'.trim();
              return ListTile(
                leading: Icon(
                  status == 'sent' ? Icons.done_all : Icons.outbox_outlined,
                  color: status == 'failed' ? Colors.red : null,
                ),
                title: Text('${r['kind'] ?? ''} → ${r['to_phone'] ?? ''}'),
                subtitle: Text(
                  '$status · ${r['created_at'] ?? ''}'
                  '${err.isEmpty ? '' : '\n$err'}'
                  '\n${r['body'] ?? ''}',
                ),
                isThreeLine: true,
                trailing: status == 'failed' || status == 'pending'
                    ? IconButton(
                        tooltip: widget.appState.t('wa.retry'),
                        icon: const Icon(Icons.refresh),
                        onPressed: () {
                          final id = '${r['id']}';
                          runAdminBackgroundOp(
                            widget.appState,
                            title: widget.appState.t('wa.retry'),
                            slipText: formatAdminOpSlip(
                              title: '重试发信',
                              fields: {'id': id, 'to': '${r['to_phone'] ?? ''}'},
                            ),
                            run: () => widget.appState.client.waOutboxRetry(id),
                            onSuccess: () {
                              if (mounted) setState(() => _future = widget.appState.client.waOutbox());
                            },
                          );
                        },
                      )
                    : null,
              );
            },
          );
        },
      ),
    );
  }
}

class WaTemplatesPage extends StatefulWidget {
  const WaTemplatesPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<WaTemplatesPage> createState() => _WaTemplatesPageState();
}

class _WaTemplatesPageState extends State<WaTemplatesPage> {
  late Future<List<Map<String, dynamic>>> _future = widget.appState.client.waTemplates();

  Future<void> _edit(Map<String, dynamic> row) async {
    final title = TextEditingController(text: '${row['title'] ?? ''}');
    final body = TextEditingController(text: '${row['body'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${widget.appState.t('wa.templateKind')} ${row['kind']}'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: title, decoration: InputDecoration(labelText: widget.appState.t('wa.fieldTitle'))),
              TextField(controller: body, decoration: InputDecoration(labelText: widget.appState.t('wa.fieldBody')), maxLines: 5),
              const SizedBox(height: 8),
              const Text('{name} {phone} {expiresAt} {daysLeft} {amount} {device} {prefixes} {detail}'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(widget.appState.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(widget.appState.t('save'))),
        ],
      ),
    );
    if (ok != true) return;
    final kind = '${row['kind']}';
    final nextTitle = title.text;
    final nextBody = body.text;
    runAdminBackgroundOp(
      widget.appState,
      title: widget.appState.t('wa.templateKind'),
      slipText: formatAdminOpSlip(title: '改模板', fields: {'kind': kind, '标题': nextTitle}),
      run: () => widget.appState.client.updateWaTemplate(kind, title: nextTitle, body: nextBody),
      onSuccess: () {
        if (mounted) setState(() => _future = widget.appState.client.waTemplates());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => setState(() => _future = widget.appState.client.waTemplates()),
      child: FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return RefreshableAsync.loading();
          }
          if (snap.hasError) {
            return RefreshableAsync.error(
              '${snap.error}',
              onRetry: () => setState(() => _future = widget.appState.client.waTemplates()),
              retryLabel: widget.appState.t('retry'),
            );
          }
          final rows = snap.data ?? const [];
          if (rows.isEmpty) {
            return RefreshableAsync.empty(widget.appState.t('wa.noTemplates'));
          }
          return ListView.separated(
            physics: RefreshableAsync.physics,
            itemCount: rows.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final r = rows[i];
              return ListTile(
                title: Text('${r['title'] ?? r['kind']}'),
                subtitle: Text('${r['kind']}\n${r['body'] ?? ''}'),
                isThreeLine: true,
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => _edit(r),
              );
            },
          );
        },
      ),
    );
  }
}

class WaTestSendPage extends StatefulWidget {
  const WaTestSendPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<WaTestSendPage> createState() => _WaTestSendPageState();
}

class _WaTestSendPageState extends State<WaTestSendPage> {
  final _to = TextEditingController();
  final _body = TextEditingController();
  String _kind = '';
  bool _busy = false;
  String? _message;
  WaStatusInfo? _status;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final s = await widget.appState.client.waStatus();
      if (mounted) setState(() => _status = s);
    } catch (_) {}
  }

  @override
  void dispose() {
    _to.dispose();
    _body.dispose();
    super.dispose();
  }

  String _friendlyError(Object err) {
    final raw = '$err';
    if (raw.contains('5.0 WA send is off') ||
        raw.contains('5.0 发送已关') ||
        raw.contains('提醒发送已关') ||
        raw.contains('send is off')) {
      return widget.appState.t('wa.sendOffError');
    }
    if (raw.contains('未订阅')) return raw;
    return raw;
  }

  Future<void> _send() async {
    if (_to.text.trim().isEmpty) {
      setState(() => _message = widget.appState.t('wa.needTo'));
      return;
    }
    if (_status?.enabled == false) {
      setState(() => _message = widget.appState.t('wa.sendOffBlock'));
      return;
    }
    final to = _to.text.trim();
    final body = _body.text.trim();
    final kind = _kind.isEmpty ? null : _kind;
    final client = widget.appState.client;
    setState(() => _message = null);
    runAdminBackgroundOp(
      widget.appState,
      title: widget.appState.t('f.waTestSend'),
      slipText: formatAdminOpSlip(
        title: '试发 WhatsApp',
        fields: {'to': to, '模板': kind ?? '自由正文'},
      ),
      run: () => client.waTestSend(to: to, body: body, kind: kind),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sendOff = _status?.enabled == false;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const Icon(Icons.send_outlined),
          title: Text(widget.appState.t('f.waTestSend')),
          subtitle: Text(widget.appState.t('wa.testHint')),
        ),
        if (sendOff)
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: ListTile(
              leading: const Icon(Icons.block),
              title: Text(widget.appState.t('wa.sendOffBlock')),
            ),
          ),
        TextField(
          controller: _to,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(labelText: widget.appState.t('f.merchantWhatsappTo'), hintText: '85620… / 99115753'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _kind,
          decoration: InputDecoration(labelText: widget.appState.t('wa.templateOptional')),
          items: [
            DropdownMenuItem(value: '', child: Text(widget.appState.t('wa.freeBody'))),
            DropdownMenuItem(value: 'expiry', child: Text('expiry 快到期')),
            DropdownMenuItem(value: 'recharge', child: Text('recharge 充值')),
            DropdownMenuItem(value: 'unlock', child: Text('unlock 解锁')),
            DropdownMenuItem(value: 'device_lock', child: Text('device_lock 锁设备')),
            DropdownMenuItem(value: 'account_lock', child: Text('account_lock 锁帐户')),
            DropdownMenuItem(value: 'merchant_create', child: Text('merchant_create 开户')),
            DropdownMenuItem(value: 'staff_create', child: Text('staff_create 加员工')),
            DropdownMenuItem(value: 'confirm', child: Text('confirm 确认')),
            if (widget.appState.identity?.isSuper == true) ...[
              DropdownMenuItem(value: 'daily', child: Text('daily 日报')),
              DropdownMenuItem(value: 'monthly', child: Text('monthly 月报')),
            ],
          ],
          onChanged: _busy ? null : (v) => setState(() => _kind = v ?? ''),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _body,
          maxLines: 4,
          decoration: InputDecoration(labelText: widget.appState.t('wa.bodyOptional')),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _send,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(widget.appState.t('f.waTestSend')),
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(_message!),
        ],
      ],
    );
  }
}

class WaShopSubscribePage extends StatefulWidget {
  const WaShopSubscribePage({
    super.key,
    required this.appState,
    this.initialPhone,
    this.initialShopKey,
    this.initialWhatsappTo,
  });

  final AppState appState;
  final String? initialPhone;
  final String? initialShopKey;
  final String? initialWhatsappTo;

  @override
  State<WaShopSubscribePage> createState() => _WaShopSubscribePageState();
}

class _WaShopSubscribePageState extends State<WaShopSubscribePage> {
  late final TextEditingController _phone = TextEditingController(text: widget.initialPhone ?? '');
  late final TextEditingController _to = TextEditingController(text: widget.initialWhatsappTo ?? '');
  String _shopKey = '';
  String _displayName = '';
  bool _expiry = false;
  bool _recharge = false;
  bool _security = false;
  bool _onboard = false;
  bool _daily = false;
  bool _monthly = false;
  bool _loading = false;
  bool _saving = false;
  String? _error;

  bool get _isSuper => widget.appState.identity?.isSuper == true;
  String t(String key) => widget.appState.t(key);

  @override
  void initState() {
    super.initState();
    if ((widget.initialPhone ?? '').trim().isNotEmpty || (widget.initialShopKey ?? '').trim().isNotEmpty) {
      _lookup();
    }
  }

  @override
  void dispose() {
    _phone.dispose();
    _to.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    final phone = _phone.text.trim();
    final hintKey = (widget.initialShopKey ?? '').trim();
    if (phone.isEmpty && hintKey.isEmpty) {
      setState(() => _error = t('wa.needShopPhone'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final accounts = await widget.appState.client.accounts(q: phone.isEmpty ? hintKey : phone);
      Map<String, dynamic>? acc;
      for (final r in accounts) {
        if (hintKey.isNotEmpty && '${r['id']}' == hintKey) {
          acc = r;
          break;
        }
        if (phone.isNotEmpty && '${r['phone']}' == phone) {
          acc = r;
          break;
        }
      }
      acc ??= accounts.isEmpty ? null : accounts.first;
      if (acc == null) {
        setState(() {
          _loading = false;
          _error = t('wa.shopNotFound');
        });
        return;
      }
      final shopKey = '${acc['id'] ?? hintKey}';
      List<Map<String, dynamic>> targets = const [];
      try {
        targets = await widget.appState.client.waTargets();
      } catch (_) {}
      Map<String, dynamic>? target;
      for (final row in targets) {
        if ('${row['shop_key']}' == shopKey) {
          target = row;
          break;
        }
      }
      if (target == null && phone.isNotEmpty) {
        for (final row in targets) {
          if ('${row['shop_key']}' == phone || '${row['whatsapp_to']}' == phone) {
            target = row;
            break;
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _shopKey = shopKey;
        _displayName = '${acc!['display_name'] ?? acc['phone'] ?? shopKey}';
        _phone.text = '${acc['phone'] ?? phone}';
        _to.text = '${target?['whatsapp_to'] ?? acc['whatsapp_to'] ?? acc['phone'] ?? ''}';
        _expiry = target?['send_expiry'] == true || acc['send_expiry'] == true;
        _recharge = target?['send_recharge'] == true || acc['send_recharge'] == true;
        _security = target?['send_security'] == true || acc['send_security'] == true;
        _onboard = target?['send_onboard'] == true || acc['send_onboard'] == true;
        _daily = target?['send_daily'] == true || acc['send_daily'] == true;
        _monthly = target?['send_monthly'] == true || acc['send_monthly'] == true;
        _loading = false;
      });
    } catch (err) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '$err';
        });
      }
    }
  }

  Future<void> _save() async {
    final phone = _phone.text.trim();
    if (phone.isEmpty) {
      setState(() => _error = t('wa.needShopPhone'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.appState.client.merchantSetWhatsappTo(phone: phone, whatsappTo: _to.text.trim());
      var shopKey = _shopKey;
      if (shopKey.isEmpty) {
        final accounts = await widget.appState.client.accounts(q: phone);
        shopKey = accounts.isEmpty ? '' : '${accounts.first['id'] ?? ''}';
      }
      if (shopKey.isEmpty) {
        throw Exception(t('wa.shopNotFound'));
      }
      await widget.appState.client.waPatchTarget(
        shopKey,
        sendExpiry: _expiry,
        sendRecharge: _recharge,
        sendSecurity: _security,
        sendOnboard: _onboard,
        sendDaily: _isSuper ? _daily : null,
        sendMonthly: _isSuper ? _monthly : null,
        whatsappTo: _to.text.trim(),
        displayName: _displayName,
      );
      if (!mounted) return;
      setState(() {
        _shopKey = shopKey;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('wa.subSaved'))));
      await _lookup();
    } catch (err) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '$err';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: RefreshableAsync.physics,
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const Icon(Icons.phone_iphone_outlined),
          title: Text(t('f.merchantWhatsappTo')),
          subtitle: Text(t('wa.subHint')),
        ),
        MerchantPhoneField(
          appState: widget.appState,
          controller: _phone,
          label: t('wa.shopPhone'),
          enabled: !_loading && !_saving,
          onCompleted: (_) => _lookup(),
          onSubmitted: _lookup,
        ),
        if (_displayName.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(_displayName, style: Theme.of(context).textTheme.titleMedium),
          if (_shopKey.isNotEmpty) Text('shopKey $_shopKey', style: Theme.of(context).textTheme.bodySmall),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _to,
          decoration: InputDecoration(labelText: t('wa.recipient'), hintText: '85620… / xxx@g.us'),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          title: Text(t('wa.subExpiry')),
          subtitle: Text(t('wa.subExpiryHint')),
          value: _expiry,
          onChanged: _saving ? null : (v) => setState(() => _expiry = v),
        ),
        SwitchListTile(
          title: Text(t('wa.subRecharge')),
          subtitle: Text(t('wa.subRechargeHint')),
          value: _recharge,
          onChanged: _saving ? null : (v) => setState(() => _recharge = v),
        ),
        SwitchListTile(
          title: Text(t('wa.subSecurity')),
          subtitle: Text(t('wa.subSecurityHint')),
          value: _security,
          onChanged: _saving ? null : (v) => setState(() => _security = v),
        ),
        SwitchListTile(
          title: Text(t('wa.subOnboard')),
          subtitle: Text(t('wa.subOnboardHint')),
          value: _onboard,
          onChanged: _saving ? null : (v) => setState(() => _onboard = v),
        ),
        if (_isSuper) ...[
          SwitchListTile(
            title: Text(t('wa.kindDaily')),
            subtitle: Text(t('wa.subDailyHint')),
            value: _daily,
            onChanged: _saving ? null : (v) => setState(() => _daily = v),
          ),
          SwitchListTile(
            title: Text(t('wa.kindMonthly')),
            subtitle: Text(t('wa.subMonthlyHint')),
            value: _monthly,
            onChanged: _saving ? null : (v) => setState(() => _monthly = v),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _loading || _saving ? null : _save,
          child: _saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(t('save')),
        ),
        if (_loading) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator()),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
      ],
    );
  }
}
