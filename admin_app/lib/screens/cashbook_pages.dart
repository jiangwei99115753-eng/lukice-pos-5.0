import 'package:flutter/material.dart';

import '../ops/background_op.dart';
import '../state/app_state.dart';
import '../util/csv_export.dart';
import '../widgets/date_field.dart';
import '../widgets/merchant_phone_field.dart';
import '../widgets/pending_form.dart';
import '../widgets/quick_ops.dart';

const cashbookIncomeCategories = <String, String>{
  'device_sale': '卖收银机',
  'printer_sale': '卖打印机',
  'paper_sale': '卖打印纸',
  'accessory_sale': '卖配件',
  'repair': '维修费',
  'other_income': '其他收入',
};

const cashbookExpenseCategories = <String, String>{
  'device_buy': '进收银机',
  'printer_buy': '进打印机',
  'paper_buy': '进打印纸',
  'accessory_buy': '进配件',
  'repair_parts': '维修配件',
  'shipping': '运费',
  'other_expense': '其他支出',
};

String cashbookCategoryLabel(String? code) {
  final key = code ?? '';
  return cashbookIncomeCategories[key] ?? cashbookExpenseCategories[key] ?? (key.isEmpty ? '-' : key);
}

String _lineTypeLabel(String? code) {
  switch (code) {
    case 'sale':
      return '零售';
    case 'purchase':
      return '进货';
    case 'manual':
      return '手工';
    default:
      return (code == null || code.isEmpty) ? '手工' : code;
  }
}

String _shortDate(dynamic v) {
  final s = '${v ?? ''}'.trim();
  if (s.isEmpty) return '—';
  return s.length >= 10 ? s.substring(0, 10) : s;
}

String _today() {
  final n = DateTime.now();
  final m = n.month.toString().padLeft(2, '0');
  final d = n.day.toString().padLeft(2, '0');
  return '${n.year}-$m-$d';
}

class CashbookSummaryPage extends StatefulWidget {
  const CashbookSummaryPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<CashbookSummaryPage> createState() => _CashbookSummaryPageState();
}

class _CashbookSummaryPageState extends State<CashbookSummaryPage> {
  final _from = TextEditingController();
  final _to = TextEditingController();
  late Future<Map<String, dynamic>> _future = _load();

  Future<Map<String, dynamic>> _load() => widget.appState.client.cashbookSummary(
        from: _from.text.trim().isEmpty ? null : _from.text.trim(),
        to: _to.text.trim().isEmpty ? null : _to.text.trim(),
      );

