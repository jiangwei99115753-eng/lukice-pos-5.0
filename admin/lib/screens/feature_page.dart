import 'package:flutter/material.dart';

import '../nav/admin_catalog.dart';
import '../ops/background_op.dart';
import '../ops/job_titles.dart';
import '../ops/shop_quota_label.dart';
import '../state/app_state.dart';
import '../util/billing_date.dart';
import '../util/csv_export.dart';
import '../util/device_list.dart';
import '../widgets/date_field.dart';
import '../widgets/pending_form.dart';
import '../widgets/quick_ops.dart';
import '../widgets/recharge_action.dart';
import '../widgets/refreshable_async.dart';
import '../widgets/simple_bar_chart.dart';
import 'operators_page.dart';
import 'billing_pages.dart';
import 'cashbook_pages.dart';
import 'inventory_pages.dart';
import 'menu_pages.dart';
import 'merchant_onboard_page.dart';
import 'merchants_pages.dart';
import 'ops_pages.dart';
import 'pending_pages.dart';
import 'settlement_pages.dart';
import 'manual_page.dart';
import 'system_pages.dart';
import 'whatsapp_pages.dart';

class FeaturePage extends StatelessWidget {
  const FeaturePage({
    super.key,
    required this.appState,
    required this.moduleTitle,
    required this.item,
  });

  final AppState appState;
  final String moduleTitle;
  final AdminFeatureItem item;

