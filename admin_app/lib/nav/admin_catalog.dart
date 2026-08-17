import 'package:flutter/material.dart';

/// Live = wired to server or local. Pending = UI ready, server not connected yet.
enum FeatureReady { live, pending }

enum AdminFeature {
  // 1. 管理员
  operatorsList,
  operatorCreate,
  operatorEdit,
  operatorSuspend,
  operatorResume,
  operatorDelete,

  // 2. WhatsApp
  waStatus,
  waOutbox,
  waTemplates,
  waTestSend,
  waSendReport,

  // 3. 商户
  merchantsList,
  merchantOnboard,
  merchantCreate,
  merchantEdit,
  merchantPassword,
  staffList,
  staffCreate,
  staffReplace,
  menuPrefixes,
  merchantWhatsappTo,
  merchantSuspend,
  merchantResume,
  merchantDelete,

  // 4. 设备
  devicesList,
  deviceApprove,
  deviceRevoke,
  deviceUnlock,
  loginRepair,
  deviceLock,
  deviceSetPrimary,
  deviceUnbind,
  deviceDisable,
  deviceEnable,
  deviceQuota,
  staffQuota,

  // 5. 订阅
  billingSeats,
  billingExpiry,
  billingRecharge,
  billingAdjust,
  billingConfig,
  billingLog,

  // 6. 菜单
  menuCategories,
  menuItems,
  menuBulkAdd,
  menuImages,
  menuSync,

  // 7. 报表
  reportDailyMonthly,
  reportSettlementExpense,
  reportSales,
  reportSalesDetail,
  reportExpense,
  reportExpenseDetail,
  reportFx,
  reportFxDetail,
  reportFxRates,

  // 8. 结算
  settlementOpen,
  settlementClosed,

  // 9. 收支（Admin 独立店：库存买卖 + 帐目）
  cashbookSummary,
  cashbookList,
  cashbookIncome,
  cashbookExpense,
  inventoryList,
  inventorySell,
  inventoryBuy,

  // 10. 审计
  auditErrors,
  auditLog,
  auditErrorCodes,

  // 11. 系统
  systemLanguage,
  systemPrinter,
  systemReceiptSample,
  systemSync,
  systemUpdates,
  systemPassword,
  systemAbout,
  systemManual,
}

class AdminFeatureItem {
  const AdminFeatureItem({
    required this.id,
    required this.title,
    required this.icon,
    this.ready = FeatureReady.pending,
    this.notifiesWhatsApp = false,
  });

  final AdminFeature id;
  final String title;
  final IconData icon;
  final FeatureReady ready;
  final bool notifiesWhatsApp;
}

