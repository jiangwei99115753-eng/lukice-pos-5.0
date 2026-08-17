import 'package:flutter/material.dart';

import '../api/admin_api_client.dart';
import '../ops/background_op.dart';
import '../state/app_state.dart';
import '../util/billing_date.dart';
import '../widgets/pending_form.dart';
import '../widgets/quick_ops.dart';
import '../widgets/recharge_action.dart';
import '../widgets/refreshable_async.dart';

String _shortDate(dynamic v, {dynamic expiresOn}) => formatBillingDate(v, expiresOn: expiresOn);

class BillingSeatsPage extends StatefulWidget {
  const BillingSeatsPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<BillingSeatsPage> createState() => _BillingSeatsPageState();
}

class _BillingSeatsPageState extends State<BillingSeatsPage> {
  late Future<List<Map<String, dynamic>>> _future = widget.appState.client.billingSeats();

  void _reloadSeats() {
    if (mounted) setState(() => _future = widget.appState.client.billingSeats());
  }

  Future<void> _rechargeSeat(Map<String, dynamic> r) async {
    final phone = '${r['phone'] ?? ''}';
    if (phone.isEmpty) return;
    await pushRechargeOp(
      context,
      appState: widget.appState,
      phone: phone,
      description: '按店铺充值。不选设备=账号席位，商户列表会显示同一到期日。',
      onSuccess: _reloadSeats,
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => setState(() => _future = widget.appState.client.billingSeats()),
      child: FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return RefreshableAsync.loading();
          }
          if (snap.hasError) {
            return RefreshableAsync.error(
              '${snap.error}',
              onRetry: () => setState(() => _future = widget.appState.client.billingSeats()),
            );
          }
          final rows = snap.data ?? const [];
          if (rows.isEmpty) {
            return RefreshableAsync.empty('暂无席位（尚未 ingest Devices 计费列）');
          }
          return ListView.separated(
            physics: RefreshableAsync.physics,
            itemCount: rows.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final r = rows[i];
              return ListTile(
                leading: const Icon(Icons.event_seat_outlined),
                title: Text('${r['display_name'] ?? r['phone'] ?? r['user_id']}'),
                subtitle: Text(
                  '${r['phone'] ?? ''} · ${r['plan_status'] ?? '-'} · 真机 ${r['device_count'] ?? 0} 台\n'
                  '${billingExpiryLine(r)}',
                ),
                isThreeLine: true,
                trailing: PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'recharge') {
                      await _rechargeSeat(r);
                      return;
                    }
                    await pushLiveOp(
                      context,
                      appState: widget.appState,
                      title: '纠错到期',
                      description: '不收钱，只改店铺到期日。',
                      submitLabel: '纠错',
                      fields: [
                        FormFieldSpec(id: 'phone', label: '电话', initial: '${r['phone'] ?? ''}', requiredField: true),
                        const FormFieldSpec(id: 'deviceId', label: '设备', hint: '先填电话自动列出；不选=账号席位'),
                        const FormFieldSpec(id: 'days', label: '调整天数（可负）', keyboard: TextInputType.number),
                        const FormFieldSpec(id: 'expiresAt', label: '或到期日 YYYY-MM-DD'),
                        const FormFieldSpec(id: 'note', label: '备注', initial: 'admin-adjust'),
                      ],
                      onSubmit: (v) => widget.appState.client.billingAdjust(
                        phone: v['phone']!,
                        deviceId: v['deviceId'],
                        days: v['days'],
                        expiresAt: v['expiresAt'],
                        note: v['note'],
                      ),
                      onSuccess: _reloadSeats,
                    );
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'recharge', child: Text('按机充值')),
                    PopupMenuItem(value: 'adjust', child: Text('纠错到期')),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class BillingExpiryPage extends StatefulWidget {
  const BillingExpiryPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<BillingExpiryPage> createState() => _BillingExpiryPageState();
}

class _BillingExpiryPageState extends State<BillingExpiryPage> {
  int _days = 7;
  late Future<List<Map<String, dynamic>>> _future = widget.appState.client.billingExpiry(days: _days);
  bool _busy = false;

  Future<void> _reload() async {
    setState(() => _future = widget.appState.client.billingExpiry(days: _days));
  }

  Future<void> _notify({String? phone}) async {
    final days = _days;
    final client = widget.appState.client;
    runAdminBackgroundOp(
      widget.appState,
      title: phone == null || phone.isEmpty ? '到期通知全部' : '到期通知',
      slipText: formatAdminOpSlip(
        title: '到期通知',
        fields: {'电话': phone ?? '全部', '天数': '$days'},
      ),
      run: () => client.billingExpiryNotify(phone: phone, days: days),
      onSuccess: () {
        if (mounted) _reload();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: ListTile(
            dense: true,
            title: const Text('快到期（含已过期）。WA 每商户每日只发一次。'),
            subtitle: Row(
              children: [
                const Text('天数 '),
                DropdownButton<int>(
                  value: _days,
                  items: const [
                    DropdownMenuItem(value: 3, child: Text('3')),
                    DropdownMenuItem(value: 7, child: Text('7')),
                    DropdownMenuItem(value: 14, child: Text('14')),
                    DropdownMenuItem(value: 30, child: Text('30')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _days = v);
                    _reload();
                  },
                ),
              ],
            ),
            trailing: _busy
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                : TextButton(onPressed: () => _notify(), child: const Text('通知全部')),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _reload,
            child: FutureBuilder(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return RefreshableAsync.loading();
                }
                if (snap.hasError) {
                  return RefreshableAsync.error('${snap.error}', onRetry: _reload);
                }
                final rows = snap.data ?? const [];
                if (rows.isEmpty) {
                  return RefreshableAsync.empty('暂无快到期商户');
                }
                return ListView.separated(
                  physics: RefreshableAsync.physics,
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    final days = r['days_left'];
                    final expired = days is num && days < 0;
                    return ListTile(
                      leading: Icon(expired ? Icons.error_outline : Icons.event_busy_outlined, color: expired ? Colors.red : null),
                      title: Text('${r['display_name'] ?? r['phone']}'),
                      subtitle: Text(
                        '${r['phone'] ?? ''} · ${billingExpiryLine(r)}\n收信 ${r['whatsapp_to'] ?? r['phone'] ?? '-'}',
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        tooltip: '发快到期 WA',
                        onPressed: _busy ? null : () => _notify(phone: '${r['phone'] ?? ''}'),
                        icon: const Icon(Icons.send_outlined),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class BillingLogPage extends StatefulWidget {
  const BillingLogPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<BillingLogPage> createState() => _BillingLogPageState();
}

class _BillingLogPageState extends State<BillingLogPage> {
  final _phone = TextEditingController();
  String _opType = '';
  late Future<List<Map<String, dynamic>>> _future = _load();

  Future<List<Map<String, dynamic>>> _load() => widget.appState.client.billingLog(
        phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        opType: _opType.isEmpty ? null : _opType,
      );

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: '电话',
                    hintText: '可空=全部',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onSubmitted: (_) => setState(() => _future = _load()),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _opType,
                items: const [
                  DropdownMenuItem(value: '', child: Text('全部类型')),
                  DropdownMenuItem(value: 'recharge', child: Text('充值')),
                  DropdownMenuItem(value: 'adjust', child: Text('纠错')),
                  DropdownMenuItem(value: 'trial', child: Text('试用')),
                ],
                onChanged: (v) => setState(() {
                  _opType = v ?? '';
                  _future = _load();
                }),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: () => setState(() => _future = _load()), child: const Text('筛选')),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => setState(() => _future = _load()),
            child: FutureBuilder(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return RefreshableAsync.loading();
                }
                if (snap.hasError) {
                  return RefreshableAsync.error(
                    '${snap.error}',
                    onRetry: () => setState(() => _future = _load()),
                  );
                }
                final rows = snap.data ?? const [];
                if (rows.isEmpty) {
                  return RefreshableAsync.empty('暂无充值流水');
                }
                return ListView.separated(
                  physics: RefreshableAsync.physics,
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    return ListTile(
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: Text('${r['display_name'] ?? r['phone'] ?? r['user_id']} · ${r['amount'] ?? ''}'),
                      subtitle: Text(
                        '${r['phone'] ?? ''} · ${r['op_type'] ?? '-'} · +${r['days_added'] ?? 0}天 · ${_shortDate(r['created_at'])}\n'
                        '${r['expires_at_before'] != null ? '${_shortDate(r['expires_at_before'])} → ' : ''}${_shortDate(r['expires_at_after'])}'
                        '${r['operator_phone'] != null ? ' · 操作 ${r['operator_phone']}' : ''}',
                      ),
                      isThreeLine: true,
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class AuditLogPage extends StatefulWidget {
  const AuditLogPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<AuditLogPage> createState() => _AuditLogPageState();
}

class _AuditLogPageState extends State<AuditLogPage> {
  final _q = TextEditingController();
  late Future<List<Map<String, dynamic>>> _future = _load();

  Future<List<Map<String, dynamic>>> _load() =>
      widget.appState.client.auditLog(q: _q.text.trim().isEmpty ? null : _q.text.trim());

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _q,
                  decoration: const InputDecoration(
                    labelText: '搜索',
                    hintText: 'action / target / actor',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onSubmitted: (_) => setState(() => _future = _load()),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: () => setState(() => _future = _load()), child: const Text('筛选')),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => setState(() => _future = _load()),
            child: FutureBuilder(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return RefreshableAsync.loading();
                }
                if (snap.hasError) {
                  return RefreshableAsync.error(
                    '${snap.error}',
                    onRetry: () => setState(() => _future = _load()),
                  );
                }
                final rows = snap.data ?? const [];
                if (rows.isEmpty) {
                  return RefreshableAsync.empty('暂无操作日志');
                }
                return ListView.separated(
                  physics: RefreshableAsync.physics,
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    return ListTile(
                      leading: const Icon(Icons.history_outlined),
                      title: Text('${r['action'] ?? ''}'),
                      subtitle: Text(
                        '${_shortDate(r['at'])} · ${r['actor_role'] ?? ''} ${r['actor_id'] ?? ''}\n'
                        '目标 ${r['target'] ?? '-'} · ${r['ip'] ?? ''}',
                      ),
                      isThreeLine: true,
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('${r['action'] ?? 'audit'}'),
                          content: SizedBox(
                            width: 480,
                            child: SingleChildScrollView(
                              child: SelectableText('${r['detail'] ?? r['payload'] ?? r}'),
                            ),
                          ),
                          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('关闭'))],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

const _billingConfigFields = <({String key, String label, String hint, TextInputType keyboard})>[
  (key: 'BILLING_MONTH_MONTHS', label: '月套餐月数', hint: '默认 6', keyboard: TextInputType.number),
  (key: 'BILLING_MONTH_AMOUNT', label: '月套餐金额 LAK', hint: '默认 600000；空=单价×月数', keyboard: TextInputType.number),
  (key: 'BILLING_YEAR_MONTHS', label: '年套餐月数', hint: '默认 12', keyboard: TextInputType.number),
  (key: 'BILLING_YEAR_AMOUNT', label: '年套餐金额 LAK', hint: '默认 1000000', keyboard: TextInputType.number),
  (key: 'BILLING_UNIT_AMOUNT', label: '每月单价 LAK', hint: '改月数未改金额时按此折算', keyboard: TextInputType.number),
  (key: 'BILLING_UNIT_DAYS', label: '每月天数', hint: '默认 30', keyboard: TextInputType.number),
  (key: 'BILLING_TRIAL_DAYS', label: '新开户试用天数', hint: '默认 30', keyboard: TextInputType.number),
  (key: 'BILLING_GRACE_DAYS', label: '过期宽限天数', hint: '默认 3', keyboard: TextInputType.number),
  (key: 'BILLING_LEGACY_GRANT_DAYS', label: '老客户赠送天数', hint: '默认 365', keyboard: TextInputType.number),
  (key: 'BILLING_EXEMPT_PHONES', label: '豁免电话', hint: '逗号分隔，永不因订阅拦截', keyboard: TextInputType.text),
  (key: 'BILLING_OPERATOR_PHONES', label: '计费员电话', hint: '逗号分隔，可选', keyboard: TextInputType.text),
];

class BillingConfigPage extends StatefulWidget {
  const BillingConfigPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<BillingConfigPage> createState() => _BillingConfigPageState();
}

class _BillingConfigPageState extends State<BillingConfigPage> {
  late Future<BillingConfigInfo> _future = widget.appState.client.billingConfig();
  final _ctrls = <String, TextEditingController>{};
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrl(String key, String value) {
    final existing = _ctrls[key];
    if (existing != null) {
      if (existing.text != value && existing.selection.baseOffset < 0) {
        existing.text = value;
      }
      return existing;
    }
    final c = TextEditingController(text: value);
    _ctrls[key] = c;
    return c;
  }

  Future<void> _save() async {
    final map = {for (final f in _billingConfigFields) f.key: (_ctrls[f.key]?.text.trim() ?? '')};
    final client = widget.appState.client;
    runAdminBackgroundOp(
      widget.appState,
      title: '保存计费参数',
      slipText: formatAdminOpSlip(
        title: '保存计费参数',
        fields: {
          for (final f in _billingConfigFields)
            if ((map[f.key] ?? '').isNotEmpty) f.label: map[f.key]!,
        },
      ),
      run: () => client.billingConfigUpdate(map),
      onSuccess: () {
        if (!mounted) return;
        for (final c in _ctrls.values) {
          c.dispose();
        }
        _ctrls.clear();
        setState(() => _future = widget.appState.client.billingConfig());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<BillingConfigInfo>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${snap.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: () => setState(() => _future = widget.appState.client.billingConfig()),
                    child: const Text('重试'),
                  ),
                ],
              ),
            ),
          );
        }
        final info = snap.data;
        final cfg = info?.config ?? const <String, String>{};
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.info_outline),
              title: const Text('充值默认套餐'),
              subtitle: Text(
                '商户充值选月或年。默认月套餐 ${info?.month.months ?? 6} 个月 / ${info?.month.amount ?? 600000} LAK，'
                '年套餐 ${info?.year.months ?? 12} 个月 / ${info?.year.amount ?? 1000000} LAK。\n'
                '真源在服务器 PG；保存时尽量同步 Sheet（试用/宽限给商户 App 用）。',
              ),
            ),
            for (final f in _billingConfigFields) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _ctrl(f.key, cfg[f.key] ?? ''),
                enabled: !_busy,
                keyboardType: f.keyboard,
                decoration: InputDecoration(labelText: f.label, hintText: f.hint),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('保存'),
            ),
          ],
        );
      },
    );
  }
}