  @override
  Widget build(BuildContext context) {
    final liveOps = loginActionBody(appState, item.id);
    final createItem = adminModules.expand((m) => m.items).firstWhere((i) => i.id == AdminFeature.merchantCreate);
    Widget? createWrapped;
    if (item.id == AdminFeature.merchantCreate && liveOps != null) {
      createWrapped = Column(
        children: [
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(appState.t('f.merchantOnboard', fallback: '开户说明')),
            subtitle: Text(appState.t('onboard.flowHint')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: Text(appState.t('f.merchantOnboard', fallback: '开户说明'))),
                    body: MerchantOnboardPage(appState: appState),
                  ),
                ),
              );
            },
          ),
          const Divider(height: 1),
          Expanded(child: liveOps),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(appState.t('f.${item.id.name}', fallback: item.title))),
      body: createWrapped ??
          liveOps ??
          switch (item.id) {
        AdminFeature.merchantOnboard => MerchantOnboardPage(
            appState: appState,
            onCreate: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => FeaturePage(
                    appState: appState,
                    moduleTitle: appState.t('m.merchants', fallback: '商户'),
                    item: createItem,
                  ),
                ),
              );
            },
          ),
        AdminFeature.operatorsList => OperatorsListPage(appState: appState),
        AdminFeature.operatorCreate => OperatorCreatePage(appState: appState),
        AdminFeature.operatorEdit => OperatorActionPage(appState: appState, kind: OperatorActionKind.edit),
        AdminFeature.operatorSuspend => OperatorActionPage(appState: appState, kind: OperatorActionKind.suspend),
        AdminFeature.operatorResume => OperatorActionPage(appState: appState, kind: OperatorActionKind.resume),
        AdminFeature.operatorDelete => OperatorActionPage(appState: appState, kind: OperatorActionKind.delete),
        AdminFeature.merchantsList => _AccountsList(appState: appState),
        AdminFeature.staffList => StaffListPage(appState: appState),
        AdminFeature.billingSeats => BillingSeatsPage(appState: appState),
        AdminFeature.billingExpiry => BillingExpiryPage(appState: appState),
        AdminFeature.billingConfig => BillingConfigPage(appState: appState),
        AdminFeature.billingLog => BillingLogPage(appState: appState),
        AdminFeature.auditLog => AuditLogPage(appState: appState),
        AdminFeature.settlementOpen => SettlementOpenPage(appState: appState),
        AdminFeature.settlementClosed => SettlementClosedPage(appState: appState),
        AdminFeature.cashbookSummary => CashbookSummaryPage(appState: appState),
        AdminFeature.cashbookList => CashbookListPage(appState: appState),
        AdminFeature.cashbookIncome => CashbookCreatePage(appState: appState, kind: 'income'),
        AdminFeature.cashbookExpense => CashbookCreatePage(appState: appState, kind: 'expense'),
        AdminFeature.inventoryList => InventoryListPage(appState: appState),
        AdminFeature.inventorySell => InventorySellPage(appState: appState),
        AdminFeature.inventoryBuy => InventoryBuyPage(appState: appState),
        AdminFeature.menuCategories => MenuCategoriesPage(appState: appState),
        AdminFeature.menuItems => MenuItemsPage(appState: appState),
        AdminFeature.menuBulkAdd => MenuBulkAddPage(appState: appState),
        AdminFeature.menuImages => MenuImagesPage(appState: appState),
        AdminFeature.menuSync => MenuSyncPage(appState: appState),
        AdminFeature.devicesList => _DevicesHub(appState: appState),
        AdminFeature.reportDailyMonthly => _ReportList(
            appState: appState,
            exportName: 'daily_monthly',
            chartLabel: (r) => '${r['displayName'] ?? r['display_name'] ?? _shopLabel(r)} ${r['dateKey'] ?? r['date_key'] ?? ''}',
            chartValue: (r) => ((r['net'] as num?) ?? 0).toDouble(),
            loader: ({from, to, ownerUserId}) =>
                appState.client.dailyMonthly(from: from, to: to, ownerUserId: ownerUserId),
            line: (r) =>
                '${r['period'] ?? ''} ${r['dateKey'] ?? r['date_key'] ?? ''} · ${_shopLabel(r)} · 销 ${r['salesTotal'] ?? r['sales_total'] ?? 0} · 支 ${r['expenseTotal'] ?? r['expense_total'] ?? 0} · 净 ${r['net'] ?? 0}',
          ),
        AdminFeature.reportSettlementExpense => _ReportList(
            appState: appState,
            exportName: 'settlement_expenses',
            chartLabel: (r) => '${r['kind'] ?? ''} ${r['supplierName'] ?? r['supplier_name'] ?? _shopLabel(r)}',
            chartValue: (r) => ((r['amount'] as num?) ?? 0).toDouble(),
            loader: ({from, to, ownerUserId}) =>
                appState.client.settlementExpenses(from: from, to: to, ownerUserId: ownerUserId),
            line: (r) =>
                '${r['kind'] ?? ''} ${r['dateKey'] ?? r['date_key'] ?? ''} · ${_shopLabel(r)} · ${r['supplierName'] ?? r['supplier_name'] ?? r['category'] ?? ''} · ${r['amount'] ?? 0}',
          ),
        AdminFeature.reportSales => _ReportList(
            appState: appState,
            exportName: 'sales_summary',
            chartLabel: _shopLabel,
            chartValue: (r) => (r['total'] as num?)?.toDouble() ?? 0,
            loader: ({from, to, ownerUserId}) =>
                appState.client.salesSummary(from: from, to: to, ownerUserId: ownerUserId),
            line: (r) => '${_shopLabel(r)} · ${r['orders'] ?? 0} 单 · ${r['total'] ?? 0}',
            detail: _ReportDetailSpec(
              title: appState.t('f.reportSalesDetail', fallback: '销售明细'),
              exportName: 'sales_detail',
              loader: ({from, to, ownerUserId}) =>
                  appState.client.salesDetail(from: from, to: to, ownerUserId: ownerUserId),
              line: (r) =>
                  '${_shortDate(r['created_at'])} · ${_shopLabel(r)} · ${r['order_no'] ?? r['id']} · ${r['total'] ?? 0} · ${r['payment_method'] ?? ''}',
              onTap: (context, r) => _showJsonDialog(context, '行项目 ${r['order_no'] ?? r['id']}', r['items_json'] ?? r),
            ),
          ),
        AdminFeature.reportExpense => _ReportList(
            appState: appState,
            exportName: 'expense_summary',
            chartLabel: (r) => '${r['category'] ?? _shopLabel(r)}',
            chartValue: (r) => (r['amount'] as num?)?.toDouble() ?? 0,
            loader: ({from, to, ownerUserId}) =>
                appState.client.expenseSummary(from: from, to: to, ownerUserId: ownerUserId),
            line: (r) => '${_shopLabel(r)} · ${r['category'] ?? '未分类'} · ${r['amount'] ?? 0}',
            detail: _ReportDetailSpec(
              title: appState.t('f.reportExpenseDetail', fallback: '支出明细'),
              exportName: 'expense_detail',
              loader: ({from, to, ownerUserId}) =>
                  appState.client.expenseDetail(from: from, to: to, ownerUserId: ownerUserId),
              line: (r) =>
                  '${_shortDate(r['business_date'])} · ${_shopLabel(r)} · ${r['category'] ?? r['type'] ?? ''} · ${r['amount'] ?? 0}',
              onTap: (context, r) => _showJsonDialog(context, '支出 ${r['id'] ?? ''}', r),
            ),
          ),
        AdminFeature.reportFx => _ReportList(
            appState: appState,
            exportName: 'fx_summary',
            chartLabel: (r) => '${r['from_currency'] ?? ''}→${r['to_currency'] ?? ''}',
            chartValue: (r) => (r['count'] as num?)?.toDouble() ?? 0,
            loader: ({from, to, ownerUserId}) =>
                appState.client.fxSummary(from: from, to: to, ownerUserId: ownerUserId),
            line: (r) =>
                '${_shopLabel(r)} · ${r['from_currency'] ?? ''}→${r['to_currency'] ?? ''} · ${r['count'] ?? 0} 笔',
            detail: _ReportDetailSpec(
              title: appState.t('f.reportFxDetail', fallback: '换汇明细'),
              exportName: 'fx_detail',
              loader: ({from, to, ownerUserId}) =>
                  appState.client.fxDetail(from: from, to: to, ownerUserId: ownerUserId),
              line: (r) =>
                  '${_shortDate(r['business_date'])} · ${_shopLabel(r)} · ${r['from_amount'] ?? 0} ${r['from_currency'] ?? ''}→${r['to_amount'] ?? 0} ${r['to_currency'] ?? ''}',
              onTap: (context, r) => _showJsonDialog(context, '换汇 ${r['id'] ?? ''}', r),
            ),
          ),
        AdminFeature.reportSalesDetail => _ReportList(
            appState: appState,
            exportName: 'sales_detail',
            loader: ({from, to, ownerUserId}) =>
                appState.client.salesDetail(from: from, to: to, ownerUserId: ownerUserId),
            line: (r) =>
                '${_shortDate(r['created_at'])} · ${_shopLabel(r)} · ${r['order_no'] ?? r['id']} · ${r['total'] ?? 0} · ${r['payment_method'] ?? ''}',
            onTap: (context, r) => _showJsonDialog(context, '行项目 ${r['order_no'] ?? r['id']}', r['items_json'] ?? r),
          ),
        AdminFeature.reportExpenseDetail => _ReportList(
            appState: appState,
            exportName: 'expense_detail',
            loader: ({from, to, ownerUserId}) =>
                appState.client.expenseDetail(from: from, to: to, ownerUserId: ownerUserId),
            line: (r) =>
                '${_shortDate(r['business_date'])} · ${_shopLabel(r)} · ${r['category'] ?? r['type'] ?? ''} · ${r['amount'] ?? 0}',
            onTap: (context, r) => _showJsonDialog(context, '支出 ${r['id'] ?? ''}', r),
          ),
        AdminFeature.reportFxDetail => _ReportList(
            appState: appState,
            exportName: 'fx_detail',
            loader: ({from, to, ownerUserId}) =>
                appState.client.fxDetail(from: from, to: to, ownerUserId: ownerUserId),
            line: (r) =>
                '${_shortDate(r['business_date'])} · ${_shopLabel(r)} · ${r['from_amount'] ?? 0} ${r['from_currency'] ?? ''}→${r['to_amount'] ?? 0} ${r['to_currency'] ?? ''}',
            onTap: (context, r) => _showJsonDialog(context, '换汇 ${r['id'] ?? ''}', r),
          ),
        AdminFeature.reportFxRates => _FxRatesPage(appState: appState),
        AdminFeature.waStatus => WaStatusPage(appState: appState),
        AdminFeature.waOutbox => WaOutboxPage(appState: appState),
        AdminFeature.waTemplates => WaTemplatesPage(appState: appState),
        AdminFeature.waTestSend => WaTestSendPage(appState: appState),
        AdminFeature.merchantWhatsappTo => WaShopSubscribePage(appState: appState),
        AdminFeature.auditErrors => _ErrorsList(appState: appState),
        AdminFeature.auditErrorCodes => ErrorCodesPage(appState: appState),
        AdminFeature.systemLanguage => SystemLanguagePage(appState: appState),
        AdminFeature.systemPrinter => SystemPrinterPage(appState: appState),
        AdminFeature.systemReceiptSample => SystemReceiptSamplePage(appState: appState),
        AdminFeature.systemSync => SheetSyncPage(appState: appState),
        AdminFeature.systemUpdates => SystemUpdatesPage(appState: appState),
        AdminFeature.systemAbout => _AboutPage(appState: appState),
        AdminFeature.systemManual => AdminManualPage(appState: appState),
        _ => pendingBodyFor(item.id, context) ??
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ListTile(title: Text(item.title), subtitle: Text('$moduleTitle · ${appState.t('unimplemented')}')),
              ],
            ),
          },
    );
  }
}