class AdminModule {
  const AdminModule({
    required this.id,
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  final String id;
  final String title;
  final IconData icon;
  final Color color;
  final List<AdminFeatureItem> items;
}

/// Matches server OPERATOR_PERMISSIONS (+ operators for super only).
const grantablePermissionKeys = <String>[
  'whatsapp',
  'merchants',
  'devices',
  'billing',
  'menu',
  'reports',
  'settlement',
  'cashbook',
  'audit',
  'system',
];

const permissionLabels = <String, String>{
  'operators': '管理员',
  'whatsapp': 'WhatsApp',
  'merchants': '商户',
  'devices': '设备',
  'billing': '订阅',
  'menu': '菜单',
  'reports': '报表',
  'settlement': '结算',
  'cashbook': '收支',
  'audit': '审计',
  'system': '系统',
};

const adminModules = <AdminModule>[
  AdminModule(
    id: 'operators',
    title: '管理员',
    icon: Icons.admin_panel_settings_outlined,
    color: Color(0xFF004D40),
    items: [
      AdminFeatureItem(id: AdminFeature.operatorsList, title: '业务员列表', icon: Icons.group_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.operatorCreate, title: '添加业务员', icon: Icons.person_add_alt_1_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.operatorEdit, title: '编辑业务员', icon: Icons.edit_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.operatorSuspend, title: '停用业务员', icon: Icons.person_off_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.operatorResume, title: '恢复业务员', icon: Icons.person_outline, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.operatorDelete, title: '删除业务员', icon: Icons.person_remove_outlined, ready: FeatureReady.live),
    ],
  ),
  AdminModule(
    id: 'whatsapp',
    title: 'WhatsApp',
    icon: Icons.chat_outlined,
    color: Color(0xFF128C7E),
    items: [
      AdminFeatureItem(id: AdminFeature.waStatus, title: '登录状态', icon: Icons.qr_code_2_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.waOutbox, title: '发信记录', icon: Icons.outbox_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.waTemplates, title: '通知模板', icon: Icons.article_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.waTestSend, title: '试发', icon: Icons.send_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.waSendReport, title: '立即发日报/月报', icon: Icons.campaign_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
    ],
  ),
  AdminModule(
    id: 'merchants',
    title: '商户',
    icon: Icons.storefront_outlined,
    color: Color(0xFF1565C0),
    items: [
      AdminFeatureItem(id: AdminFeature.merchantsList, title: '商户列表', icon: Icons.people_outline, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.merchantOnboard, title: '开户说明', icon: Icons.menu_book_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.merchantCreate, title: '新建商户', icon: Icons.person_add_alt_1_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.merchantEdit, title: '改商户资料', icon: Icons.edit_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.merchantPassword, title: '改商户密码', icon: Icons.lock_reset_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.staffList, title: '员工列表', icon: Icons.badge_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.staffCreate, title: '添加员工', icon: Icons.person_add_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.staffReplace, title: '替换员工', icon: Icons.swap_horiz_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.menuPrefixes, title: '菜单权限', icon: Icons.password_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.merchantWhatsappTo, title: '收信 / 订阅', icon: Icons.phone_iphone_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.merchantSuspend, title: '停用帐户', icon: Icons.lock_outline, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.merchantResume, title: '恢复帐户', icon: Icons.lock_open_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.merchantDelete, title: '删除商户', icon: Icons.delete_outline, ready: FeatureReady.live),
    ],
  ),
  AdminModule(
    id: 'devices',
    title: '设备',
    icon: Icons.point_of_sale_outlined,
    color: Color(0xFF6A1B9A),
    items: [
      AdminFeatureItem(id: AdminFeature.devicesList, title: '设备列表', icon: Icons.devices_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.deviceApprove, title: '批准设备', icon: Icons.verified_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.deviceRevoke, title: '拒绝 / 撤销', icon: Icons.cancel_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.deviceUnlock, title: '解锁登录', icon: Icons.lock_open_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.loginRepair, title: '修登录', icon: Icons.healing_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.deviceLock, title: '锁定设备', icon: Icons.lock_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.deviceSetPrimary, title: '设主设备', icon: Icons.star_outline, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.deviceUnbind, title: '解绑设备', icon: Icons.link_off_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.deviceDisable, title: '停用机', icon: Icons.phonelink_erase_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.deviceEnable, title: '启用机', icon: Icons.phonelink_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.deviceQuota, title: '设备配额', icon: Icons.tune_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.staffQuota, title: '员工配额', icon: Icons.groups_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
    ],
  ),
  AdminModule(
    id: 'billing',
    title: '订阅',
    icon: Icons.payments_outlined,
    color: Color(0xFF2E7D32),
    items: [
      AdminFeatureItem(id: AdminFeature.billingSeats, title: '计费席位', icon: Icons.event_seat_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.billingExpiry, title: '快到期名单', icon: Icons.event_busy_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.billingRecharge, title: '商户充值', icon: Icons.add_card_outlined, ready: FeatureReady.live, notifiesWhatsApp: true),
      AdminFeatureItem(id: AdminFeature.billingAdjust, title: '充值纠错', icon: Icons.tune_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.billingConfig, title: '计费参数', icon: Icons.settings_suggest_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.billingLog, title: '充值流水', icon: Icons.receipt_long_outlined, ready: FeatureReady.live),
    ],
  ),
  AdminModule(
    id: 'menu',
    title: '菜单',
    icon: Icons.restaurant_menu_outlined,
    color: Color(0xFFC62828),
    items: [
      AdminFeatureItem(id: AdminFeature.menuCategories, title: '分类', icon: Icons.category_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.menuItems, title: '商品', icon: Icons.fastfood_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.menuBulkAdd, title: '批量加商品', icon: Icons.playlist_add_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.menuImages, title: '菜品图片', icon: Icons.image_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.menuSync, title: '同步到 Sheet', icon: Icons.sync_outlined, ready: FeatureReady.live),
    ],
  ),
  AdminModule(
    id: 'reports',
    title: '报表',
    icon: Icons.bar_chart_outlined,
    color: Color(0xFFEF6C00),
    items: [
      AdminFeatureItem(id: AdminFeature.reportDailyMonthly, title: '日报月报', icon: Icons.calendar_month_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.reportSettlementExpense, title: '结算支出', icon: Icons.account_balance_wallet_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.reportSales, title: '销售汇总', icon: Icons.trending_up, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.reportSalesDetail, title: '销售明细', icon: Icons.receipt_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.reportExpense, title: '支出汇总', icon: Icons.money_off_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.reportExpenseDetail, title: '支出明细', icon: Icons.list_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.reportFx, title: '换汇汇总', icon: Icons.currency_exchange, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.reportFxDetail, title: '换汇明细', icon: Icons.swap_horiz_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.reportFxRates, title: '汇率表', icon: Icons.ssid_chart_outlined, ready: FeatureReady.live),
    ],
  ),
  AdminModule(
    id: 'settlement',
    title: '结算',
    icon: Icons.account_balance_outlined,
    color: Color(0xFF00838F),
    items: [
      AdminFeatureItem(id: AdminFeature.settlementOpen, title: '未结', icon: Icons.pending_actions_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.settlementClosed, title: '已结', icon: Icons.task_alt_outlined, ready: FeatureReady.live),
    ],
  ),
  AdminModule(
    id: 'cashbook',
    title: '收支',
    icon: Icons.account_balance_wallet_outlined,
    color: Color(0xFF5D4037),
    items: [
      AdminFeatureItem(id: AdminFeature.cashbookSummary, title: '收支汇总', icon: Icons.summarize_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.cashbookList, title: '收支明细', icon: Icons.list_alt_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.cashbookIncome, title: '记收入', icon: Icons.south_west, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.cashbookExpense, title: '记支出', icon: Icons.north_east, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.inventoryList, title: '库存', icon: Icons.inventory_2_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.inventorySell, title: '卖出', icon: Icons.point_of_sale_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.inventoryBuy, title: '进货', icon: Icons.add_shopping_cart_outlined, ready: FeatureReady.live),
    ],
  ),
  AdminModule(
    id: 'audit',
    title: '审计',
    icon: Icons.policy_outlined,
    color: Color(0xFF455A64),
    items: [
      AdminFeatureItem(id: AdminFeature.auditErrors, title: '报错记录', icon: Icons.warning_amber_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.auditLog, title: '操作日志', icon: Icons.history_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.auditErrorCodes, title: '错误码表', icon: Icons.tag_outlined, ready: FeatureReady.live),
    ],
  ),
  AdminModule(
    id: 'system',
    title: '系统',
    icon: Icons.settings_outlined,
    color: Color(0xFF37474F),
    items: [
      AdminFeatureItem(id: AdminFeature.systemManual, title: '说明书', icon: Icons.menu_book_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.systemLanguage, title: '语言', icon: Icons.language_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.systemPrinter, title: '打印机', icon: Icons.print_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.systemReceiptSample, title: '小票样张', icon: Icons.receipt_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.systemSync, title: '同步状态', icon: Icons.sync_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.systemUpdates, title: '升级包', icon: Icons.system_update_alt_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.systemPassword, title: '改自己密码', icon: Icons.lock_reset_outlined, ready: FeatureReady.live),
      AdminFeatureItem(id: AdminFeature.systemAbout, title: '关于', icon: Icons.info_outline, ready: FeatureReady.live),
    ],
  ),
];

const superOnlyFeatures = <AdminFeature>{
  AdminFeature.cashbookSummary,
  AdminFeature.cashbookList,
  AdminFeature.waSendReport,
  AdminFeature.loginRepair,
};

List<AdminModule> modulesFor(bool isSuper, List<String> permissions) {
  if (isSuper) return adminModules;
  final allowed = permissions.toSet();
  return adminModules
      .where((m) => m.id != 'operators' && allowed.contains(m.id))
      .map((m) {
        return AdminModule(
          id: m.id,
          title: m.title,
          icon: m.icon,
          color: m.color,
          items: m.items.where((i) => !superOnlyFeatures.contains(i.id)).toList(growable: false),
        );
      })
      .toList(growable: false);
}
