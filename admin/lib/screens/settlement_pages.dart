import 'package:flutter/material.dart';

import '../ops/background_op.dart';
import '../state/app_state.dart';
import '../widgets/date_field.dart';

String _shortDate(dynamic v) {
  final s = '${v ?? ''}'.trim();
  if (s.isEmpty) return '—';
  return s.length >= 10 ? s.substring(0, 10) : s;
}

class SettlementOpenPage extends StatefulWidget {
  const SettlementOpenPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<SettlementOpenPage> createState() => _SettlementOpenPageState();
}

class _SettlementOpenPageState extends State<SettlementOpenPage> {
  final _q = TextEditingController();
  final _supplier = TextEditingController();
  late Future<List<Map<String, dynamic>>> _future = _load();
  bool _busy = false;
  final _selected = <String>{};

  Future<List<Map<String, dynamic>>> _load() => widget.appState.client.settlementOpen(
        q: _q.text.trim().isEmpty ? null : _q.text.trim(),
        supplier: _supplier.text.trim().isEmpty ? null : _supplier.text.trim(),
      );

  @override
  void dispose() {
    _q.dispose();
    _supplier.dispose();
    super.dispose();
  }

  Future<void> _batchSettle() async {
    final ids = _selected.where((e) => e.isNotEmpty).toList();
    if (ids.isEmpty) return;
    String method = 'Cash';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('批量代结 ${ids.length} 笔'),
          content: DropdownButtonFormField<String>(
            value: method,
            decoration: const InputDecoration(labelText: '付款方式'),
            items: const [
              DropdownMenuItem(value: 'Cash', child: Text('Cash')),
              DropdownMenuItem(value: 'Card', child: Text('Card')),
              DropdownMenuItem(value: 'Transfer', child: Text('Transfer')),
            ],
            onChanged: (v) => setLocal(() => method = v ?? 'Cash'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('代结')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final client = widget.appState.client;
    final count = ids.length;
    _selected.clear();
    setState(() {});
    runAdminBackgroundOp(
      widget.appState,
      title: '批量代结',
      slipText: formatAdminOpSlip(
        title: '批量代结',
        fields: {'笔数': '$count', '付款': method},
      ),
      run: () => client.settlementSettle(obligationId: '', obligationIds: ids, paymentMethod: method),
      onSuccess: () {
        if (mounted) setState(() => _future = _load());
      },
    );
  }

  Future<void> _settle(Map<String, dynamic> r) async {
    final id = '${r['id'] ?? ''}';
    if (id.isEmpty) return;
    String method = 'Cash';
    final qtyCtrl = TextEditingController(text: '${r['remainQty'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('代结'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${r['productName'] ?? id}\n余 ${r['remainQty'] ?? 0} · ${r['remainAmount'] ?? 0}'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: method,
                decoration: const InputDecoration(labelText: '付款方式'),
                items: const [
                  DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'Card', child: Text('Card')),
                  DropdownMenuItem(value: 'Transfer', child: Text('Transfer')),
                ],
                onChanged: (v) => setLocal(() => method = v ?? 'Cash'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '结算数量（可部分，空=全部）'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('代结')),
          ],
        ),
      ),
    );
    final qty = qtyCtrl.text.trim();
    qtyCtrl.dispose();
    if (ok != true) return;
    final client = widget.appState.client;
    runAdminBackgroundOp(
      widget.appState,
      title: '代结',
      slipText: formatAdminOpSlip(
        title: '代结',
        fields: {
          '商品': '${r['productName'] ?? id}',
          '电话': '${r['phone'] ?? r['userId'] ?? ''}',
          '付款': method,
          '数量': qty,
        },
      ),
      run: () => client.settlementSettle(
        obligationId: id,
        paymentMethod: method,
        settleQty: qty.isEmpty ? null : qty,
      ),
      onSuccess: () {
        if (mounted) setState(() => _future = _load());
      },
    );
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
                    hintText: '商品 / 电话 / 单号',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onSubmitted: (_) => setState(() => _future = _load()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _supplier,
                  decoration: const InputDecoration(
                    labelText: '供应商',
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
        if (_selected.isNotEmpty)
          Material(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: ListTile(
              leading: const Icon(Icons.checklist),
              title: Text('已选 ${_selected.length} 笔'),
              trailing: FilledButton(
                onPressed: _busy ? null : _batchSettle,
                child: const Text('批量代结'),
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => setState(() => _future = _load()),
            child: FutureBuilder(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('${snap.error}')));
                }
                final rows = snap.data ?? const [];
                if (rows.isEmpty) {
                  return ListView(children: const [SizedBox(height: 120), Center(child: Text('暂无未结（Ledger 无未结义务或已结清）'))]);
                }
                return ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    final id = '${r['id'] ?? ''}';
                    return CheckboxListTile(
                      value: _selected.contains(id),
                      onChanged: _busy
                          ? null
                          : (on) => setState(() {
                                if (on == true) {
                                  _selected.add(id);
                                } else {
                                  _selected.remove(id);
                                }
                              }),
                      title: Text('${r['productName'] ?? r['productId'] ?? r['id']}'),
                      subtitle: Text(
                        '${r['displayName'] ?? ''} ${r['phone'] ?? r['userId'] ?? ''}\n'
                        '${r['supplierName'] ?? '-'} · 余 ${r['remainQty'] ?? 0}/${r['qty'] ?? 0} · ${_shortDate(r['soldAt'])}'
                        '${r['orderNo'] != null && '${r['orderNo']}'.isNotEmpty ? ' · 单 ${r['orderNo']}' : ''}',
                      ),
                      isThreeLine: true,
                      secondary: _busy
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                          : IconButton(
                              tooltip: '代结',
                              icon: const Icon(Icons.payments_outlined),
                              onPressed: () => _settle(r),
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

class SettlementClosedPage extends StatefulWidget {
  const SettlementClosedPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<SettlementClosedPage> createState() => _SettlementClosedPageState();
}

class _SettlementClosedPageState extends State<SettlementClosedPage> {
  final _q = TextEditingController();
  final _supplier = TextEditingController();
  final _from = TextEditingController();
  final _to = TextEditingController();
  late Future<List<Map<String, dynamic>>> _future = _load();

  Future<List<Map<String, dynamic>>> _load() => widget.appState.client.settlementClosed(
        q: _q.text.trim().isEmpty ? null : _q.text.trim(),
        supplier: _supplier.text.trim().isEmpty ? null : _supplier.text.trim(),
        from: _from.text.trim().isEmpty ? null : _from.text.trim(),
        to: _to.text.trim().isEmpty ? null : _to.text.trim(),
      );

  Future<void> _openLines(Map<String, dynamic> r) async {
    final id = '${r['id'] ?? ''}'.trim();
    if (id.isEmpty) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final lines = await widget.appState.client.settlementClosedLines(id);
      if (!mounted) return;
      Navigator.of(context).pop();
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('${r['supplierName'] ?? id} · 明细 ${lines.length}'),
          content: SizedBox(
            width: 480,
            height: 360,
            child: lines.isEmpty
                ? const Center(child: Text('该批次无明细（尚未同步）'))
                : ListView.separated(
                    itemCount: lines.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final line = lines[i];
                      return ListTile(
                        dense: true,
                        title: Text('${line['productName'] ?? line['productId'] ?? line['id']}'),
                        subtitle: Text(
                          '×${line['settleQty'] ?? 0} · ${line['settleUnitPrice'] ?? 0} = ${line['settleAmount'] ?? 0}',
                        ),
                      );
                    },
                  ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('关闭'))],
        ),
      );
    } catch (err) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$err')));
    }
  }

  @override
  void dispose() {
    _q.dispose();
    _supplier.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _q,
                      decoration: const InputDecoration(
                        labelText: '搜索',
                        hintText: '店铺 / 单号',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) => setState(() => _future = _load()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _supplier,
                      decoration: const InputDecoration(
                        labelText: '供应商',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) => setState(() => _future = _load()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DateField(
                      controller: _from,
                      label: '从',
                      locale: widget.appState.uiLocale,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DateField(
                      controller: _to,
                      label: '到',
                      locale: widget.appState.uiLocale,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: () => setState(() => _future = _load()), child: const Text('筛选')),
                ],
              ),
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
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('${snap.error}')));
                }
                final rows = snap.data ?? const [];
                if (rows.isEmpty) {
                  return ListView(children: const [SizedBox(height: 120), Center(child: Text('暂无已结批次'))]);
                }
                return ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    return ListTile(
                      leading: const Icon(Icons.task_alt_outlined),
                      title: Text('${r['supplierName'] ?? r['id']} · ${r['totalAmount'] ?? 0}'),
                      subtitle: Text(
                        '${r['displayName'] ?? ''} ${r['phone'] ?? r['userId'] ?? ''}\n'
                        '${_shortDate(r['settleDate'] ?? r['uploadedAt'])} · ${r['paymentMethod'] ?? ''} · ${r['status'] ?? ''}',
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openLines(r),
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