class _AboutPage extends StatelessWidget {
  const _AboutPage({required this.appState});
  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(title: Text(appState.t('about.title')), subtitle: Text(appState.t('about.subtitle'))),
        ListTile(title: Text(appState.t('about.flow')), subtitle: Text(appState.t('about.flowBody'))),
        ListTile(title: Text(appState.t('about.super')), subtitle: Text(appState.t('about.superBody'))),
        ListTile(title: Text(appState.t('about.wa')), subtitle: Text(appState.t('about.waBody'))),
      ],
    );
  }
}

class _AccountsList extends StatefulWidget {
  const _AccountsList({required this.appState});
  final AppState appState;

  @override
  State<_AccountsList> createState() => _AccountsListState();
}

class _AccountsListState extends State<_AccountsList> {
  final _q = TextEditingController();
  late Future<List<Map<String, dynamic>>> _future = widget.appState.client.accounts();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _reloadAccounts() {
    if (mounted) setState(() => _future = widget.appState.client.accounts());
  }

  Future<void> _act(String action, Map<String, dynamic> r) async {
    final phone = '${r['phone'] ?? ''}';
    final id = '${r['id'] ?? ''}';
    final client = widget.appState.client;
    try {
    if (action == 'devices') {
      final shopId = '${r['shop_owner_id'] ?? id}';
      if (shopId.isEmpty) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => _AccountDevicesPage(
            appState: widget.appState,
            accountId: shopId,
            accountPhone: '${r['shop_owner_phone'] ?? r['shop_phone'] ?? phone}',
            title: '${r['shop_owner_name'] ?? r['display_name'] ?? r['phone']}',
          ),
        ),
      );
      return;
    }
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('缺少电话')));
      return;
    }
    switch (action) {
      case 'password':
        await pushLiveOp(
          context,
          appState: widget.appState,
          title: '改密',
          description: '独立改密，不改电话。',
          submitLabel: '改密',
          fields: [
            FormFieldSpec(id: 'phone', label: '电话', initial: phone, requiredField: true),
            const FormFieldSpec(id: 'password', label: '新密码', obscure: true, requiredField: true),
          ],
          onSubmit: (v) => client.merchantSetPassword(phone: v['phone']!, password: v['password']!),
        );
        break;
      case 'recharge':
        await pushRechargeOp(
          context,
          appState: widget.appState,
          phone: phone,
          description: '按机充值。deviceId 空=账号席位。默认 6 个月 / 1 年及对应金额。',
          onSuccess: _reloadAccounts,
        );
        return;
      case 'prefixes':
        await pushLiveOp(
          context,
          appState: widget.appState,
          title: '菜单权限',
          description: 'ALL=菜；空=默认 d。换汇独立菜单编号 x，例 d+x / ALL+x。',
          notifiesWhatsApp: true,
          submitLabel: '保存',
          fields: [
            FormFieldSpec(id: 'phone', label: '电话', initial: phone, requiredField: true),
            FormFieldSpec(
              id: 'prefixes',
              label: 'allowedMenuPrefixes',
              hint: 'ALL=菜；空=默认 d；换汇加 x，例 d+x / ALL+x',
              initial: '${r['allowed_menu_prefixes'] ?? ''}',
            ),
          ],
          onSubmit: (v) => client.merchantSetPrefixes(phone: v['phone']!, prefixes: v['prefixes']),
        );
        break;
      case 'whatsapp':
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppBar(title: Text(widget.appState.t('f.merchantWhatsappTo', fallback: '收信 / 订阅'))),
              body: WaShopSubscribePage(
                appState: widget.appState,
                initialPhone: phone,
                initialShopKey: id,
                initialWhatsappTo: '${r['whatsapp_to'] ?? ''}',
              ),
            ),
          ),
        );
        break;
      case 'edit':
        await pushLiveOp(
          context,
          appState: widget.appState,
          title: '改商户资料',
          description: '改店名 / 收银模式 / 职位。职位：会计=公司报表/跨号菜单；销售/员工=普通店员。',
          submitLabel: '保存',
          fields: [
            FormFieldSpec(id: 'phone', label: '电话', initial: phone, requiredField: true),
            FormFieldSpec(id: 'displayName', label: '显示名', initial: '${r['display_name'] ?? ''}'),
            FormFieldSpec(
              id: 'posMode',
              label: '收银模式',
              options: const ['（不改）', 'retail', 'restaurant'],
              initial: ['retail', 'restaurant'].contains('${r['pos_mode']}') ? '${r['pos_mode']}' : '（不改）',
            ),
            jobTitleField(initial: '${r['job_title'] ?? ''}'),
          ],
          onSubmit: (v) => client.merchantUpdate(
            phone: v['phone']!,
            displayName: v['displayName'],
            posMode: v['posMode'] == '（不改）' ? null : v['posMode'],
            jobTitle: v['jobTitle'],
          ),
        );
        break;
      case 'adjust':
        await pushLiveOp(
          context,
          appState: widget.appState,
          title: '充值纠错',
          description: '不收钱，只改到期日。天数可负。',
          submitLabel: '纠错',
          fields: [
            FormFieldSpec(id: 'phone', label: '电话', initial: phone, requiredField: true),
            const FormFieldSpec(id: 'deviceId', label: '设备', hint: '先填电话自动列出；一台自动选。不选=账号席位'),
            const FormFieldSpec(id: 'days', label: '调整天数（可负）', keyboard: TextInputType.number),
            const FormFieldSpec(id: 'expiresAt', label: '或到期日 YYYY-MM-DD'),
            const FormFieldSpec(id: 'note', label: '备注', initial: 'admin-adjust'),
          ],
          onSubmit: (v) => client.billingAdjust(
            phone: v['phone']!,
            deviceId: v['deviceId'],
            days: v['days'],
            expiresAt: v['expiresAt'],
            note: v['note'],
          ),
          onSuccess: _reloadAccounts,
        );
        return;
      case 'delete':
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('删除商户？'),
            content: Text('将删除 $phone。若为店主会连下属员工一起删，不可恢复。'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
            ],
          ),
        );
        if (ok == true) {
          runAdminBackgroundOp(
            widget.appState,
            title: '删除商户',
            slipText: formatAdminOpSlip(title: '删除商户', fields: {'电话': phone}),
            run: () => client.merchantDelete(phone: phone),
            onSuccess: () {
              if (mounted) setState(() => _future = widget.appState.client.accounts());
            },
          );
        }
        return;
      case 'suspend':
        runAdminBackgroundOp(
          widget.appState,
          title: '停用帐户',
          slipText: formatAdminOpSlip(title: '停用帐户', fields: {'电话': phone}),
          run: () => client.loginUserStatus(phone: phone, status: 'disabled'),
          onSuccess: () {
            if (mounted) setState(() => _future = widget.appState.client.accounts());
          },
        );
        return;
      case 'resume':
        runAdminBackgroundOp(
          widget.appState,
          title: '恢复帐户',
          slipText: formatAdminOpSlip(title: '恢复帐户', fields: {'电话': phone}),
          run: () => client.loginUserStatus(phone: phone, status: 'active'),
          onSuccess: () {
            if (mounted) setState(() => _future = widget.appState.client.accounts());
          },
        );
        return;
    }
    if (mounted) setState(() => _future = widget.appState.client.accounts());
    } catch (err) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$err')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _q,
            decoration: const InputDecoration(
              labelText: '搜索',
              hintText: '店名 / 电话 / 模式',
              border: OutlineInputBorder(),
              isDense: true,
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => setState(() => _future = widget.appState.client.accounts()),
            child: FutureBuilder(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return _Retry(message: '${snap.error}', onRetry: () => setState(() => _future = widget.appState.client.accounts()));
                }
                final q = _q.text.trim().toLowerCase();
                final rows = (snap.data ?? const <Map<String, dynamic>>[])
                    .where((r) {
                      if (q.isEmpty) return true;
                      final blob =
                          '${r['display_name'] ?? ''} ${r['phone'] ?? ''} ${r['pos_mode'] ?? ''} ${r['user_status'] ?? ''} ${r['whatsapp_to'] ?? ''} ${r['job_title'] ?? ''}'
                              .toLowerCase();
                      return blob.contains(q);
                    })
                    .toList(growable: false);
                if (rows.isEmpty) {
                  return ListView(children: const [SizedBox(height: 120), Center(child: Text('暂无商户（Sheet 尚未同步）'))]);
                }
                return ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
              final waTo = '${r['whatsapp_to'] ?? r['phone'] ?? ''}';
              final job = '${r['job_title'] ?? ''}'.trim();
              final theme = Theme.of(context).textTheme;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 12, top: 12),
                      child: Icon(Icons.storefront_outlined),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${r['display_name'] ?? r['phone'] ?? r['id']}', style: theme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              '${r['role'] ?? ''} · ${r['phone'] ?? ''} · ${r['user_status'] ?? ''}'
                              '${r['pos_mode'] != null ? ' · ${r['pos_mode']}' : ''}'
                              '${job.isNotEmpty ? ' · 职位 $job' : ''}'
                              '${r['allowed_menu_prefixes'] != null && '${r['allowed_menu_prefixes']}'.isNotEmpty ? ' · 菜单 ${r['allowed_menu_prefixes']}' : ''}',
                              style: theme.bodySmall,
                            ),
                            Text(
                              '${billingExpiryLine(r)} · ${r['plan_status'] ?? '-'} · 收信 ${waTo.isEmpty ? '-' : waTo}',
                              style: theme.bodySmall,
                            ),
                            Text(shopDeviceQuotaLine(r), style: theme.bodySmall),
                            Text(shopStaffQuotaLine(r), style: theme.bodySmall),
                          ],
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                  onSelected: (v) => _act(v, r),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('改资料')),
                    PopupMenuItem(value: 'password', child: Text('改密')),
                    PopupMenuItem(value: 'recharge', child: Text('充值')),
                    PopupMenuItem(value: 'adjust', child: Text('纠错到期')),
                    PopupMenuItem(value: 'prefixes', child: Text('菜单权限')),
                    PopupMenuItem(value: 'whatsapp', child: Text('收信 / 订阅')),
                    PopupMenuItem(value: 'devices', child: Text('管设备')),
                    PopupMenuItem(value: 'suspend', child: Text('停用帐户')),
                    PopupMenuItem(value: 'resume', child: Text('恢复帐户')),
                    PopupMenuItem(value: 'delete', child: Text('删除商户')),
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