  @override
  void dispose() {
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
          child: Row(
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
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => setState(() => _future = _load()),
            child: FutureBuilder<Map<String, dynamic>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return ListView(
                    children: [
                      const SizedBox(height: 80),
                      Center(child: Text('${snap.error}')),
                    ],
                  );
                }
                final body = snap.data ?? const {};
                final totals = body['totals'] is Map ? Map<String, dynamic>.from(body['totals'] as Map) : <String, dynamic>{};
                final cats = (body['byCategory'] as List? ?? const [])
                    .whereType<Map>()
                    .map((e) => e.cast<String, dynamic>())
                    .toList(growable: false);
                return ListView(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.storefront_outlined),
                      title: Text('${body['shopName'] ?? 'Admin 独立店'}'),
                      subtitle: const Text('营收记在服务器，不进商户 Sheet。仅超管可见。'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.trending_up, color: Colors.green),
                      title: const Text('收入'),
                      subtitle: Text('${totals['income_count'] ?? 0} 笔'),
                      trailing: Text('${totals['income'] ?? 0}'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.trending_down, color: Colors.red),
                      title: const Text('支出'),
                      subtitle: Text('${totals['expense_count'] ?? 0} 笔'),
                      trailing: Text('${totals['expense'] ?? 0}'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.account_balance_wallet_outlined),
                      title: const Text('净额'),
                      subtitle: Text('${_from.text.isEmpty && _to.text.isEmpty ? '全部日期' : '${_from.text} → ${_to.text}'}'),
                      trailing: Text('${totals['net'] ?? 0}'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.percent_outlined),
                      title: const Text('零售毛利'),
                      subtitle: Text('成本 ${totals['cogs'] ?? 0}'),
                      trailing: Text('${totals['gross_profit'] ?? 0}'),
                    ),
                    const Divider(),
                    const ListTile(title: Text('按类别')),
                    if (cats.isEmpty)
                      const ListTile(subtitle: Text('暂无记录。硬件买卖走「卖出 / 进货」，维修等可记收入/支出。'))
                    else
                      for (final r in cats)
                        ListTile(
                          leading: Icon(
                            r['kind'] == 'income' ? Icons.south_west : Icons.north_east,
                            color: r['kind'] == 'income' ? Colors.green : Colors.red,
                          ),
                          title: Text(cashbookCategoryLabel('${r['category']}')),
                          subtitle: Text('${r['kind'] == 'income' ? '收入' : '支出'} · ${r['count'] ?? 0} 笔'),
                          trailing: Text('${r['amount'] ?? 0}'),
                        ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class CashbookListPage extends StatefulWidget {
  const CashbookListPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<CashbookListPage> createState() => _CashbookListPageState();
}

class _CashbookListPageState extends State<CashbookListPage> {
  final _q = TextEditingController();
  final _from = TextEditingController();
  final _to = TextEditingController();
  String _kind = '';
  bool _includeVoided = false;
  late Future<List<Map<String, dynamic>>> _future = _load();

  Future<List<Map<String, dynamic>>> _load() => widget.appState.client.cashbookList(
        q: _q.text.trim().isEmpty ? null : _q.text.trim(),
        from: _from.text.trim().isEmpty ? null : _from.text.trim(),
        to: _to.text.trim().isEmpty ? null : _to.text.trim(),
        kind: _kind.isEmpty ? null : _kind,
        includeVoided: _includeVoided,
      );

  @override
  void dispose() {
    _q.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  Future<void> _edit(Map<String, dynamic> r) async {
    final id = '${r['id'] ?? ''}';
    if (id.isEmpty) return;
    final kind = '${r['kind'] ?? 'income'}';
    final cats = kind == 'income' ? cashbookIncomeCategories : cashbookExpenseCategories;
    await pushLiveOp(
      context,
      appState: widget.appState,
      title: '改账',
      description: '修改已记账。作废请用「作废」。',
      submitLabel: '保存',
      fields: [
        FormFieldSpec(id: 'kind', label: '类型', options: const ['income', 'expense'], initial: kind),
        FormFieldSpec(
          id: 'category',
          label: '类别',
          options: cats.keys.toList(),
          initial: cats.containsKey('${r['category']}') ? '${r['category']}' : cats.keys.first,
        ),
        FormFieldSpec(id: 'itemName', label: '品名', initial: '${r['item_name'] ?? ''}'),
        FormFieldSpec(id: 'qty', label: '数量', keyboard: TextInputType.number, initial: '${r['qty'] ?? ''}'),
        FormFieldSpec(id: 'unitPrice', label: '单价', keyboard: TextInputType.number, initial: '${r['unit_price'] ?? ''}'),
        FormFieldSpec(id: 'amount', label: '金额', keyboard: TextInputType.number, initial: '${r['amount'] ?? ''}', requiredField: true),
        FormFieldSpec(
          id: 'paymentMethod',
          label: '付款',
          options: const ['Cash', 'Card', 'Transfer'],
          initial: ['Cash', 'Card', 'Transfer'].contains('${r['payment_method']}') ? '${r['payment_method']}' : 'Cash',
        ),
        FormFieldSpec(id: 'businessDate', label: '业务日', initial: _shortDate(r['business_date'])),
        FormFieldSpec(id: 'merchantPhone', label: '商户电话', initial: '${r['merchant_phone'] ?? ''}'),
        FormFieldSpec(id: 'merchantName', label: '商户名', initial: '${r['merchant_name'] ?? ''}'),
        FormFieldSpec(id: 'note', label: '备注', initial: '${r['note'] ?? ''}'),
      ],
      onSubmit: (v) => widget.appState.client.cashbookUpdate(
        id,
        kind: v['kind'],
        category: v['category'],
        itemName: v['itemName'],
        qty: v['qty'],
        unitPrice: v['unitPrice'],
        amount: v['amount'],
        paymentMethod: v['paymentMethod'],
        businessDate: v['businessDate'],
        merchantPhone: v['merchantPhone'],
        merchantName: v['merchantName'],
        note: v['note'],
      ),
    );
    if (mounted) setState(() => _future = _load());
  }

  Future<void> _void(Map<String, dynamic> r) async {
    final id = '${r['id'] ?? ''}';
    if (id.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('作废这笔记账？'),
        content: Text('${cashbookCategoryLabel('${r['category']}')} · ${r['amount'] ?? 0}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('作废')),
        ],
      ),
    );
    if (ok != true) return;
    final client = widget.appState.client;
    runAdminBackgroundOp(
      widget.appState,
      title: '作废记账',
      slipText: formatAdminOpSlip(
        title: '作废记账',
        fields: {
          '类别': cashbookCategoryLabel('${r['category']}'),
          '金额': '${r['amount'] ?? 0}',
          'id': id,
        },
      ),
      run: () => client.cashbookVoid(id),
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
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _q,
                      decoration: const InputDecoration(
                        labelText: '搜索',
                        hintText: '品名 / 商户 / 备注',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) => setState(() => _future = _load()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: _kind,
                    items: const [
                      DropdownMenuItem(value: '', child: Text('全部')),
                      DropdownMenuItem(value: 'income', child: Text('收入')),
                      DropdownMenuItem(value: 'expense', child: Text('支出')),
                    ],
                    onChanged: (v) => setState(() {
                      _kind = v ?? '';
                      _future = _load();
                    }),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('含作废'),
                    selected: _includeVoided,
                    onSelected: (v) => setState(() {
                      _includeVoided = v;
                      _future = _load();
                    }),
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
                  return ListView(children: [SizedBox(height: 80), Center(child: Text('${snap.error}'))]);
                }
                final rows = snap.data ?? const [];
                if (rows.isEmpty) {
                  return ListView(children: const [SizedBox(height: 120), Center(child: Text('暂无收支记录'))]);
                }
                return ListView.separated(
                  itemCount: rows.length + 1,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () async {
                            final csv = mapsToCsv(rows);
                            final path = await exportCsvFile('cashbook', csv);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(path.isEmpty ? '已复制到剪贴板' : '已保存 $path')),
                            );
                          },
                          icon: const Icon(Icons.download_outlined),
                          label: const Text('导出 CSV'),
                        ),
                      );
                    }
                    final r = rows[i - 1];
                    final income = '${r['kind']}' == 'income';
                    final voided = r['voided_at'] != null;
                    return ListTile(
                      leading: Icon(
                        income ? Icons.south_west : Icons.north_east,
                        color: voided ? Colors.grey : (income ? Colors.green : Colors.red),
                      ),
                      title: Text(
                        '${cashbookCategoryLabel('${r['category']}')}'
                        '${'${r['item_name'] ?? ''}'.trim().isEmpty ? '' : ' · ${r['item_name']}'}',
                      ),
                      subtitle: Text(
                        '${_lineTypeLabel('${r['line_type']}')}'
                        '${'${r['product_code'] ?? ''}'.trim().isEmpty ? '' : ' · ${r['product_code']}'}'
                        ' · ${_shortDate(r['business_date'])} · ${r['payment_method'] ?? ''}'
                        '${'${r['merchant_name'] ?? r['merchant_phone'] ?? ''}'.trim().isEmpty ? '' : ' · ${r['merchant_name'] ?? r['merchant_phone']}'}'
                        '${'${r['note'] ?? ''}'.trim().isEmpty ? '' : '\n${r['note']}'}'
                        '${voided ? '\n已作废' : ''}',
                      ),
                      isThreeLine: '${r['note'] ?? ''}'.trim().isNotEmpty || voided,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${income ? '+' : '-'}${r['amount'] ?? 0}',
                            style: TextStyle(
                              color: voided ? Colors.grey : (income ? Colors.green : Colors.red),
                              decoration: voided ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          if (!voided)
                            PopupMenuButton<String>(
                              onSelected: (v) {
                                if (v == 'void') _void(r);
                                if (v == 'edit') _edit(r);
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('改账')),
                                PopupMenuItem(value: 'void', child: Text('作废')),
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
    );
  }
}

class CashbookCreatePage extends StatefulWidget {
  const CashbookCreatePage({super.key, required this.appState, required this.kind});
  final AppState appState;
  final String kind; // income | expense

