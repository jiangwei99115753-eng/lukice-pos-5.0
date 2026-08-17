import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lukice_pos_admin/api/admin_api_client.dart';
import 'package:lukice_pos_admin/l10n/l10n.dart';
import 'package:lukice_pos_admin/l10n/manual_doc.dart';
import 'package:lukice_pos_admin/nav/admin_catalog.dart';
import 'package:lukice_pos_admin/ops/background_op.dart';
import 'package:lukice_pos_admin/ops/job_titles.dart';
import 'package:lukice_pos_admin/ops/shop_quota_label.dart';
import 'package:lukice_pos_admin/ops/update_releases.dart';
import 'package:lukice_pos_admin/printer/admin_printer_profile.dart';
import 'package:lukice_pos_admin/state/app_state.dart';
import 'package:lukice_pos_admin/util/billing_date.dart';
import 'package:lukice_pos_admin/util/csv_export.dart';
import 'package:lukice_pos_admin/util/device_list.dart';
import 'package:lukice_pos_admin/widgets/device_picker_field.dart';
import 'package:lukice_pos_admin/widgets/refreshable_async.dart';

void main() {
  test('formatBillingDate uses Laos expires_on not UTC prefix', () {
    expect(formatBillingDate('2026-08-09T17:00:00.000Z', expiresOn: '2026-08-10'), '2026-08-10');
    expect(formatBillingDate(null, expiresOn: null), '—');
    expect(billingDaysLabel(12), '剩 12 天');
    expect(billingDaysLabel(-3), '已过期 3 天');
    expect(
      billingExpiryLine({'expires_on': '2026-12-31', 'expires_at': '2026-12-30T17:00:00.000Z', 'days_left': 144}),
      '到期 2026-12-31（剩 144 天）',
    );
  });

  test('LoginRepairPreview parses selected-device workbench json', () {
    final preview = LoginRepairPreview.fromJson({
      'ok': true,
      'phone': '2094184265',
      'scanned': 3,
      'note': '不会全网开锁',
      'items': [
        {
          'deviceId': 'p9-a',
          'phone': '2094184265',
          'shopName': 'Thai',
          'model': 'P9',
          'machineNo': '1',
          'kind': 'pin_lock',
          'action': 'unlock',
          'defaultSelected': true,
          'label': '输错锁',
        },
      ],
    });
    expect(preview.phone, '2094184265');
    expect(preview.items.single.defaultSelected, true);
    expect(preview.items.single.action, 'unlock');
  });

  test('BillingConfigInfo parses PG config + plan quotes', () {
    final info = BillingConfigInfo.fromJson({
      'ok': true,
      'config': {
        'BILLING_MONTH_MONTHS': '6',
        'BILLING_MONTH_AMOUNT': '600000',
        'BILLING_YEAR_MONTHS': '12',
        'BILLING_YEAR_AMOUNT': '1000000',
        'BILLING_UNIT_DAYS': '30',
      },
      'plans': {
        'month': {'months': 6, 'amount': 600000, 'days': 180},
        'year': {'months': 12, 'amount': 1000000, 'days': 360},
      },
    });
    expect(info.month.months, 6);
    expect(info.month.amount, 600000);
    expect(info.year.days, 360);
  });

  test('AdminIdentity parses server json', () {
    final identity = AdminIdentity.fromJson({
      'userId': 'u_1',
      'phone': '2059725770',
      'displayName': 'Ops',
      'role': 'admin',
      'isSuper': false,
      'permissions': ['reports', 'merchants', 'whatsapp'],
      'testMode': false,
    });
    expect(identity.userId, 'u_1');
    expect(identity.phone, '2059725770');
    expect(identity.displayName, 'Ops');
    expect(identity.role, 'admin');
    expect(identity.isSuper, false);
    expect(identity.permissions, ['reports', 'merchants', 'whatsapp']);
    expect(identity.testMode, false);
  });

  test('compiled admin base URL defaults to localhost', () {
    expect(AppState.compiledBaseUrl, 'http://127.0.0.1:8090');
  });

  test('catalog covers every AdminFeature exactly once', () {
    final ids = adminModules.expand((m) => m.items.map((i) => i.id)).toList();
    expect(ids.toSet(), equals(AdminFeature.values.toSet()));
    expect(ids.length, AdminFeature.values.length);
    expect(
      adminModules.expand((m) => m.items).firstWhere((i) => i.id == AdminFeature.loginRepair).title,
      '修登录',
    );
  });

  test('OpsAlertsInfo parses sheet + mismatch payload', () {
    final info = OpsAlertsInfo.fromJson({
      'ok': true,
      'sheet': {
        'status': 'disconnected',
        'message': '无法连接 Sheet',
        'latencyMs': null,
        'gasPing': false,
        'sources': [],
      },
      'mismatch': {
        'onlineWindowHours': 24,
        'totals': {'activeUsers': 2, 'approvedDevices': 1, 'onlineDevices': 0, 'pendingDevices': 1, 'lockedDevices': 0},
        'companies': [
          {
            'companyId': 'u1',
            'phone': '205111',
            'displayName': 'A',
            'activeUsers': 2,
            'approvedDevices': 1,
            'onlineDevices': 0,
            'pendingDevices': 1,
            'lockedDevices': 0,
            'maxDevicesAllowed': 1,
            'issues': ['用户 2 ≠ 已批准设备 1', '1 台待批准（登录卡住）'],
          },
        ],
      },
      'alerts': [
        {'severity': 'error', 'code': 'sheet_disconnected', 'message': '无法连接 Sheet'},
        {'severity': 'warning', 'code': 'users_devices_mismatch', 'message': '用户 2 ≠ 已批准设备 1'},
      ],
    });
    expect(info.sheet.disconnected, true);
    expect(info.alerts.first.isError, true);
    expect(info.companies.single.issues.length, 2);
    expect(info.totals['pendingDevices'], 1);
  });

  test('WaStatusInfo and WaQrInfo parse CE proxy json', () {
    final status = WaStatusInfo.fromJson({
      'ok': true,
      'enabled': false,
      'sendEnabled': false,
      'gatewayConfigured': true,
      'sender': {'label': '超管', 'phone': '99115753', 'source': 'super'},
      'waReady': true,
      'hasQr': false,
      'lastError': null,
      'reportScheduler': true,
      'reportTimeZone': 'Asia/Vientiane',
      'bridgeOk': true,
    });
    expect(status.waReady, true);
    expect(status.senderPhone, '99115753');
    expect(status.senderIsOperator, false);
    expect(status.enabled, false);
    expect(status.remindDaily, false);
    expect(status.remindMonthly, false);
    expect(status.canLinkOwnWa, false);
    expect(status.operatorWaLinked, false);

    final qr = WaQrInfo.fromJson({
      'ok': true,
      'alreadyLinked': true,
      'mime': null,
      'dataUrl': null,
      'sender': {'label': '超管', 'phone': '99115753'},
    });
    expect(qr.alreadyLinked, true);
    expect(qr.imageBytes, isNull);
  });

  test('WaStatusInfo parses operator WA link flags', () {
    final status = WaStatusInfo.fromJson({
      'sendEnabled': true,
      'sender': {'label': '小王', 'phone': '2090000001', 'source': 'operator'},
      'operatorWaLinked': true,
      'canLinkOwnWa': true,
      'shareLiveBridge': true,
      'waReady': true,
      'hasQr': false,
      'bridgeOk': true,
    });
    expect(status.senderIsOperator, true);
    expect(status.operatorWaLinked, true);
    expect(status.canLinkOwnWa, true);
    expect(status.shareLiveBridge, true);
  });

  test('mergeAdminUpdateReleases keeps p9 and android separate', () {
    final merged = mergeAdminUpdateReleases([
      {
        'channel': 'p9',
        'label': 'P9',
        'driveFileId': 'old-p9',
        'downloadUrl': 'https://example/p9',
      },
      {
        'channel': 'android',
        'label': 'Android',
        'prefix': 'lukice_pos-android-5.0',
        'driveFileId': 'apk-1',
        'downloadUrl': 'https://example/apk',
      },
      {
        'channel': 'linux',
        'label': 'Ubuntu / Linux',
        'driveFileId': 'linux-1',
      },
    ]);
    expect(merged.length, 3);
    expect(merged[0]['channel'], 'p9');
    expect(merged[0]['label'], 'P9');
    expect(merged[0]['driveFileId'], 'old-p9');
    expect(merged[1]['channel'], 'android');
    expect(merged[1]['label'], '安卓（手机）');
    expect(merged[2]['channel'], 'linux');
  });

  test('L10n falls back zh → en → key', () {
    expect(L10n.locales.keys.toList(), ['zh', 'en', 'lo']);
    expect(L10n.t('zh', 'login'), '登录');
    expect(L10n.t('en', 'login'), 'Sign in');
    expect(L10n.t('lo', 'login'), 'ເຂົ້າສູ່ລະບົບ');
    expect(L10n.t('en', 'm.reports'), 'Reports');
    expect(L10n.t('zh', 'updates.androidAll'), '安卓（手机）');
    expect(L10n.t('zh', 'updates.p9'), 'P9');
    expect(L10n.t('zh', 'wa.subExpiry'), '到期提醒');
    expect(L10n.t('en', 'wa.subExpiry'), 'Expiry');
    expect(L10n.t('lo', 'wa.subExpiry'), 'ໝົດອາຍຸ');
    expect(L10n.t('xx', 'login'), '登录');
    expect(L10n.t('fr', 'login'), '登录');
    expect(L10n.materialLocale('lo'), 'en');
  });

  test('mapsToCsv quotes commas', () {
    final csv = mapsToCsv([
      {'a': '1', 'b': 'hello, world'},
    ]);
    expect(csv, contains('"hello, world"'));
    expect(csv.split('\n').first, 'a,b');
  });

  test('mapsToExcelXml writes SpreadsheetML', () {
    final xml = mapsToExcelXml([
      {'shop': 'A & B', 'total': 12.5},
    ]);
    expect(xml, contains('Excel.Sheet'));
    expect(xml, contains('<Data ss:Type="String">shop</Data>'));
    expect(xml, contains('<Data ss:Type="Number">12.5</Data>'));
    expect(xml, contains('A &amp; B'));
  });

  test('L10n action keys exist in zh and en', () {
    expect(L10n.t('zh', 'exportXls'), '导出 Excel');
    expect(L10n.t('en', 'approve'), 'Approve');
    expect(L10n.t('zh', 'pickOperator'), '选择业务员');
    expect(L10n.t('en', 'f.merchantOnboard'), 'Onboarding guide');
    expect(L10n.t('zh', 'wa.sendOffError'), contains('提醒发送'));
    expect(L10n.t('zh', 'wa.shopToggleHint'), contains('新店'));
    expect(L10n.t('en', 'wa.shopToggleHint'), contains('New shops'));
    expect(L10n.t('zh', 'wa.remindDailyHint'), contains('超管'));
    expect(L10n.t('en', 'wa.remindMonthlyHint'), contains('super'));
    expect(L10n.t('zh', 'device.selectAll'), '全选');
    expect(L10n.t('en', 'device.selectAll'), 'Select all');
    expect(L10n.t('lo', 'device.chooseSome'), isNotEmpty);
    expect(L10n.t('zh', 'f.systemManual'), '说明书');
    expect(L10n.t('en', 'f.systemManual'), 'Manual');
    expect(L10n.t('lo', 'f.systemManual'), 'ຄູ່ມື');
    expect(L10n.t('zh', 'f.inventorySell'), '卖出');
    expect(L10n.t('en', 'f.inventoryBuy'), 'Purchase');
    expect(L10n.t('zh', 'f.loginRepair'), '修登录');
    expect(L10n.t('zh', 'repair.submitN'), contains('{n}'));
    expect(L10n.t('en', 'repair.scan'), 'Scan');
    expect(L10n.t('lo', 'repair.empty'), isNotEmpty);
    expect(L10n.t('zh', 'quota.current'), contains('{allowed}'));
    expect(L10n.t('en', 'quota.lookup'), 'Look up');
    expect(L10n.t('lo', 'quota.save'), isNotEmpty);
  });

  test('admin manual has zh/en/lo chapters', () {
    expect(AdminManual.chapters('zh').length, greaterThanOrEqualTo(8));
    expect(AdminManual.chapters('en').map((c) => c.id).toSet(), AdminManual.chapters('zh').map((c) => c.id).toSet());
    expect(AdminManual.chapters('lo').map((c) => c.id).toSet(), AdminManual.chapters('zh').map((c) => c.id).toSet());
    expect(AdminManual.onboard('zh').id, 'merchants');
    expect(AdminManual.chapters('en').first.body, contains('Admin + Server'));
    expect(AdminManual.chapters('zh').firstWhere((c) => c.id == 'menu').body, contains('种子菜单'));
    expect(AdminManual.chapters('zh').firstWhere((c) => c.id == 'billing').body, contains('6 个月'));
    expect(AdminManual.chapters('zh').firstWhere((c) => c.id == 'reports').body, contains('仅超管'));
  });

  test('AdminPrinterProfile json + legacy host round-trip', () {
    final network = AdminPrinterProfile.networkLegacy(name: '厨房', hostPort: '192.168.1.20:9100');
    expect(network.kind, AdminPrinterKind.network);
    expect(network.address, '192.168.1.20');
    expect(network.port, 9100);
    expect(network.hostPort, '192.168.1.20:9100');
    final again = AdminPrinterProfile.fromJson(network.toJson());
    expect(again.id, network.id);
    expect(again.paperWidth, 'mm72');

    final ble = AdminPrinterProfile.fromJson({
      'id': 'ble:AA:BB',
      'name': 'BLE-1',
      'kind': 'ble',
      'address': 'AA:BB',
      'paperWidth': 'mm58',
      'serviceUuid': 's',
      'characteristicUuid': 'c',
    });
    expect(ble.kind, AdminPrinterKind.ble);
    expect(ble.serviceUuid, 's');
    expect(AdminPrinterProfile.fromJson({'kind': 'builtIn', 'id': 'built-in', 'name': 'P9'}).isBuiltIn, true);
  });

  test('adminDeviceOptionLabel prefers machine/model/status', () {
    expect(
      adminDeviceOptionLabel({
        'machine_no': '2',
        'model': 'P9',
        'device_status': 'pending',
        'device_id': 'abcdefghijklmnop',
      }),
      '机2 · P9 · pending · abcdefghij…',
    );
    expect(adminDeviceOptionLabel({'device_id': 'only-id'}), 'only-id');
    expect(
      adminDeviceOptionLabel({
        'machine_no': '1',
        'model': 'P9',
        'device_status': 'approved',
        'lock_status': 'locked',
        'fail_count': 5,
        'device_id': 'abcdefghijklmnop',
      }),
      '机1 · P9 · 输错锁×5 · approved · abcdefghij…',
    );
    expect(
      adminDeviceOptionLabel({
        'machine_no': '1',
        'display_name': '分店A',
        'device_id': 'abcdefghijklmnop',
      }, showAccount: true),
      '机1 · 分店A · abcdefghij…',
    );
  });

  test('MerchantQuotaInfo parses lookup json', () {
    final info = MerchantQuotaInfo.fromJson({
      'ok': true,
      'user': {
        'id': 'u1',
        'phone': '2094184265',
        'displayName': 'Luckie Tour',
        'role': 'pos_admin',
        'ownerUserId': '',
      },
      'owner': {
        'id': 'u1',
        'phone': '2094184265',
        'displayName': 'Luckie Tour',
      },
      'maxExtraDevices': 5,
      'maxDevicesAllowed': 6,
      'approvedCount': 1,
      'remaining': 5,
      'devices': [
        {'deviceId': 'abc', 'model': 'P9', 'machineNo': '3', 'status': 'approved', 'primary': true},
      ],
      'maxExtraStaff': 2,
      'maxStaffAllowed': 2,
      'staffCount': 1,
      'staffRemaining': 1,
      'staff': [
        {'id': 's1', 'phone': '2091110000', 'displayName': 'Cashier', 'jobTitle': '收银', 'status': 'active'},
      ],
    });
    expect(info.displayName, 'Luckie Tour');
    expect(info.maxDevicesAllowed, 6);
    expect(info.approvedCount, 1);
    expect(info.remaining, 5);
    expect(info.isStaff, isFalse);
    expect(info.devices, hasLength(1));
    expect(info.maxExtraStaff, 2);
    expect(info.maxStaffAllowed, 2);
    expect(info.staffCount, 1);
    expect(info.staffRemaining, 1);
    expect(info.quotaOwnerPhone, '2094184265');
    expect(info.staff, hasLength(1));
  });

  test('MerchantQuotaInfo staff lookup resolves owner phone', () {
    final info = MerchantQuotaInfo.fromJson({
      'user': {
        'id': 's1',
        'phone': '2091110000',
        'displayName': 'Cashier',
        'role': 'pos_staff',
        'ownerUserId': 'u1',
      },
      'owner': {'id': 'u1', 'phone': '2094184265', 'displayName': 'Luckie Tour'},
      'maxExtraDevices': 0,
      'maxDevicesAllowed': 1,
      'approvedCount': 0,
      'remaining': 1,
      'maxExtraStaff': 3,
      'maxStaffAllowed': 3,
      'staffCount': 2,
      'staffRemaining': 1,
      'staff': const [],
    });
    expect(info.isStaff, isTrue);
    expect(info.quotaOwnerPhone, '2094184265');
    expect(info.shopDisplayName, 'Luckie Tour');
    expect(info.maxStaffAllowed, 3);
  });

  test('dedupeDevicesForAdmin hides lock ghost and keeps one hardware id', () {
    final out = dedupeDevicesForAdmin([
      {
        'id': 'lock',
        'device_id': 'e350',
        'user_id': null,
        'phone': '2023392228',
        'device_status': null,
        'lock_status': 'open',
      },
      {
        'id': 'pos',
        'device_id': 'e350',
        'user_id': 'thai',
        'phone': '2023392228',
        'device_status': 'approved',
        'last_validated_at': '2026-08-09',
      },
      {
        'id': 'revoked-orphan',
        'device_id': 'old-hash',
        'user_id': '',
        'phone': '2094184265',
        'device_status': 'revoked',
      },
    ]);
    expect(out, hasLength(1));
    expect(out.single['id'], 'pos');
  });

  test('cashbook books are super-only; staff keep sell/buy', () {
    final superIds = modulesFor(true, const []).expand((m) => m.items.map((i) => i.id)).toSet();
    expect(superIds, containsAll([AdminFeature.cashbookSummary, AdminFeature.cashbookList, AdminFeature.inventorySell, AdminFeature.inventoryBuy]));
    final staff = modulesFor(false, const ['cashbook']).firstWhere((m) => m.id == 'cashbook');
    final ids = staff.items.map((i) => i.id).toSet();
    expect(ids, isNot(contains(AdminFeature.cashbookSummary)));
    expect(ids, isNot(contains(AdminFeature.cashbookList)));
    expect(ids, contains(AdminFeature.inventorySell));
    expect(ids, contains(AdminFeature.inventoryBuy));
    expect(ids, contains(AdminFeature.inventoryList));
  });

  test('formatAdminOpSlip includes title and fields', () {
    final slip = formatAdminOpSlip(
      title: '商户充值',
      fields: {'电话': '2094184265', '金额': '600000'},
      extraLines: ['机1'],
    );
    expect(slip, contains('Lukice Admin 5.0'));
    expect(slip, contains('商户充值'));
    expect(slip, contains('电话: 2094184265'));
    expect(slip, contains('金额: 600000'));
    expect(slip, contains('机1'));
    expect(slip, contains('--------'));
  });

  test('grantable keys match module ids except operators', () {
    final moduleIds = adminModules.map((m) => m.id).toSet();
    expect(moduleIds, containsAll(grantablePermissionKeys));
    expect(moduleIds, contains('operators'));
    expect(grantablePermissionKeys, isNot(contains('operators')));
    expect(grantablePermissionKeys, contains('whatsapp'));
  });

  testWidgets('RefreshIndicator + loading placeholder does not assert', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RefreshIndicator(
            onRefresh: () async {},
            child: RefreshableAsync.loading(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('RefreshIndicator + error placeholder stays scrollable', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RefreshIndicator(
            onRefresh: () async {},
            child: RefreshableAsync.error('boom', onRetry: () => retried = true),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('boom'), findsOneWidget);
    await tester.tap(find.text('重试'));
    expect(retried, isTrue);
  });

  test('normalizeShopJobTitle maps aliases', () {
    expect(normalizeShopJobTitle('会计'), '会计');
    expect(normalizeShopJobTitle('accountant'), '会计');
    expect(normalizeShopJobTitle('收银员'), '销售');
    expect(normalizeShopJobTitle('staff'), '员工');
    expect(normalizeShopJobTitle(''), '销售');
    expect(jobTitleField().options, kShopJobTitles);
  });

  test('shop quota lines show allowed / allocated / remaining', () {
    expect(
      shopQuotaLine(label: '设备', allowed: 3, used: 1, remaining: 2),
      '设备 3（已分批 1 / 未分配 2）',
    );
    expect(
      shopDeviceQuotaLine({
        'max_devices_allowed': 3,
        'devices_used': 1,
        'devices_remaining': 2,
      }),
      '设备 3（已分批 1 / 未分配 2）',
    );
    expect(
      shopStaffQuotaLine({
        'max_staff_allowed': 2,
        'staff_used': 0,
        'staff_remaining': 2,
      }),
      '员工 2（已分批 0 / 未分配 2）',
    );
  });
}