String _deviceActionLabel(AppState appState, String action) {
  switch (action) {
    case 'approve':
      return appState.t('approve');
    case 'unlock':
      return appState.t('unlock');
    case 'enable':
      return appState.t('enableUnlockApprove');
    case 'lock':
      return appState.t('lock');
    case 'revoke':
      return appState.t('revoke');
    case 'primary':
      return appState.t('primary');
    case 'unbind':
      return appState.t('unbind');
    case 'disable_soft':
      return appState.t('disableSoft');
    case 'enable_soft':
      return appState.t('enableSoft');
    case 'recharge':
      return appState.t('recharge');
    default:
      return action;
  }
}

List<PopupMenuEntry<String>> _deviceActionItems(AppState appState, String status) {
  return [
    if (status != 'approved') PopupMenuItem(value: 'approve', child: Text(appState.t('approve'))),
    PopupMenuItem(value: 'unlock', child: Text(appState.t('unlock'))),
    PopupMenuItem(value: 'enable', child: Text(appState.t('enableUnlockApprove'))),
    if (status == 'disabled') PopupMenuItem(value: 'enable_soft', child: Text(appState.t('enableSoft'))),
    if (status != 'disabled') PopupMenuItem(value: 'disable_soft', child: Text(appState.t('disableSoft'))),
    PopupMenuItem(value: 'recharge', child: Text(appState.t('recharge'))),
    PopupMenuItem(value: 'lock', child: Text(appState.t('lock'))),
    if (status == 'approved' || status == 'pending') PopupMenuItem(value: 'revoke', child: Text(appState.t('revoke'))),
    if (status == 'approved') PopupMenuItem(value: 'primary', child: Text(appState.t('primary'))),
    PopupMenuItem(value: 'unbind', child: Text(appState.t('unbind'))),
  ];
}