  @override
  State<CashbookCreatePage> createState() => _CashbookCreatePageState();
}

class _CashbookCreatePageState extends State<CashbookCreatePage> {
  late String _category = widget.kind == 'income' ? 'device_sale' : 'device_buy';
  String _pay = 'Cash';
  String _inventoryId = '';
  List<Map<String, dynamic>> _inventory = const [];
  List<String> _serverCats = const [];
  final _item = TextEditingController();
  final _qty = TextEditingController(text: '1');
  final _unit = TextEditingController();
  final _amount = TextEditingController();
  final _date = TextEditingController(text: _today());
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _note = TextEditingController();
  bool _busy = false;
  String? _message;
  bool _ok = false;

  @override
  void initState() {
    super.initState();
    widget.appState.client.inventoryList().then((rows) {
      if (mounted) setState(() => _inventory = rows);
    }).catchError((_) {});
    widget.appState.client.cashbookCategoryCodes().then((codes) {
      if (!mounted) return;
      final list = widget.kind == 'income' ? codes.income : codes.expense;
      setState(() {
        _serverCats = list;
        if (list.isNotEmpty && !list.contains(_category)) _category = list.first;
      });
    }).catchError((_) {});
  }

  Map<String, String> get _cats {
    final fallback = widget.kind == 'income' ? cashbookIncomeCategories : cashbookExpenseCategories;
    if (_serverCats.isEmpty) return fallback;
    return {
      for (final c in _serverCats) c: fallback[c] ?? c,
    };
  }

