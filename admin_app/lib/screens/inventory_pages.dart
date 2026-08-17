import 'package:flutter/material.dart';

import '../ops/background_op.dart';
import '../state/app_state.dart';
import '../widgets/pending_form.dart';
import '../widgets/quick_ops.dart';

const inventoryCategoryLabels = <String, String>{
  'device': '收银机',
  'printer': '打印机',
  'paper': '打印纸',
  'accessory': '配件',
  'other': '其他',
};

String invMoney(dynamic v) {
  if (v == null) return '';
  final s = '$v'.trim();
  if (s.isEmpty) return '';
  final n = num.tryParse(s);
  if (n == null) return s;
  if (n == n.roundToDouble()) return '${n.round()}';
  return n.toStringAsFixed(2);
}

String invProductCode(Map<String, dynamic> r) {
  final code = '${r['product_code'] ?? r['sku'] ?? ''}'.trim();
  return code.isEmpty ? '-' : code;
}

class InventoryListPage extends StatefulWidget {
  const InventoryListPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<InventoryListPage> createState() => _InventoryListPageState();
}

class _InventoryListPageState extends State<InventoryListPage> {
  late Future<List<Map<String, dynamic>>> _future = widget.appState.client.inventoryList();
  final _q = TextEditingController();

  Future<void> _reload() async => setState(() => _future = widget.appState.client.inventoryList());

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _open(Widget page, String title) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: page,
        ),
      ),
    ).then((_) {
      if (mounted) _reload();
    });
  }

  Future<void> _edit(Map<String, dynamic> r) async {
    final id = '${r['id'] ?? ''}';
    if (id.isEmpty) return;
    await pushLiveOp(
      context,
      appState: widget.appState,
      title: '改资料',
      description: '不改数量。进货/卖出改库存；盘点仅纠错。',
      submitLabel: '保存',
      fields: [
        FormFieldSpec(id: 'name', label: '名称', initial: '${r['name'] ?? ''}', requiredField: true),
        FormFieldSpec(id: 'productCode', label: '产品编号', initial: invProductCode(r) == '-' ? '' : invProductCode(r)),
        FormFieldSpec(id: 'sku', label: 'SKU / 条码', initial: '${r['sku'] ?? ''}'),
        FormFieldSpec(
          id: 'category',
          label: '类别',
          options: const ['device', 'printer', 'paper', 'accessory', 'other'],
          initial: inventoryCategoryLabels.containsKey('${r['category']}') ? '${r['category']}' : 'other',
        ),
        FormFieldSpec(id: 'unitCost', label: '成本', keyboard: TextInputType.number, initial: invMoney(r['unit_cost'])),
        FormFieldSpec(id: 'unitPrice', label: '售价', keyboard: TextInputType.number, initial: invMoney(r['unit_price'])),
        FormFieldSpec(id: 'note', label: '备注', initial: '${r['note'] ?? ''}'),
      ],
      onSubmit: (v) => widget.appState.client.inventoryUpdate(
        id,
        name: v['name'],
        productCode: v['productCode'],
        sku: v['sku'],
        category: v['category'],
        unitCost: v['unitCost'],
        unitPrice: v['unitPrice'],
        note: v['note'],
      ),
    );
    if (mounted) await _reload();
  }

  Future<void> _count(Map<String, dynamic> r) async {
    final id = '${r['id'] ?? ''}';
    if (id.isEmpty) return;
    await pushLiveOp(
      context,
      appState: widget.appState,
      title: '盘点',
      description: '只改数量，不记账。正数补货，负数报损。卖出/进货请走零售。',
      submitLabel: '盘点',
      fields: [
        FormFieldSpec(id: 'id', label: 'id', initial: id, requiredField: true),
        const FormFieldSpec(id: 'delta', label: '数量差（+补 / -损）', keyboard: TextInputType.number, requiredField: true),
        const FormFieldSpec(id: 'reason', label: '原因', initial: 'count'),
      ],
      onSubmit: (v) => widget.appState.client.inventoryAdjust(v['id']!, delta: v['delta']!, reason: v['reason']),
    );
    if (mounted) await _reload();
  }

  Future<void> _log(Map<String, dynamic> r) async {
    final id = '${r['id'] ?? ''}';
    if (id.isEmpty) return;
    try {
      final rows = await widget.appState.client.inventoryLog(id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('${r['name'] ?? id} 流水'),
          content: SizedBox(
            width: 420,
            height: 360,
            child: rows.isEmpty
                ? const Center(child: Text('暂无流水'))
                : ListView.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final log = rows[i];
                      return ListTile(
                        dense: true,
                        title: Text('${log['delta']} → ${log['qty_after']}'),
                        subtitle: Text('${log['reason'] ?? ''} · ${log['created_at'] ?? ''}'),
                      );
                    },
                  ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('关闭'))],
        ),
      );
    } catch (err) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$err')));
    }
  }

  Future<void> _delete(Map<String, dynamic> r) async {
    final id = '${r['id'] ?? ''}';
    if (id.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除库存？'),
        content: Text('${r['name'] ?? id} 将被删除（有流水时可能失败）。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok != true) return;
    final client = widget.appState.client;
    runAdminBackgroundOp(
      widget.appState,
      title: '删除库存',
      slipText: formatAdminOpSlip(
        title: '删除库存',
        fields: {'名称': '${r['name'] ?? id}', 'id': id},
      ),
      run: () => client.inventoryDelete(id),
      onSuccess: () {
        if (mounted) _reload();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(InventoryBuyPage(appState: widget.appState), '进货'),
        icon: const Icon(Icons.add_shopping_cart_outlined),
        label: const Text('进货'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _q,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: '名称 / 产品编号',
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: () => _open(InventorySellPage(appState: widget.appState), '卖出'),
                  child: const Text('卖出'),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _reload,
              child: FutureBuilder(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(child: Text('${snap.error}'));
                  }
                  final q = _q.text.trim().toLowerCase();
                  final rows = (snap.data ?? const <Map<String, dynamic>>[])
                      .where((r) {
                        if (q.isEmpty) return true;
                        final hay = '${r['name'] ?? ''} ${r['product_code'] ?? ''} ${r['sku'] ?? ''}'.toLowerCase();
                        return hay.contains(q);
                      })
                      .toList(growable: false);
                  if (rows.isEmpty) {
                    return ListView(children: const [SizedBox(height: 120), Center(child: Text('暂无库存。点右下角进货。'))]);
                  }
                  return ListView.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final r = rows[i];
                      final cost = invMoney(r['unit_cost']);
                      final price = invMoney(r['unit_price']);
                      return ListTile(
                        leading: const Icon(Icons.inventory_2_outlined),
                        title: Text('${r['name'] ?? invProductCode(r)}'),
                        subtitle: Text(
                          '${inventoryCategoryLabels['${r['category']}'] ?? r['category'] ?? ''} · ${invProductCode(r)}'
                          '${cost.isEmpty && price.isEmpty ? '' : '\n成本 $cost  · 售价 ${price.isEmpty ? '-' : price}'}'
                          '${'${r['note'] ?? ''}'.trim().isEmpty ? '' : '\n${r['note']}'}',
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${r['qty'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w600)),
                            PopupMenuButton<String>(
                              onSelected: (v) {
                                if (v == 'edit') _edit(r);
                                if (v == 'count') _count(r);
                                if (v == 'log') _log(r);
                                if (v == 'delete') _delete(r);
                                if (v == 'sell') {
                                  _open(InventorySellPage(appState: widget.appState, preselectId: '${r['id']}'), '卖出');
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'sell', child: Text('卖出')),
                                PopupMenuItem(value: 'edit', child: Text('改资料')),
                                PopupMenuItem(value: 'count', child: Text('盘点')),
                                PopupMenuItem(value: 'log', child: Text('流水')),
                                PopupMenuItem(value: 'delete', child: Text('删除')),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartLine {
  _CartLine({required this.row, required String price}) : price = TextEditingController(text: price);
  final Map<String, dynamic> row;
  int qty = 1;
  final TextEditingController price;
  void dispose() => price.dispose();
}

class InventorySellPage extends StatefulWidget {
  const InventorySellPage({super.key, required this.appState, this.preselectId});
  final AppState appState;
  final String? preselectId;

  @override
  State<InventorySellPage> createState() => _InventorySellPageState();
}

class _InventorySellPageState extends State<InventorySellPage> {
  late Future<List<Map<String, dynamic>>> _future = widget.appState.client.inventoryList();
  final _q = TextEditingController();
  final _phone = TextEditingController();
  final Map<String, _CartLine> _cart = {};
  bool _multi = false;
  String _pay = 'Cash';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future.then((rows) async {
      final pre = widget.preselectId;
      if (pre == null || pre.isEmpty || !mounted) return;
      Map<String, dynamic>? row;
      for (final r in rows) {
        if ('${r['id']}' == pre) {
          row = r;
          break;
        }
      }
      if (row == null) return;
      await _singleSell(row);
    });
  }

  @override
  void dispose() {
    _q.dispose();
    _phone.dispose();
    for (final line in _cart.values) {
      line.dispose();
    }
    super.dispose();
  }

  void _add(Map<String, dynamic> row, {bool increment = true}) {
    final id = '${row['id'] ?? ''}';
    if (id.isEmpty) return;
    setState(() {
      final existing = _cart[id];
      if (existing != null) {
        if (increment) existing.qty += 1;
        return;
      }
      _cart[id] = _CartLine(row: row, price: invMoney(row['unit_price']));
    });
  }

  void _remove(String id) {
    setState(() {
      _cart.remove(id)?.dispose();
    });
  }

  num get _total {
    num sum = 0;
    for (final line in _cart.values) {
      final price = num.tryParse(line.price.text.trim()) ?? 0;
      sum += price * line.qty;
    }
    return sum;
  }

  Future<void> _checkout() async {
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先选商品')));
      return;
    }
    for (final line in _cart.values) {
      if ((num.tryParse(line.price.text.trim()) ?? -1) < 0 || line.price.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${line.row['name']} 请填写售价')));
        return;
      }
    }
    final items = [
      for (final line in _cart.values)
        {
          'id': '${line.row['id']}',
          'qty': line.qty,
          'unitPrice': num.tryParse(line.price.text.trim()),
        },
    ];
    final pay = _pay;
    final phone = _phone.text.trim();
    final total = _total;
    final slipLines = [
      for (final line in _cart.values) '${line.row['name']} x${line.qty} @ ${line.price.text}',
    ];
    final client = widget.appState.client;
    popAndRunBackground(
      context,
      appState: widget.appState,
      title: '库存卖出',
      slipText: formatAdminOpSlip(
        title: '库存卖出',
        fields: {'付款': pay, '电话': phone, '合计': invMoney(total)},
        extraLines: slipLines,
      ),
      run: () => client.inventorySell(items: items, paymentMethod: pay, merchantPhone: phone),
    );
  }

  Future<void> _singleSell(Map<String, dynamic> row) async {
    final priceCtrl = TextEditingController(text: invMoney(row['unit_price']));
    final qtyCtrl = TextEditingController(text: '1');
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 16, right: 16, top: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${row['name']}', style: Theme.of(ctx).textTheme.titleMedium),
              Text('${invProductCode(row)} · 余 ${row['qty'] ?? 0} · 默认售价 ${invMoney(row['unit_price']).isEmpty ? '未设' : invMoney(row['unit_price'])}'),
              const SizedBox(height: 12),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '数量', hintText: '默认 1'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '售价（改价才填）', hintText: '留空=目录售价'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('卖出'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
    if (ok != true) {
      priceCtrl.dispose();
      qtyCtrl.dispose();
      return;
    }
    final qty = int.tryParse(qtyCtrl.text.trim()) ?? 1;
    final priceText = priceCtrl.text.trim();
    final pay = _pay;
    final phone = _phone.text.trim();
    final client = widget.appState.client;
    priceCtrl.dispose();
    qtyCtrl.dispose();
    popAndRunBackground(
      context,
      appState: widget.appState,
      title: '库存卖出',
      slipText: formatAdminOpSlip(
        title: '库存卖出',
        fields: {
          '商品': '${row['name'] ?? invProductCode(row)}',
          '数量': '${qty <= 0 ? 1 : qty}',
          '售价': priceText,
          '付款': pay,
          '电话': phone,
        },
      ),
      run: () => client.inventorySell(
        items: [
          {
            'id': '${row['id']}',
            'qty': qty <= 0 ? 1 : qty,
            if (priceText.isNotEmpty) 'unitPrice': num.tryParse(priceText),
          },
        ],
        paymentMethod: pay,
        merchantPhone: phone,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('单品'), icon: Icon(Icons.touch_app_outlined)),
                  ButtonSegment(value: true, label: Text('多选'), icon: Icon(Icons.checklist_outlined)),
                ],
                selected: {_multi},
                onSelectionChanged: _busy ? null : (v) => setState(() => _multi = v.first),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _q,
                enabled: !_busy,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '搜名称 / 产品编号', isDense: true),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) return Center(child: Text('${snap.error}'));
              final q = _q.text.trim().toLowerCase();
              final rows = (snap.data ?? const <Map<String, dynamic>>[])
                  .where((r) {
                    if (q.isEmpty) return true;
                    return '${r['name'] ?? ''} ${r['product_code'] ?? ''} ${r['sku'] ?? ''}'.toLowerCase().contains(q);
                  })
                  .toList(growable: false);
              if (rows.isEmpty) return const Center(child: Text('没有可卖的库存'));
              return ListView.separated(
                itemCount: rows.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = rows[i];
                  final id = '${r['id']}';
                  final line = _cart[id];
                  final stock = num.tryParse('${r['qty'] ?? 0}') ?? 0;
                  return ListTile(
                    enabled: !_busy && stock > 0,
                    leading: _multi
                        ? Checkbox(
                            value: line != null,
                            onChanged: _busy || stock <= 0
                                ? null
                                : (v) {
                                    if (v == true) {
                                      _add(r, increment: false);
                                    } else {
                                      _remove(id);
                                    }
                                  },
                          )
                        : const Icon(Icons.sell_outlined),
                    title: Text('${r['name'] ?? invProductCode(r)}'),
                    subtitle: Text('${invProductCode(r)} · 余 ${r['qty'] ?? 0} · 售价 ${invMoney(r['unit_price']).isEmpty ? '未设' : invMoney(r['unit_price'])}'),
                    trailing: !_multi
                        ? TextButton(
                            onPressed: _busy || stock <= 0 ? null : () => _singleSell(r),
                            child: const Text('卖'),
                          )
                        : line == null
                            ? null
                            : SizedBox(
                                width: 140,
                                child: Row(
                                  children: [
                                    IconButton(
                                      onPressed: _busy
                                          ? null
                                          : () {
                                              if (line.qty <= 1) {
                                                _remove(id);
                                              } else {
                                                setState(() => line.qty -= 1);
                                              }
                                            },
                                      icon: const Icon(Icons.remove_circle_outline),
                                    ),
                                    Text('${line.qty}'),
                                    IconButton(
                                      onPressed: _busy ? null : () => setState(() => line.qty += 1),
                                      icon: const Icon(Icons.add_circle_outline),
                                    ),
                                  ],
                                ),
                              ),
                    onTap: _busy || stock <= 0
                        ? null
                        : () {
                            if (_multi) {
                              if (line == null) {
                                _add(r, increment: false);
                              } else {
                                setState(() => line.qty += 1);
                              }
                            } else {
                              _singleSell(r);
                            }
                          },
                  );
                },
              );
            },
          ),
        ),
        if (_multi)
          Material(
            elevation: 8,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_cart.isNotEmpty)
                    ..._cart.values.map(
                      (line) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text('${line.row['name']} × ${line.qty}'),
                        subtitle: TextField(
                          controller: line.price,
                          enabled: !_busy,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: '售价（改价才改）', isDense: true),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _pay,
                          decoration: const InputDecoration(labelText: '付款', isDense: true),
                          items: const [
                            DropdownMenuItem(value: 'Cash', child: Text('现金')),
                            DropdownMenuItem(value: 'Card', child: Text('卡')),
                            DropdownMenuItem(value: 'Transfer', child: Text('转账')),
                          ],
                          onChanged: _busy ? null : (v) => setState(() => _pay = v ?? 'Cash'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _phone,
                          enabled: !_busy,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: '客户电话（可空）', isDense: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _busy || _cart.isEmpty ? null : _checkout,
                    child: Text(_busy ? '提交中…' : '结账  ${_total == 0 ? '' : invMoney(_total)}'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class InventoryBuyPage extends StatefulWidget {
  const InventoryBuyPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<InventoryBuyPage> createState() => _InventoryBuyPageState();
}

class _InventoryBuyPageState extends State<InventoryBuyPage> {
  bool _newItem = false;
  late Future<List<Map<String, dynamic>>> _future = widget.appState.client.inventoryList();
  final _q = TextEditingController();
  final Map<String, _CartLine> _cart = {};
  final _name = TextEditingController();
  final _productCode = TextEditingController();
  final _qty = TextEditingController(text: '1');
  final _cost = TextEditingController();
  final _price = TextEditingController();
  String _category = 'device';
  String _pay = 'Cash';
  bool _busy = false;

  @override
  void dispose() {
    _q.dispose();
    _name.dispose();
    _productCode.dispose();
    _qty.dispose();
    _cost.dispose();
    _price.dispose();
    for (final line in _cart.values) {
      line.dispose();
    }
    super.dispose();
  }

  num get _restockTotal {
    num sum = 0;
    for (final line in _cart.values) {
      final cost = num.tryParse(line.price.text.trim()) ?? 0;
      sum += cost * line.qty;
    }
    return sum;
  }

  Future<void> _submitRestock() async {
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请选择要进的商品')));
      return;
    }
    for (final line in _cart.values) {
      if (line.price.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${line.row['name']} 请填写成本')));
        return;
      }
    }
    final items = [
      for (final line in _cart.values)
        {
          'id': '${line.row['id']}',
          'qty': line.qty,
          'unitCost': num.tryParse(line.price.text.trim()),
        },
    ];
    final pay = _pay;
    final total = _restockTotal;
    final slipLines = [
      for (final line in _cart.values) '${line.row['name']} x${line.qty} @ ${line.price.text}',
    ];
    final client = widget.appState.client;
    popAndRunBackground(
      context,
      appState: widget.appState,
      title: '库存进货',
      slipText: formatAdminOpSlip(
        title: '库存进货',
        fields: {'付款': pay, '合计': invMoney(total)},
        extraLines: slipLines,
      ),
      run: () => client.inventoryPurchase(items: items, paymentMethod: pay),
    );
  }

  Future<void> _submitNew() async {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请填写名称')));
      return;
    }
    if (_cost.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请填写成本')));
      return;
    }
    final name = _name.text.trim();
    final category = _category;
    final productCode = _productCode.text.trim();
    final qty = num.tryParse(_qty.text.trim()) ?? 1;
    final cost = num.tryParse(_cost.text.trim());
    final priceText = _price.text.trim();
    final pay = _pay;
    final client = widget.appState.client;
    popAndRunBackground(
      context,
      appState: widget.appState,
      title: '库存进货',
      slipText: formatAdminOpSlip(
        title: '库存进货',
        fields: {
          '名称': name,
          '类别': inventoryCategoryLabels[category] ?? category,
          '编号': productCode,
          '数量': '$qty',
          '成本': _cost.text.trim(),
          '售价': priceText,
          '付款': pay,
        },
      ),
      run: () => client.inventoryPurchase(
        items: [
          {
            'name': name,
            'category': category,
            if (productCode.isNotEmpty) 'productCode': productCode,
            'qty': qty,
            'unitCost': cost,
            if (priceText.isNotEmpty) 'unitPrice': num.tryParse(priceText),
          },
        ],
        paymentMethod: pay,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('已有商品'), icon: Icon(Icons.inventory_2_outlined)),
              ButtonSegment(value: true, label: Text('新品'), icon: Icon(Icons.new_label_outlined)),
            ],
            selected: {_newItem},
            onSelectionChanged: _busy ? null : (v) => setState(() => _newItem = v.first),
          ),
        ),
        Expanded(
          child: _newItem ? _buildNew() : _buildExisting(),
        ),
      ],
    );
  }

  Widget _buildNew() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('只填名称和成本即可。产品编号留空自动生成；售价可稍后改。数量默认 1。'),
        const SizedBox(height: 12),
        TextField(controller: _name, enabled: !_busy, decoration: const InputDecoration(labelText: '名称', hintText: '例 XP-58 / 热敏纸 80mm')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _category,
          decoration: const InputDecoration(labelText: '类别'),
          items: [
            for (final e in inventoryCategoryLabels.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: _busy ? null : (v) => setState(() => _category = v ?? 'device'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _productCode,
          enabled: !_busy,
          decoration: const InputDecoration(labelText: '产品编号（可空=自动）', hintText: 'D-0001'),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _qty,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '数量', hintText: '1'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _cost,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '成本'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _price,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: '售价（可空）', hintText: '卖出时默认用这个价'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _pay,
          decoration: const InputDecoration(labelText: '付款'),
          items: const [
            DropdownMenuItem(value: 'Cash', child: Text('现金')),
            DropdownMenuItem(value: 'Card', child: Text('卡')),
            DropdownMenuItem(value: 'Transfer', child: Text('转账')),
          ],
          onChanged: _busy ? null : (v) => setState(() => _pay = v ?? 'Cash'),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _submitNew, child: Text(_busy ? '提交中…' : '进货入库')),
      ],
    );
  }

  Widget _buildExisting() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _q,
            enabled: !_busy,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '搜已有商品', isDense: true),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          child: FutureBuilder(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) return Center(child: Text('${snap.error}'));
              final q = _q.text.trim().toLowerCase();
              final rows = (snap.data ?? const <Map<String, dynamic>>[])
                  .where((r) {
                    if (q.isEmpty) return true;
                    return '${r['name'] ?? ''} ${r['product_code'] ?? ''} ${r['sku'] ?? ''}'.toLowerCase().contains(q);
                  })
                  .toList(growable: false);
              if (rows.isEmpty) return const Center(child: Text('没有已有商品，请切到「新品」'));
              return ListView.separated(
                itemCount: rows.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = rows[i];
                  final id = '${r['id']}';
                  final line = _cart[id];
                  return ListTile(
                    leading: Checkbox(
                      value: line != null,
                      onChanged: _busy
                          ? null
                          : (v) {
                              if (v == true) {
                                setState(() => _cart[id] = _CartLine(row: r, price: invMoney(r['unit_cost'])));
                              } else {
                                setState(() => _cart.remove(id)?.dispose());
                              }
                            },
                    ),
                    title: Text('${r['name'] ?? invProductCode(r)}'),
                    subtitle: Text('${invProductCode(r)} · 余 ${r['qty'] ?? 0} · 成本 ${invMoney(r['unit_cost']).isEmpty ? '未设' : invMoney(r['unit_cost'])}'),
                    trailing: line == null
                        ? null
                        : SizedBox(
                            width: 140,
                            child: Row(
                              children: [
                                IconButton(
                                  onPressed: _busy
                                      ? null
                                      : () {
                                          if (line.qty <= 1) {
                                            setState(() => _cart.remove(id)?.dispose());
                                          } else {
                                            setState(() => line.qty -= 1);
                                          }
                                        },
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                                Text('${line.qty}'),
                                IconButton(
                                  onPressed: _busy ? null : () => setState(() => line.qty += 1),
                                  icon: const Icon(Icons.add_circle_outline),
                                ),
                              ],
                            ),
                          ),
                    onTap: _busy
                        ? null
                        : () {
                            if (line == null) {
                              setState(() => _cart[id] = _CartLine(row: r, price: invMoney(r['unit_cost'])));
                            } else {
                              setState(() => line.qty += 1);
                            }
                          },
                  );
                },
              );
            },
          ),
        ),
        Material(
          elevation: 8,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_cart.isNotEmpty)
                  ..._cart.values.map(
                    (line) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${line.row['name']} × ${line.qty}'),
                      subtitle: TextField(
                        controller: line.price,
                        enabled: !_busy,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: '成本（改价才改）', isDense: true),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ),
                DropdownButtonFormField<String>(
                  value: _pay,
                  decoration: const InputDecoration(labelText: '付款', isDense: true),
                  items: const [
                    DropdownMenuItem(value: 'Cash', child: Text('现金')),
                    DropdownMenuItem(value: 'Card', child: Text('卡')),
                    DropdownMenuItem(value: 'Transfer', child: Text('转账')),
                  ],
                  onChanged: _busy ? null : (v) => setState(() => _pay = v ?? 'Cash'),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _busy || _cart.isEmpty ? null : _submitRestock,
                  child: Text(_busy ? '提交中…' : '进货  ${_restockTotal == 0 ? '' : invMoney(_restockTotal)}'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