Future<bool> _runDeviceAct(
  BuildContext context, {
  required AppState appState,
  required String action,
  required Map<String, dynamic> row,
  required String accountPhone,
  VoidCallback? onSuccess,
}) async {
  final phone = '${row['phone'] ?? accountPhone}';
  final deviceId = '${row['device_id'] ?? ''}';
  if (phone.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(appState.t('missingPhone'))));
    return false;
  }
  final client = appState.client;
  if (action == 'recharge') {
    await pushRechargeOp(
      context,
      appState: appState,
      phone: phone,
      deviceId: deviceId,
      requireDevice: true,
      description: '写入该机席位，同时更新店铺到期日。默认 6 个月 / 1 年及对应金额。',
      onSuccess: onSuccess,
    );
    return true;
  }
  if ((action == 'primary' || action == 'unbind' || action == 'disable_soft' || action == 'enable_soft') &&
      deviceId.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(appState.t('missingDeviceId'))));
    return false;
  }
  final title = _deviceActionLabel(appState, action);
  runAdminBackgroundOp(
    appState,
    title: title,
    slipText: formatAdminOpSlip(
      title: title,
      fields: {'电话': phone, '设备': deviceId},
    ),
    run: () async {
      switch (action) {
        case 'approve':
          await client.loginApprove(phone: phone, deviceId: deviceId);
          break;
        case 'unlock':
          await client.loginUnlock(phone: phone, deviceId: deviceId);
          break;
        case 'enable':
          await client.loginEnable(phone: phone, deviceId: deviceId);
          break;
        case 'lock':
          await client.loginLock(phone: phone, deviceId: deviceId);
          break;
        case 'revoke':
          await client.loginRevoke(phone: phone, deviceId: deviceId);
          break;
        case 'primary':
          await client.deviceSetPrimary(phone: phone, deviceId: deviceId);
          break;
        case 'unbind':
          await client.deviceUnbind(phone: phone, deviceId: deviceId);
          break;
        case 'disable_soft':
          await client.deviceDisableSoft(phone: phone, deviceId: deviceId);
          break;
        case 'enable_soft':
          await client.deviceEnableSoft(phone: phone, deviceId: deviceId);
          break;
      }
    },
    onSuccess: onSuccess,
  );
  return true;
}

class _DevicesHub extends StatefulWidget {
  const _DevicesHub({required this.appState});
  final AppState appState;

  @override
  State<_DevicesHub> createState() => _DevicesHubState();
}

class _DevicesHubState extends State<_DevicesHub> {
  final _q = TextEditingController();
  String _status = 'pending';
  bool _busy = false;
  late Future<List<Map<String, dynamic>>> _future = _load();

  Future<List<Map<String, dynamic>>> _load() => widget.appState.client.devicesOverview(
        status: _status.isEmpty ? null : _status,
        q: _q.text.trim().isEmpty ? null : _q.text.trim(),
      );