  void _syncAmount() {
    final qty = double.tryParse(_qty.text.trim());
    final unit = double.tryParse(_unit.text.trim());
    if (qty != null && unit != null && qty > 0 && unit >= 0) {
      _amount.text = (qty * unit).toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _item.dispose();
    _qty.dispose();
    _unit.dispose();
    _amount.dispose();
    _date.dispose();
    _phone.dispose();
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_amount.text.trim().isEmpty && (_qty.text.trim().isEmpty || _unit.text.trim().isEmpty)) {
      setState(() {
        _ok = false;
        _message = '请填金额，或数量 × 单价';
      });
      return;
    }
    final kind = widget.kind;
    final category = _category;
    final itemName = _item.text.trim();
    final qty = _qty.text.trim();
    final unitPrice = _unit.text.trim();
    final amount = _amount.text.trim();
    final pay = _pay;
    final date = _date.text.trim();
    final phone = _phone.text.trim();
    final name = _name.text.trim();
    final note = _note.text.trim();
    final inventoryId = _inventoryId;
    final client = widget.appState.client;
    final income = kind == 'income';
    setState(() {
      _item.clear();
      _unit.clear();
      _amount.clear();
      _note.clear();
      _ok = true;
      _message = null;
    });
    runAdminBackgroundOp(
      widget.appState,
      title: income ? '记收入' : '记支出',
      slipText: formatAdminOpSlip(
        title: income ? '记收入' : '记支出',
        fields: {
          '类别': cashbookCategoryLabel(category),
          '品名': itemName,
          '数量': qty,
          '单价': unitPrice,
          '金额': amount,
          '付款': pay,
          '日期': date,
          '电话': phone,
          '商户': name,
          '备注': note,
        },
      ),
      run: () => client.cashbookCreate(
        kind: kind,
        category: category,
        itemName: itemName,
        qty: qty,
        unitPrice: unitPrice,
        amount: amount,
        paymentMethod: pay,
        businessDate: date,
        merchantPhone: phone,
        merchantName: name,
        note: note,
        inventoryId: inventoryId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final income = widget.kind == 'income';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Material(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
          child: ListTile(
            leading: Icon(income ? Icons.south_west : Icons.north_east),
            title: Text(income ? '记收入' : '记支出'),
            subtitle: const Text('卖机 / 打印纸 / 打印机 / 维修等。真源在服务器，不进商户 Sheet。'),
          ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _category,
          decoration: const InputDecoration(labelText: '类别'),
          items: [
            for (final e in _cats.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: _busy ? null : (v) => setState(() => _category = v ?? _category),
        ),
        if (_inventory.isNotEmpty) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _inventoryId.isEmpty ? '' : _inventoryId,
            decoration: InputDecoration(
              labelText: widget.kind == 'income' ? '关联库存（卖出扣减）' : '关联库存（进货增加）',
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('不联动库存')),
              for (final inv in _inventory)
                DropdownMenuItem(
                  value: '${inv['id']}',
                  child: Text('${inv['name'] ?? inv['sku']} · 余 ${inv['qty'] ?? 0}'),
                ),
            ],
            onChanged: _busy
                ? null
                : (v) {
                    setState(() {
                      _inventoryId = v ?? '';
                      if (_inventoryId.isEmpty) return;
                      Map<String, dynamic>? inv;
                      for (final row in _inventory) {
                        if ('${row['id']}' == _inventoryId) {
                          inv = row;
                          break;
                        }
                      }
                      if (inv == null) return;
                      if (_item.text.trim().isEmpty) _item.text = '${inv['name'] ?? ''}';
                      final price = widget.kind == 'income' ? inv['unit_price'] : inv['unit_cost'];
                      if ('${price ?? ''}'.trim().isNotEmpty && _unit.text.trim().isEmpty) {
                        _unit.text = '$price';
                        _syncAmount();
                      }
                      final invCat = '${inv['category'] ?? ''}';
                      final mapped = widget.kind == 'income'
                          ? {'device': 'device_sale', 'printer': 'printer_sale', 'paper': 'paper_sale', 'accessory': 'accessory_sale'}[invCat]
                          : {'device': 'device_buy', 'printer': 'printer_buy', 'paper': 'paper_buy', 'accessory': 'accessory_buy'}[invCat];
                      if (mapped != null && _cats.containsKey(mapped)) _category = mapped;
                    });
                  },
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _item,
          enabled: !_busy,
          decoration: InputDecoration(
            labelText: '品名 / 型号',
            hintText: income ? '例 XP-58、热敏纸 80mm' : '例 进货 XP-58、维修主板',
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _qty,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '数量'),
                onChanged: (_) => _syncAmount(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _unit,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '单价'),
                onChanged: (_) => _syncAmount(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amount,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: '金额 LAK', hintText: '可手填，或由数量×单价算出'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _pay,
          decoration: const InputDecoration(labelText: '付款方式'),
          items: const [
            DropdownMenuItem(value: 'Cash', child: Text('Cash 现金')),
            DropdownMenuItem(value: 'Card', child: Text('Card 卡')),
            DropdownMenuItem(value: 'Transfer', child: Text('Transfer 转账')),
          ],
          onChanged: _busy ? null : (v) => setState(() => _pay = v ?? 'Cash'),
        ),
        const SizedBox(height: 12),
        DateField(
          controller: _date,
          label: '业务日',
          enabled: !_busy,
          locale: widget.appState.uiLocale,
        ),
        const SizedBox(height: 12),
        MerchantPhoneField(
          appState: widget.appState,
          controller: _phone,
          label: '商户电话（可空）',
          enabled: !_busy,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          enabled: !_busy,
          decoration: const InputDecoration(labelText: '商户 / 客户名（可空）'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _note,
          enabled: !_busy,
          decoration: const InputDecoration(labelText: '备注'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(income ? '记一笔收入' : '记一笔支出'),
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(
            _message!,
            style: TextStyle(color: _ok ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }
}