  Future<void> _act(String action, Map<String, dynamic> row) async {
    await _runDeviceAct(
      context,
      appState: widget.appState,
      action: action,
      row: row,
      accountPhone: '${row['phone'] ?? ''}',
      onSuccess: () {
        if (mounted) setState(() => _future = _load());
      },
    );
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.appState.t;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (final e in [
                    ('pending', t('statusPending')),
                    ('locked', t('statusLocked')),
                    ('disabled', t('statusDisabled')),
                    ('approved', t('statusApproved')),
                    ('', t('all')),
                  ])
                    FilterChip(
                      label: Text(e.$2),
                      selected: _status == e.$1,
                      onSelected: (_) => setState(() {
                        _status = e.$1;
                        _future = _load();
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _q,
                      decoration: InputDecoration(
                        labelText: t('search'),
                        hintText: t('searchHintDevice'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) => setState(() => _future = _load()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: () => setState(() => _future = _load()), child: Text(t('filter'))),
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
                  return _Retry(message: '${snap.error}', onRetry: () => setState(() => _future = _load()));
                }
                final rows = dedupeDevicesForAdmin(snap.data ?? const []);
                if (rows.isEmpty) {
                  return ListView(children: [SizedBox(height: 120), Center(child: Text(t('noDevices')))]);
                }
                return ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    final status = '${r['device_status'] ?? ''}'.toLowerCase();
                    return ListTile(
                      leading: Icon(
                        status == 'pending'
                            ? Icons.hourglass_empty
                            : status == 'locked'
                                ? Icons.lock_outlined
                                : status == 'disabled'
                                    ? Icons.phonelink_erase_outlined
                                    : Icons.point_of_sale_outlined,
                      ),
                      title: Text('${_deviceShopTitle(r)} · ${r['model'] ?? r['platform'] ?? ''}'),
                      subtitle: Text(
                        '${_deviceShopPhone(r)} · ${r['device_status'] ?? ''} · 机号 ${r['machine_no'] ?? '-'}\n'
                        '${r['device_id'] ?? r['id']}'
                        '${r['days_left'] != null ? ' · ${billingExpiryLine(r)}' : ''}',
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_busy)
                            const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                          else
                            PopupMenuButton<String>(
                              tooltip: t('more'),
                              onSelected: (v) => _act(v, r),
                              itemBuilder: (_) => _deviceActionItems(widget.appState, status),
                            ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () {
                        final uid = '${r['shop_owner_id'] ?? r['user_id'] ?? ''}';
                        if (uid.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('missingUserId'))));
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => _AccountDevicesPage(
                              appState: widget.appState,
                              accountId: uid,
                              accountPhone: _deviceShopPhone(r),
                              title: _deviceShopTitle(r),
                            ),
                          ),
                        ).then((_) {
                          if (mounted) setState(() => _future = _load());
                        });
                      },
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

class _AccountDevicesPage extends StatefulWidget {
  const _AccountDevicesPage({
    required this.appState,
    required this.accountId,
    required this.accountPhone,
    required this.title,
  });

  final AppState appState;
  final String accountId;
  final String accountPhone;
  final String title;

  @override
  State<_AccountDevicesPage> createState() => _AccountDevicesPageState();
}

class _AccountDevicesPageState extends State<_AccountDevicesPage> {
  late Future<List<Map<String, dynamic>>> _future =
      widget.appState.client.devices(widget.accountId);
  bool _busy = false;

  Future<void> _reload() async {
    setState(() => _future = widget.appState.client.devices(widget.accountId));
  }

  Future<void> _act(String action, Map<String, dynamic> row) async {
    await _runDeviceAct(
      context,
      appState: widget.appState,
      action: action,
      row: row,
      accountPhone: widget.accountPhone,
      onSuccess: () {
        if (mounted) _reload();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.title} · 设备')),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return _Retry(
                message: '${snap.error}',
                onRetry: _reload,
              );
            }
            final rows = dedupeDevicesForAdmin(snap.data ?? const []);
            if (rows.isEmpty) {
              return ListView(children: [SizedBox(height: 120), Center(child: Text(widget.appState.t('noDevices')))]);
            }
            return ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final r = rows[i];
                final status = '${r['device_status'] ?? ''}'.toLowerCase();
                return ListTile(
                  leading: Icon(
                    r['is_primary_device'] == true ? Icons.star : Icons.point_of_sale_outlined,
                  ),
                  title: Text('${r['model'] ?? r['platform'] ?? r['id']}'),
                  subtitle: Text(
                    '${r['device_status'] ?? ''} · ${r['app_version'] ?? ''} · 机号 ${r['machine_no'] ?? '-'}\n'
                    '${r['device_id'] ?? r['id']}'
                    '${r['days_left'] != null ? ' · ${billingExpiryLine(r)} · ${r['plan_status'] ?? ''}' : ''}',
                  ),
                  isThreeLine: true,
                  trailing: _busy
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                      : PopupMenuButton<String>(
                          tooltip: widget.appState.t('more'),
                          onSelected: (v) => _act(v, r),
                          itemBuilder: (_) => _deviceActionItems(widget.appState, status),
                        ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

String _shortDate(dynamic v) {
  final s = '${v ?? ''}'.trim();
  if (s.isEmpty) return '—';
  return s.length >= 10 ? s.substring(0, 10) : s;
}

String _deviceShopTitle(Map<String, dynamic> r) {
  final shop = '${r['shop_display_name'] ?? r['display_name'] ?? r['shop_phone'] ?? r['phone'] ?? '-'}'.trim();
  return shop.isEmpty ? '-' : shop;
}

String _deviceShopPhone(Map<String, dynamic> r) {
  final p = '${r['shop_phone'] ?? r['phone'] ?? ''}'.trim();
  return p;
}

String _shopLabel(Map<String, dynamic> r) {
  final name = '${r['display_name'] ?? r['displayName'] ?? ''}'.trim();
  final phone = '${r['phone'] ?? ''}'.trim();
  if (name.isNotEmpty && phone.isNotEmpty) return '$name · $phone';
  if (name.isNotEmpty) return name;
  if (phone.isNotEmpty) return phone;
  return '${r['owner_user_id'] ?? r['ownerUserId'] ?? '-'}';
}

Future<void> _showJsonDialog(BuildContext context, String title, Object? data) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(child: SelectableText('$data')),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(MaterialLocalizations.of(ctx).closeButtonLabel))],
    ),
  );
}

class _FxRatesPage extends StatefulWidget {
  const _FxRatesPage({required this.appState});
  final AppState appState;

  @override
  State<_FxRatesPage> createState() => _FxRatesPageState();
}

class _FxRatesPageState extends State<_FxRatesPage> {
  late Future<List<Map<String, dynamic>>> _future = widget.appState.client.fxRates();

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => setState(() => _future = widget.appState.client.fxRates()),
      child: FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _Retry(message: '${snap.error}', onRetry: () => setState(() => _future = widget.appState.client.fxRates()));
          }
          final rows = snap.data ?? const [];
          if (rows.isEmpty) {
            return ListView(children: [SizedBox(height: 120), Center(child: Text(widget.appState.t('noData')))]);
          }
          final rateBars = [
            for (final r in rows)
              (
                label: '${r['code'] ?? ''}',
                value: (r['rateToLak'] as num?)?.toDouble() ?? double.tryParse('${r['rateToLak'] ?? ''}') ?? 0,
              ),
          ];
          return ListView.separated(
            itemCount: rows.length + 1,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              if (i == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: const Text('只读 · Sheet Google Finance'),
                      subtitle: const Text('商户本机覆盖仍在 POS。管理端不改汇率。'),
                    ),
                    if (rateBars.any((b) => b.value > 0)) SimpleBarChart(bars: rateBars),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () async {
                            final csv = mapsToCsv(rows);
                            final path = await exportCsvFile('fx_rates', csv);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(path.isEmpty ? widget.appState.t('copied') : '${widget.appState.t('savedTo')} $path')),
                            );
                          },
                          icon: const Icon(Icons.download_outlined),
                          label: Text(widget.appState.t('exportCsv')),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final path = await exportExcelFile('fx_rates', rows);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(path.isEmpty ? widget.appState.t('copied') : '${widget.appState.t('savedTo')} $path')),
                            );
                          },
                          icon: const Icon(Icons.table_chart_outlined),
                          label: Text(widget.appState.t('exportXls')),
                        ),
                      ],
                    ),
                  ],
                );
              }
              final r = rows[i - 1];
              return ListTile(
                leading: Text('${r['code'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
                title: Text('1 ${r['code'] ?? ''} = ${r['rateToLak'] ?? '-'} LAK'),
                subtitle: Text('${r['pair'] ?? ''} · ${r['updatedAt'] ?? ''}\n${r['note'] ?? ''}'),
                isThreeLine: '${r['note'] ?? ''}'.trim().isNotEmpty,
              );
            },
          );
        },
      ),
    );
  }
}

class _ReportDetailSpec {
  const _ReportDetailSpec({
    required this.title,
    required this.loader,
    required this.line,
    this.onTap,
    this.exportName,
  });
  final String title;
  final String? exportName;
  final Future<List<Map<String, dynamic>>> Function({String? from, String? to, String? ownerUserId}) loader;
  final String Function(Map<String, dynamic>) line;
  final void Function(BuildContext context, Map<String, dynamic> row)? onTap;
}

class _ReportList extends StatefulWidget {
  const _ReportList({
    required this.appState,
    required this.loader,
    required this.line,
    this.onTap,
    this.detail,
    this.exportName,
    this.initialFrom,
    this.initialTo,
    this.initialOwnerId,
    this.chartLabel,
    this.chartValue,
  });
  final AppState appState;
  final Future<List<Map<String, dynamic>>> Function({String? from, String? to, String? ownerUserId}) loader;
  final String Function(Map<String, dynamic>) line;
  final void Function(BuildContext context, Map<String, dynamic> row)? onTap;
  final _ReportDetailSpec? detail;
  final String? exportName;
  final String? initialFrom;
  final String? initialTo;
  final String? initialOwnerId;
  final String Function(Map<String, dynamic>)? chartLabel;
  final double Function(Map<String, dynamic>)? chartValue;

  @override
  State<_ReportList> createState() => _ReportListState();
}

class _ReportListState extends State<_ReportList> {
  late final TextEditingController _from = TextEditingController(text: widget.initialFrom ?? '');
  late final TextEditingController _to = TextEditingController(text: widget.initialTo ?? '');
  late String _ownerId = widget.initialOwnerId ?? '';
  List<Map<String, dynamic>> _shops = const [];
  late Future<List<Map<String, dynamic>>> _future = _load();

  @override
  void initState() {
    super.initState();
    widget.appState.client.accounts().then((rows) {
      if (!mounted) return;
      setState(() {
        _shops = rows
            .where((r) => '${r['owner_user_id'] ?? ''}'.trim().isEmpty)
            .toList(growable: false);
      });
    }).catchError((_) {});
  }

  Future<List<Map<String, dynamic>>> _load() => widget.loader(
        from: _from.text.trim().isEmpty ? null : _from.text.trim(),
        to: _to.text.trim().isEmpty ? null : _to.text.trim(),
        ownerUserId: _ownerId.isEmpty ? null : _ownerId,
      );

  Future<void> _export(List<Map<String, dynamic>> rows, {required bool excel}) async {
    if (rows.isEmpty) return;
    final name = widget.exportName ?? 'report';
    final path = excel ? await exportExcelFile(name, rows) : await exportCsvFile(name, mapsToCsv(rows));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(path.isEmpty ? widget.appState.t('copied') : '${widget.appState.t('savedTo')} $path')),
    );
  }

  List<({String label, double value})> _chartBars(List<Map<String, dynamic>> rows) {
    final labelOf = widget.chartLabel ?? _shopLabel;
    double valueOf(Map<String, dynamic> r) {
      if (widget.chartValue != null) return widget.chartValue!(r);
      for (final k in const ['total', 'amount', 'count', 'orders', 'from_amount']) {
        final v = r[k];
        if (v is num) return v.toDouble();
        final p = double.tryParse('$v');
        if (p != null && p != 0) return p;
      }
      return 0;
    }

    final acc = <String, double>{};
    for (final r in rows) {
      final lab = labelOf(r);
      if (lab.isEmpty) continue;
      acc[lab] = (acc[lab] ?? 0) + valueOf(r);
    }
    final list = acc.entries.map((e) => (label: e.key, value: e.value)).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return list.take(12).toList(growable: false);
  }

  void _openDetail(Map<String, dynamic> r) {
    final spec = widget.detail;
    if (spec == null) return;
    final owner = '${r['owner_user_id'] ?? r['user_id'] ?? _ownerId}'.trim();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(spec.title)),
          body: _ReportList(
            appState: widget.appState,
            loader: spec.loader,
            line: spec.line,
            onTap: spec.onTap,
            exportName: spec.exportName,
            initialFrom: _from.text.trim(),
            initialTo: _to.text.trim(),
            initialOwnerId: owner,
          ),
        ),
      ),
    );
  }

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
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: DateField(
                      controller: _from,
                      label: widget.appState.t('from'),
                      locale: widget.appState.uiLocale,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DateField(
                      controller: _to,
                      label: widget.appState.t('to'),
                      locale: widget.appState.uiLocale,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _ownerId,
                      decoration: InputDecoration(
                        labelText: widget.appState.t('shop'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        DropdownMenuItem(value: '', child: Text(widget.appState.t('allShops'))),
                        for (final s in _shops)
                          DropdownMenuItem(
                            value: '${s['id']}',
                            child: Text(
                              '${s['display_name'] ?? s['phone'] ?? s['id']}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() {
                        _ownerId = v ?? '';
                        _future = _load();
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: () => setState(() => _future = _load()), child: Text(widget.appState.t('filter'))),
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
                  return _Retry(message: '${snap.error}', onRetry: () => setState(() => _future = _load()));
                }
                final rows = snap.data ?? const [];
                if (rows.isEmpty) {
                  return ListView(children: [SizedBox(height: 120), Center(child: Text(widget.appState.t('noData')))]);
                }
                final bars = _chartBars(rows);
                final showChart = bars.any((b) => b.value > 0);
                final showExport = widget.exportName != null;
                final offset = (showChart || showExport) ? 1 : 0;
                return ListView.separated(
                  itemCount: rows.length + offset,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    if (offset == 1 && i == 0) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (showChart) SimpleBarChart(bars: bars),
                          if (showExport)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _export(rows, excel: false),
                                  icon: const Icon(Icons.download_outlined),
                                  label: Text(widget.appState.t('exportCsv')),
                                ),
                                TextButton.icon(
                                  onPressed: () => _export(rows, excel: true),
                                  icon: const Icon(Icons.table_chart_outlined),
                                  label: Text(widget.appState.t('exportXls')),
                                ),
                              ],
                            ),
                        ],
                      );
                    }
                    final r = rows[i - offset];
                    return ListTile(
                      title: Text(widget.line(r)),
                      trailing: widget.detail != null ? const Icon(Icons.chevron_right) : null,
                      onTap: widget.detail != null
                          ? () => _openDetail(r)
                          : widget.onTap == null
                              ? null
                              : () => widget.onTap!(context, r),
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

class _ErrorsList extends StatefulWidget {
  const _ErrorsList({required this.appState});
  final AppState appState;

  @override
  State<_ErrorsList> createState() => _ErrorsListState();
}

class _ErrorsListState extends State<_ErrorsList> {
  final _q = TextEditingController();
  String _level = '';
  late Future<List<Map<String, dynamic>>> _future = _load();

  Future<List<Map<String, dynamic>>> _load() => widget.appState.client.errors(
        q: _q.text.trim().isEmpty ? null : _q.text.trim(),
        level: _level.isEmpty ? null : _level,
      );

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
                    hintText: 'message / code / user / device',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onSubmitted: (_) => setState(() => _future = _load()),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _level,
                items: const [
                  DropdownMenuItem(value: '', child: Text('全部级别')),
                  DropdownMenuItem(value: 'info', child: Text('info')),
                  DropdownMenuItem(value: 'warn', child: Text('warn')),
                  DropdownMenuItem(value: 'error', child: Text('error')),
                  DropdownMenuItem(value: 'fatal', child: Text('fatal')),
                ],
                onChanged: (v) => setState(() {
                  _level = v ?? '';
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
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return _Retry(message: '${snap.error}', onRetry: () => setState(() => _future = _load()));
                }
                final rows = snap.data ?? const [];
                if (rows.isEmpty) {
                  return ListView(children: const [SizedBox(height: 120), Center(child: Text('近期无报错'))]);
                }
                return ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    final level = '${r['level'] ?? ''}';
                    return ListTile(
                      leading: Icon(
                        level == 'fatal' ? Icons.dangerous : Icons.error_outline,
                        color: level == 'fatal' ? Colors.red : Colors.orange,
                      ),
                      title: Text('${r['message'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${r['source'] ?? ''} · ${r['code'] ?? ''} · ${r['owner_user_id'] ?? ''} · ${r['at'] ?? ''}'),
                      onTap: () => _showJsonDialog(
                        context,
                        '${r['code'] ?? 'error'}',
                        '${r['message']}\n\n${r['stack'] ?? ''}\n\n${r['context'] ?? ''}',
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

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return RefreshableAsync.error(message, onRetry: onRetry);
  }
}
