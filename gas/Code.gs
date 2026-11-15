/**
 * 5.0 隔离：
 *   管理端 + Server(PG) = 可运行（/ops/*，不直连 Sheet）
 *   商户 App + Sheet + 本文件 doPost(token) = 可运行（不打 Server）
 *   Server 只经 serverSecret → Server50.gs 写 Sheet；ingest 只读。
 * 管理功能（开户/批准/充值/发报）不得出现在 routeAction_。
 */
const CONFIG = Object.freeze({
  USERS_SHEET: 'Users',
  DEVICES_SHEET: 'Devices',
  LEGACY_USERS_DEVICES_SHEET: 'UsersDevices',
  MENU_SHEET: 'Menu',
  USER_MENU_SHEET: '_UserMenu',
  USER_MENU_PREFERENCES_SHEET: '_UserMenu',
  USER_MENU_STATS_SHEET: '_UserMenu',
  VIP_USERS_SHEET: 'VipUsers',
  POS_AUDIT_SHEET: '_PosAudit',
  LEDGER_SHEET: 'Ledger',
  SALES_LEDGER_SHEET: 'Ledger',
  EXPENSE_LEDGER_SHEET: 'Ledger',
  FX_EXCHANGE_LEDGER_SHEET: 'Ledger',
  SESSIONS_SHEET: '_Sessions',
  ADMIN_CONFIG_SHEET: 'AdminConfig',
  APPROVAL_MARKER: '***', // Devices.approvalMarker 批准 & Devices.unlockMarker 解锁
  HASH_ROUNDS: 5000,
  // Bump when Menu/getMenu contract changes — check via action=health
  CODE_REVISION: '2026-08-19-5.0-ledger-lock',
  /** 5.0 独立新表（无脚本属性时回退，避免再绑 4.0 现网表） */
  DEFAULT_SPREADSHEET_ID: '1RG6kucN03ackBblT-rlyz3FF2S6AmoGh3VRYWFYXCGc',
  LIVE_40_SPREADSHEET_ID: '1WCWwDtUL2ml2wHSadTnTZocWWR3mJirs90eF5MgJCc0',
  LIVE_20_SPREADSHEET_ID: '1TZz4sPpfahE2Y84aw8OsTKWM4_YWS1u3EDLpTnf0KmY',
  DEVICE_AUTH_LOCKS_SHEET: 'Devices',
  AUDIT_LOG_SHEET: 'AuditLog',
  // Failed login attempts before device lock (P9 and non-P9 alike)
  DEVICE_AUTH_FAIL_LIMIT: 3,
  DEFAULT_P9_DEVICE_ALLOWLIST: '',
  // Auth / API soft limits (CacheService; protects Apps Script quotas)
  AUTH_FAIL_LIMIT: 8,
  AUTH_LOCK_SECONDS: 900,
  AUTH_TRY_LIMIT: 20,
  AUTH_TRY_WINDOW_SECONDS: 900,
  API_GLOBAL_PER_MINUTE: 180,
  API_DEVICE_PER_MINUTE: 60,
  API_AUTH_PER_MINUTE: 30,
  // 3.0 测试内置超管：固定凭据可在任意设备直接登录，不走设备批准/锁定。
  // 上线前必须重新评估或关闭此开关。
  ENABLE_BUILT_IN_TEST_SUPER_ADMIN: false,
  // 默认超级管理员（写入 AdminConfig；小票商户名/电话自动取其 displayName + phone）
  DEFAULT_SUPER_ADMIN_PHONE: '99115753',
  DEFAULT_SUPER_ADMIN_PASSWORD: 'admin23',
  DEFAULT_SUPER_ADMIN_DISPLAY_NAME: 'Super Admin',
  /**
   * 系统默认店管（Users.role=admin，空菜单前缀=全菜单含 General）。
   * 登录可用本地号或国际号（+85620… / +852…），见 phonesMatch_。
   * setup / ensureDefaultShopAdmins_() 会自动写入 Users（缺号则新建）。
   * 不含超级管理员 99115753（超管在 AdminConfig，不在此列）。
   */
  DEFAULT_SHOP_ADMIN_PASSWORD: 'Aa123456',
  DEFAULT_SHOP_ADMINS: Object.freeze([
    { phone: '2059725770', displayName: 'Saysana', posMode: 'retail' }, // +856 20 5972 5770
    { phone: '2094184265', displayName: 'Luckie Tour', posMode: 'retail' }, // +856 20 9418 4265
    { phone: '85261037083', displayName: 'Admin 85261037083', posMode: 'retail' }, // +852 6103 7083
  ]),
  /** @deprecated 用 DEFAULT_SHOP_ADMINS；保留给 isDefaultShopAdminPhone_ 比对 */
  DEFAULT_SHOP_ADMIN_PHONES: Object.freeze([
    '2059725770',
    '2094184265',
    '85261037083',
  ]),
  // 新建/同步时空前缀；含超管号（若误写入 Users）+ 默认店管
  FULL_MENU_PHONES: Object.freeze([
    '99115753',
    '2059725770',
    '2094184265',
    '85261037083',
  ]),
  DEFAULT_MERCHANT_MENU_PREFIXES: 'd',
});

const ADMIN_CONFIG_HEADERS = ['key', 'value', 'description', 'updatedAt'];
const USER_MENU_HEADERS = ['userId', 'groupId', 'selected', 'salesQuantity', 'updatedAt'];
const USER_MENU_PREFERENCES_HEADERS = USER_MENU_HEADERS;
const USER_MENU_STATS_HEADERS = USER_MENU_HEADERS;
const VIP_USERS_HEADERS = ['id', 'code', 'name', 'discountPercent', 'status', 'createdAt', 'updatedAt'];
const POS_AUDIT_HEADERS = ['id', 'ts', 'action', 'code', 'result', 'userId', 'deviceId', 'phone', 'detail'];
const DEVICE_AUTH_LOCKS_HEADERS = [
  'deviceId',
  'installId',
  'platform',
  'manufacturer',
  'model',
  'operatingSystem',
  'appVersion',
  'failCount',
  'lastPhone',
  'status',
  'nonP9',
  'unlockRequest',
  'unlockRequestedAt',
  'unlockMarker',
  'lockedAt',
  'createdAt',
  'updatedAt',
];

const USERS_HEADERS = [
  'id',
  'phone',
  'displayName',
  'role',
  'passwordSalt',
  'passwordHash',
  'userStatus',
  'allowedMenuPrefixes',
  'posMode',
  'createdAt',
  'updatedAt',
  'maxExtraDevices',
  'maxExtraStaff',
  'ownerUserId',
  'jobTitle',
  'uiLocale',
  'pendingTrialDays',
];

const DEVICES_HEADERS = [
  'id',
  'userId',
  'phone',
  'deviceId',
  'registrationId',
  'platform',
  'manufacturer',
  'model',
  'operatingSystem',
  'appVersion',
  'p9Match',
  'approvalMarker',
  'deviceStatus',
  'lastValidatedAt',
  'createdAt',
  'updatedAt',
  'ownerUserId',
  'machineNo',
  'isPrimaryDevice',
  'installId',
  'machineRole',
  'failCount',
  'lastPhone',
  'lockStatus',
  'nonP9',
  'unlockRequest',
  'unlockRequestedAt',
  'unlockMarker',
  'lockedAt',
  'planStatus',
  'expiresAt',
  'lastRechargeAt',
  'lastRechargeAmount',
  'totalPaid',
  'billingNotes',
  'machineLabel',
];
/**
 * Flat Menu sheet (one product per row) — easy manual edits:
 * A group(大类) | B category(二级) | C name | D price | E code(编号,可选)
 * Empty code → normalizeMenuSheet() / getMenu auto-assigns a1000001 style ids.
 */
const MENU_HEADERS = [
  'group',
  'category',
  'name',
  'price',
  'code',
  'note',
  'imageUrl',
  'sortOrder',
  'active',
  'deleted',
  'groupCode',
  'categoryCode',
  'version',
  'updatedAt',
  // Settlement (3.0) — empty = no settlement required
  'requiresSettlement',
  'supplierName',
  'supplierCost',
];

/** Default L1 letters for known group names (first migration). New groups get next letter. */
const MENU_DEFAULT_GROUP_LETTERS = {
  general: 'a',
  accommodation: 'b',
  'tourism & tickets': 'c',
  '旅游票务': 'c',
  'full day tours': 'c',
  'half day tours': 'c',
  '全日游': 'c',
  '半日游': 'c',
  activities: 'c',
  bus: 'c',
  'balloon & paragliding': 'c',
  buggy: 'c',
  'shuttle & transport': 'c',
  laundry: 'g',
  train: 'i',
  beverages: 'j',
  drinks: 'j',
  'food & beverage': 'j',
  '餐饮': 'j',
  chinese: 'j',
  '中餐': 'j',
  sichuan: 'j',
  'sichuan / 川菜': 'j',
  '川菜': 'j',
  thai: 'j',
  'thai food': 'j',
  '泰国菜': 'j',
  '泰菜': 'j',
  lao: 'j',
  'lao food': 'j',
  '老挝菜': 'j',
  '老撾菜': 'j',
  french: 'j',
  'french food': 'j',
  '法国菜': 'j',
  '法餐': 'j',
  bbq: 'j',
  barbecue: 'j',
  '烧烤': 'j',
  massage: 'p',
  'massage & spa': 'p',
  '按摩': 'p',
};

/**
 * 一张流水账 Ledger（对照店内日记账）：
 * kind 标识 | date | title(รายการขาย) | income(รายได้) | expense(ค่าใช้จ่าย)
 * | recipient(ผู้รับโดย) | note | usd/thb/cny/hkd/usdt
 * 右侧为收银/结算技术列。结算义务/批次/明细不再单独开表。
 */
const LEDGER_HEADERS = [
  'kind',
  'date',
  'title',
  'income',
  'expense',
  'recipient',
  'note',
  'usd',
  'thb',
  'cny',
  'hkd',
  'usdt',
  'id',
  'deviceId',
  'userId',
  'machineNo',
  'isTest',
  'createdBy',
  'createdAt',
  'uploadedAt',
  'updatedAt',
  'paymentMethod',
  'status',
  'eventType',
  'originalSaleId',
  'localId',
  'orderNo',
  'itemsJson',
  'quantity',
  'subtotal',
  'discountType',
  'discountValue',
  'discount',
  'total',
  'receivedAmount',
  'changeAmount',
  'vipUserId',
  'vipNumber',
  'reason',
  'type',
  'category',
  'amount',
  'source',
  'sourceId',
  'supplierName',
  'saleId',
  'saleItemId',
  'productId',
  'productName',
  'qty',
  'soldAt',
  'defaultCost',
  'settledQty',
  'settleDate',
  'totalAmount',
  'expenseId',
  'batchId',
  'obligationId',
  'settleQty',
  'settleUnitPrice',
  'settleAmount',
  'originalExchangeId',
  'businessDate',
  'fromCurrency',
  'fromAmount',
  'toCurrency',
  'toAmount',
  'fromRateToLak',
  'toRateToLak',
  'rateSource',
];
const SALES_LEDGER_HEADERS = LEDGER_HEADERS;
const EXPENSE_LEDGER_HEADERS = LEDGER_HEADERS;
const FX_EXCHANGE_LEDGER_HEADERS = LEDGER_HEADERS;
const SESSION_HEADERS = [
  'tokenHash',
  'userId',
  'deviceId',
  'expiresAt',
  'createdAt',
  'lastValidatedAt',
  'revokedAt',
];

function doGet() {
  var setup = { ok: false };
  try {
    rememberSpreadsheetId_(CONFIG.DEFAULT_SPREADSHEET_ID);
    if (typeof getServerSharedSecret_ === 'function') {
      getServerSharedSecret_();
    }
    var ss = SpreadsheetApp.openById(CONFIG.DEFAULT_SPREADSHEET_ID);
    setup = {
      ok: true,
      spreadsheetId: ss.getId(),
      spreadsheetUrl: ss.getUrl(),
    };
  } catch (error) {
    setup = {
      ok: false,
      error: error && error.message ? error.message : String(error),
      spreadsheetId: CONFIG.DEFAULT_SPREADSHEET_ID,
      spreadsheetUrl:
        'https://docs.google.com/spreadsheets/d/' + CONFIG.DEFAULT_SPREADSHEET_ID + '/edit',
    };
  }
  var html =
    '<!DOCTYPE html><html><head><meta charset="utf-8"><title>Lukice POS 5.0</title></head><body style="font-family:sans-serif;padding:24px;max-width:640px">' +
    '<h2>Lukice POS 5.0 授权</h2>' +
    (setup.ok
      ? '<p style="color:green;font-weight:bold">已允许并绑定成功。</p>'
      : '<p style="color:#b00;font-weight:bold">失败：' +
        String(setup.error || 'unknown').replace(/</g, '&lt;') +
        '</p>') +
    '<p>Spreadsheet：<a href="' +
    (setup.spreadsheetUrl || '') +
    '" target="_blank">' +
    (setup.spreadsheetId || '') +
    '</a></p>' +
    '<p>codeRevision：' +
    String(CONFIG.CODE_REVISION || '') +
    '</p>' +
    '<p>可以关闭此页。表格菜单：Lukice POS → 解锁设备登录…</p>' +
    '</body></html>';
  return HtmlService.createHtmlOutput(html).setTitle('Lukice POS 5.0');
}

/**
 * Run in Apps Script editor (not deploy) to verify THIS project has flat-menu code + can read Menu.
 * View → Logs after running.
 */
function debugMenuDeployCheck() {
  const result = {
    codeRevision: CONFIG.CODE_REVISION,
    spreadsheetId: getSpreadsheet_().getId(),
    spreadsheetUrl: getSpreadsheet_().getUrl(),
    menuSheetName: CONFIG.MENU_SHEET,
    isLegacyMenu: isLegacyMenuSheet_(),
  };
  try {
    const catalog = normalizeMenuSheet_({ bumpVersion: false, writeBack: false });
    result.groups = catalog.groups.length;
    result.categories = catalog.categories.length;
    result.products = catalog.products.length;
    result.sampleProducts = catalog.products.slice(0, 3).map(p => ({ id: p.id, name: p.name }));
    result.ok = true;
  } catch (error) {
    result.ok = false;
    result.error = error && error.message ? error.message : String(error);
  }
  Logger.log(JSON.stringify(result, null, 2));
  return result;
}

function doPost(event) {
  let payload = {};
  try {
    payload = JSON.parse(event.postData.contents || '{}');
    // 5.0 server bridge: any payload carrying serverSecret is a trusted
    // server->GAS call, routed through the secret-gated server router.
    if (payload && payload.serverSecret) {
      const serverData = routeServerAction_(payload);
      return jsonResponse_({ ok: true, data: serverData });
    }
    const data = routeAction_(payload);
    return jsonResponse_({ ok: true, data });
  } catch (error) {
    maybePosAudit_(payload, error);
    return jsonResponse_({
      ok: false,
      error: error && error.message ? error.message : String(error),
    });
  }
}

function maybePosAudit_(payload, error) {
  try {
    var msg = error && error.message ? String(error.message) : String(error || '');
    if (!msg || msg === '01006') return;
    if (msg.indexOf('每机每小时最多') >= 0) return;
    var action = payload && payload.action ? String(payload.action) : '';
    if (!action || action === 'health' || action === 'reportClientError') return;
    var device = (payload && payload.device) || {};
    var detailBits = [
      msg.slice(0, 80),
      device.manufacturer || '',
      device.model || '',
      device.appVersion || payload.appVersion || '',
      payload && payload.currentVersionCode ? 'vc=' + String(payload.currentVersionCode) : '',
    ]
      .filter(Boolean)
      .join(' | ');
    appendPosAudit_({
      action: action,
      code: msg.slice(0, 32),
      result: 'fail',
      userId: String((payload && (payload.userId || payload.user_id)) || ''),
      deviceId: String((payload && (payload.deviceId || payload.device_id || device.id)) || ''),
      phone: String((payload && payload.phone) || ''),
      detail: detailBits.slice(0, 240),
    });
  } catch (e) {}
}

/** 客户端本地失败（SHA / 安装 / 00124 等未打到 doPost 的）写入 _PosAudit。 */
function reportClientError_(payload) {
  var code = String((payload && (payload.code || payload.errorCode)) || '')
    .trim()
    .slice(0, 32);
  if (!code) throw new Error('code required');
  var device = (payload && payload.device) || {};
  var detail = JSON.stringify({
    msg: String((payload && (payload.detail || payload.message)) || '').slice(0, 180),
    kind: String((payload && (payload.kind || payload.actionHint)) || 'clientError').slice(0, 48),
    manufacturer: device.manufacturer || '',
    model: device.model || '',
    platform: device.platform || '',
    os: device.operatingSystem || '',
    appVersion: device.appVersion || (payload && payload.appVersion) || '',
    versionCode: String((payload && (payload.versionCode || payload.currentVersionCode)) || ''),
  }).slice(0, 240);
  appendPosAudit_({
    action: String((payload && (payload.kind || payload.actionHint)) || 'clientError'),
    code: code,
    result: 'fail',
    userId: String((payload && (payload.userId || payload.user_id)) || ''),
    deviceId: String((payload && (payload.deviceId || payload.device_id || device.id)) || ''),
    phone: String((payload && payload.phone) || ''),
    detail: detail,
  });
  return { ok: true };
}

function ensurePosAuditSheet_() {
  var sheet = ensureSheet_(getSpreadsheet_(), CONFIG.POS_AUDIT_SHEET, POS_AUDIT_HEADERS);
  try {
    sheet.hideSheet();
  } catch (e) {}
  return sheet;
}

function ensureUserMenuSheet_() {
  var ss = getSpreadsheet_();
  var sheet = ensureSheet_(ss, CONFIG.USER_MENU_SHEET, USER_MENU_HEADERS);
  try {
    sheet.hideSheet();
  } catch (e) {}
  migrateLegacyUserMenuSheets_(ss);
  return sheet;
}

function migrateLegacyUserMenuSheets_(ss) {
  var destName = CONFIG.USER_MENU_SHEET;
  var prefName = '_UserMenuPreferences';
  var statsName = '_UserMenuStats';
  if (destName === prefName) return;
  var dest = ss.getSheetByName(destName);
  if (!dest) return;
  var pref = ss.getSheetByName(prefName);
  var stats = ss.getSheetByName(statsName);
  if (!pref && !stats) return;
  var byKey = {};
  readRecords_(destName).forEach(function (row) {
    if (!row || !row.userId || !row.groupId) return;
    byKey[String(row.userId) + '\0' + String(row.groupId)] = row;
  });
  function mergeRow(src, fields) {
    if (!src || !src.userId || !src.groupId) return;
    var key = String(src.userId) + '\0' + String(src.groupId);
    var existing = byKey[key];
    if (existing && existing._row) {
      var patch = { updatedAt: nowIso_() };
      if (fields.selected && src.selected != null && String(src.selected) !== '') patch.selected = src.selected;
      if (fields.qty && src.salesQuantity != null && String(src.salesQuantity) !== '') {
        patch.salesQuantity = numberValue_(src.salesQuantity, 0);
      }
      updateRecord_(destName, existing._row, patch);
      byKey[key] = Object.assign({}, existing, patch);
      return;
    }
    var row = {
      userId: src.userId,
      groupId: src.groupId,
      selected: fields.selected ? src.selected : false,
      salesQuantity: fields.qty ? numberValue_(src.salesQuantity, 0) : 0,
      updatedAt: src.updatedAt || nowIso_(),
    };
    appendRecord_(destName, row);
    byKey[key] = row;
  }
  if (pref) readRecords_(prefName).forEach(function (r) { mergeRow(r, { selected: true }); });
  if (stats) readRecords_(statsName).forEach(function (r) { mergeRow(r, { qty: true }); });
}

var POS_AUDIT_KEEP_DAYS = 14;
var POS_AUDIT_MAX_ROWS = 2000;

function purgePosAuditOld_() {
  var sheet = ensurePosAuditSheet_();
  var last = sheet.getLastRow();
  if (last < 2) return { deleted: 0 };
  var cutoff = new Date(Date.now() - POS_AUDIT_KEEP_DAYS * 86400000).toISOString();
  var values = sheet.getRange(2, 2, last - 1, 1).getValues();
  var drop = 0;
  for (var i = 0; i < values.length; i++) {
    var ts = String(values[i][0] || '').trim();
    if (!ts || ts < cutoff) drop += 1;
    else break;
  }
  var over = last - 1 - POS_AUDIT_MAX_ROWS;
  if (over > 0) drop = Math.max(drop, over);
  if (drop > 0) {
    sheet.deleteRows(2, drop);
  }
  return { deleted: drop };
}

function cleanupPosAuditDaily() {
  return purgePosAuditOld_();
}

function appendPosAudit_(row) {
  var sheet = ensurePosAuditSheet_();
  var last = sheet.getLastRow();
  if (last > 500) {
    try {
      purgePosAuditOld_();
    } catch (e) {}
  }
  sheet.appendRow([
    Utilities.getUuid(),
    nowIso_(),
    String((row && row.action) || ''),
    String((row && row.code) || ''),
    String((row && row.result) || 'fail'),
    String((row && row.userId) || ''),
    String((row && row.deviceId) || ''),
    String((row && row.phone) || ''),
    String((row && row.detail) || ''),
  ]);
}

function routeAction_(payload) {
  assertApiRateLimit_(payload);
  switch (payload.action) {
    case 'authenticate':
      return authenticate_(payload);
    case 'checkRegistration':
      return checkRegistration_(payload);
    case 'validateSession':
      return validateSession_(payload);
    case 'setUiLocale':
      return setUiLocale_(payload);
    case 'checkDeviceAuthLock':
      return checkDeviceAuthLock_(payload);
    case 'requestDeviceUnlock':
      return requestDeviceUnlock_(payload);
    case 'signOut':
      return signOut_(payload);
    case 'changePassword':
      return changePassword_(payload);
    case 'addUser':
    case 'listUsers':
    case 'updateUserStatus':
    case 'approveDevice':
    case 'revokeDevice':
    case 'lockDevice':
    case 'listDevices':
      throw new Error('01006');
    case 'getMenu':
      return getMenu_(payload);
    case 'saveMenuPreferences':
      return saveMenuPreferences_(payload);
    case 'listCompanyMembers':
      return listCompanyMembers_(payload);
    case 'resolveVip':
    case 'listVips':
    case 'updateVip':
      throw new Error('01006');
    case 'uploadSale':
      return uploadSale_(payload);
    case 'uploadSalesBatch':
      return uploadSalesBatch_(payload);
    case 'uploadExpense':
      return uploadExpense_(payload);
    case 'uploadExpensesBatch':
      return uploadExpensesBatch_(payload);
    case 'uploadFxExchange':
      return uploadFxExchange_(payload);
    case 'listOpenSettlements':
      requireSettlementModule_();
      return listOpenSettlements_(payload);
    case 'uploadSettlement':
      requireSettlementModule_();
      return uploadSettlement_(payload);
    case 'getReport':
      return getReport_(payload);
    case 'downloadCompanyReport':
      return downloadCompanyReport_(payload);
    case 'fixCanonicalAccounts40':
    case 'previewDailyWa40':
      throw new Error('01006');
    case 'getAppUpdate':
      return getAppUpdate_(payload);
    case 'reportClientError':
      return reportClientError_(payload);
    case 'syncProductImages':
    case 'exportMenuSeed':
    case 'syncAdminServicesMenu':
    case 'syncThaiMenu':
    case 'syncSichuanMenu':
    case 'syncBeveragesMenu':
    case 'syncAllMenuFromSeed':
    case 'listBillingMerchants':
    case 'rechargeMerchant':
    case 'merchantOps':
    case 'repair50Login':
      throw new Error('01006');
    case 'getFxRates':
      if (typeof getFxRates_ !== 'function') {
        throw new Error('换汇模块未安装：请把 FxRates.gs 推送到本 Apps Script 项目并重新部署。');
      }
      return getFxRates_(payload);
    case 'health':
      return {
        status: 'ok',
        service: 'Lukice POS Apps Script',
        codeRevision: CONFIG.CODE_REVISION,
        menuFormat: 'flat',
        billing: true,
        settlement: typeof listOpenSettlements_ === 'function',
        fxRates: typeof getFxRates_ === 'function',
        serverTime: nowIso_(),
      };
    default:
      throw new Error('00006');
  }
}

function requireSettlementModule_() {
  if (typeof listOpenSettlements_ !== 'function' || typeof uploadSettlement_ !== 'function') {
    throw new Error('结算模块未安装：请把 Settlement.gs 粘贴进本 Apps Script 项目并重新部署。');
  }
}

/**
 * One-shot setup for 5.0: sheets, backup, retire legacy tabs, daily layout.
 */
function setupAllOnce() {
  return setupLukicePos();
}

function setupLukicePos() {
  const spreadsheet = getSpreadsheet_();
  ensureSheet_(spreadsheet, CONFIG.USERS_SHEET, USERS_HEADERS);
  ensureSheet_(spreadsheet, CONFIG.DEVICES_SHEET, DEVICES_HEADERS);
  migrateLegacyUsersDevices_(spreadsheet);
  ensureSheet_(spreadsheet, CONFIG.MENU_SHEET, MENU_HEADERS);
  ensurePosAuditSheet_();
  ensureLedgerSheet_(spreadsheet);
  const settlementReady = typeof ensureLedgerSheet_ === 'function';
  const sessionsSheet = ensureSheet_(spreadsheet, CONFIG.SESSIONS_SHEET, SESSION_HEADERS);
  sessionsSheet.hideSheet();
  ensureUserMenuSheet_();
  const adminConfigSheet = ensureSheet_(spreadsheet, CONFIG.ADMIN_CONFIG_SHEET, ADMIN_CONFIG_HEADERS);
  adminConfigSheet.hideSheet();
  migrateDeviceLocksIntoDevices_(spreadsheet);
  initializeSuperAdmin_();
  initializeAdminDefaults_();
  ensureBillingSheets_();
  protectAdminConfig_(adminConfigSheet);
  ensureMaintenanceTriggers_(spreadsheet);
  ensureSpreadsheetUiTriggers_(spreadsheet);
  var backup = { ok: false, skipped: true, reason: 'Backup.gs not installed' };
  if (typeof ensureAutomaticBackup === 'function') {
    try {
      backup = ensureAutomaticBackup({ runNow: false });
    } catch (backupError) {
      // Never block POS/settlement/WA setup on backup Drive failures.
      backup = {
        ok: false,
        error: String(backupError),
        message: '备份失败已跳过：' + backupError,
      };
    }
  }

  // 5.0 WA 目标在 PG；Sheet 不再建 _WhatsAppTargets。
  let whatsapp = { ok: true, skipped: true, reason: 'wa_targets live in PG' };
  if (typeof removeWhatsAppTriggers_ === 'function') {
    try {
      removeWhatsAppTriggers_();
      whatsapp = { ok: true, midnightTriggers: 'removed (5.0 Server sends reports)' };
    } catch (waError) {
      whatsapp = { ok: false, error: String(waError) };
    }
  }

  let finance = {
    ok: true,
    skipped: true,
    reason: '5.0: Finance/DailyReport/MonthlyReport/PosReports deleted; admin reads PG',
  };

  let fxRates = { ok: false, skipped: true, reason: 'FxRates.gs not installed' };
  if (typeof ensureFxRatesSheet_ === 'function') {
    try {
      fxRates = ensureFxRatesSheet_();
    } catch (fxError) {
      fxRates = { ok: false, error: String(fxError) };
    }
  }

  // 5.0: menu SoT is PG → admin push Sheet. Do not seed from MenuSeed.gs.
  let menuSeed = {
    ok: true,
    skipped: true,
    reason: '5.0 menu SoT is PG; push via admin (MenuSeed disabled)',
  };

  // 5.0: do not install Drive→Menu 30-min trigger. Remove leftover if present.
  let menuImages = { ok: false, skipped: true, reason: 'MenuImages.gs not installed' };
  if (typeof removeProductImageSyncTrigger_ === 'function') {
    try {
      removeProductImageSyncTrigger_();
      if (typeof ensureProductImageAdminConfig_ === 'function') {
        ensureProductImageAdminConfig_();
      }
      menuImages = {
        ok: true,
        note: 'Drive auto-sync trigger removed; images via admin upload → PG → push Sheet',
      };
    } catch (imgError) {
      menuImages = { ok: false, error: String(imgError) };
    }
  }

  // Drop obsolete WA / image / P9 hourly / empty onOpen triggers from older setups.
  let legacyTriggers = { ok: false, skipped: true };
  if (typeof cleanupLegacyTriggers_ === 'function') {
    try {
      legacyTriggers = cleanupLegacyTriggers_();
    } catch (legacyError) {
      legacyTriggers = { ok: false, error: String(legacyError) };
    }
  }

  // 5.0: drop legacy aggregate tabs before applying daily visible layout.
  const retired =
    typeof retireLegacySheetsForV4_ === 'function'
      ? retireLegacySheetsForV4_()
      : { ok: false, skipped: true, reason: 'SheetOps.gs not installed' };

  const sheetUx =
    typeof organizeSheetsForDailyUse_ === 'function'
      ? organizeSheetsForDailyUse_()
      : { ok: false, skipped: true, reason: 'SheetOps.gs not installed' };

  const result = {
    ok: true,
    spreadsheetId: spreadsheet.getId(),
    spreadsheetUrl: spreadsheet.getUrl(),
    backup,
    settlement: settlementReady
      ? { ok: true }
      : { ok: false, skipped: true, reason: 'Settlement.gs not installed' },
    finance,
    whatsapp,
    fxRates,
    menuSeed,
    menuImages,
    legacyTriggers,
    retired,
    sheetUx,
    message: settlementReady
      ? '初始化完成。流水已合并为 Ledger（kind=sale/expense/settlement）。日报由 Server 发。'
      : '初始化完成（未含 Ledger）。请确认 Code.gs 已含 ensureLedgerSheet_ 后再运行 setupLukicePos()。',
  };
  Logger.log(JSON.stringify(result, null, 2));
  try {
    SpreadsheetApp.getUi().alert(result.message);
  } catch (e) {
    // Editor run without UI is fine.
  }
  return result;
}

function migrateLegacyUsersDevices_(spreadsheet) {
  const legacySheet = spreadsheet.getSheetByName(CONFIG.LEGACY_USERS_DEVICES_SHEET);
  if (!legacySheet || legacySheet.getLastRow() < 2) {
    return;
  }

  const records = readRecords_(CONFIG.LEGACY_USERS_DEVICES_SHEET);
  records
    .filter(record => record.recordType === 'USER')
    .forEach(record => {
      if (!findUserById_(record.id)) {
        appendRecord_(CONFIG.USERS_SHEET, record);
      }
    });
  records
    .filter(record => record.recordType === 'DEVICE')
    .forEach(record => {
      if (!findDevice_(record.userId, record.deviceId)) {
        appendRecord_(CONFIG.DEVICES_SHEET, record);
      }
    });
  legacySheet.hideSheet();
}

function handleApprovalEdit(event) {
  const range = event.range;
  const sheet = range.getSheet();
  if (range.getRow() < 2) {
    return;
  }

  const headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
  if (sheet.getName() === CONFIG.MENU_SHEET) {
    const nextVersion = Number(getAdminConfig_('MENU_VERSION')) + 1;
    setAdminConfig_('MENU_VERSION', String(nextVersion), 'Menu 表最后修改版本');
    const versionColumn = headers.indexOf('version') + 1;
    const updatedAtColumn = headers.indexOf('updatedAt') + 1;
    if (versionColumn > 0) {
      sheet.getRange(range.getRow(), versionColumn).setValue(nextVersion);
    }
    if (updatedAtColumn > 0) {
      sheet.getRange(range.getRow(), updatedAtColumn).setValue(nowIso_());
    }
    return;
  }

  if (sheet.getName() !== CONFIG.DEVICES_SHEET) {
    return;
  }

  const updatedAtColumn = headers.indexOf('updatedAt') + 1;
  const approvalColumn = headers.indexOf('approvalMarker') + 1;
  const unlockColumn = headers.indexOf('unlockMarker') + 1;
  if (range.getColumn() === unlockColumn) {
    const marker = String(range.getValue() || '').trim();
    if (marker === CONFIG.APPROVAL_MARKER) {
      const lockStatusColumn = headers.indexOf('lockStatus') + 1;
      const failCountColumn = headers.indexOf('failCount') + 1;
      const lockedAtColumn = headers.indexOf('lockedAt') + 1;
      const unlockRequestColumn = headers.indexOf('unlockRequest') + 1;
      const unlockRequestedAtColumn = headers.indexOf('unlockRequestedAt') + 1;
      const nonP9Column = headers.indexOf('nonP9') + 1;
      if (lockStatusColumn > 0) sheet.getRange(range.getRow(), lockStatusColumn).setValue('open');
      var deviceStatusColumn = headers.indexOf('deviceStatus') + 1;
      if (deviceStatusColumn > 0) {
        var st = String(sheet.getRange(range.getRow(), deviceStatusColumn).getValue() || '').trim().toLowerCase();
        if (st === 'locked') sheet.getRange(range.getRow(), deviceStatusColumn).setValue('approved');
      }
      if (failCountColumn > 0) sheet.getRange(range.getRow(), failCountColumn).setValue(0);
      if (lockedAtColumn > 0) sheet.getRange(range.getRow(), lockedAtColumn).setValue('');
      if (unlockRequestColumn > 0) sheet.getRange(range.getRow(), unlockRequestColumn).setValue('');
      if (unlockRequestedAtColumn > 0) sheet.getRange(range.getRow(), unlockRequestedAtColumn).setValue('');
      if (nonP9Column > 0) sheet.getRange(range.getRow(), nonP9Column).setValue('');
      range.setValue('');
    }
    if (updatedAtColumn > 0) {
      sheet.getRange(range.getRow(), updatedAtColumn).setValue(nowIso_());
    }
    return;
  }
  if (range.getColumn() === approvalColumn && updatedAtColumn > 0) {
    sheet.getRange(range.getRow(), updatedAtColumn).setValue(nowIso_());
  }
}

function cleanupExpiredApprovalMarkers() {
  return withScriptLock_(() => {
    const sevenDaysAgo = Date.now() - getOfflineAuthDays_() * 24 * 60 * 60 * 1000;
    const records = readRecords_(CONFIG.DEVICES_SHEET);
    records.forEach(record => {
      if (
        String(record.approvalMarker).trim() === CONFIG.APPROVAL_MARKER &&
        new Date(record.updatedAt).getTime() < sevenDaysAgo
      ) {
        updateRecord_(CONFIG.DEVICES_SHEET, record._row, {
          approvalMarker: '',
          updatedAt: nowIso_(),
        });
      }
    });
  });
}

function authenticate_(payload) {
  // Cheap checks before ScriptLock / password hashing (quota protection).
  const phoneHint = String(payload.phone || '').trim();
  const builtInSuperAdminHint = isBuiltInTestSuperAdminPhone_(phoneHint);
  if (!builtInSuperAdminHint) {
    assertAuthGate_(phoneHint, payload.device);
  }

  return withScriptLock_(() => {
    const device = validateDevice_(payload.device);
    const phone = normalizePhone_(payload.phone);
    const password = requireString_(payload.password, '请输入密码。');
    const builtInSuperAdmin =
      CONFIG.ENABLE_BUILT_IN_TEST_SUPER_ADMIN &&
      phone === CONFIG.DEFAULT_SUPER_ADMIN_PHONE;
    // 内置测试超管不读取 AdminConfig，也不受设备型号、批准或锁定限制。
    const p9Ok = builtInSuperAdmin ? true : isP9Device_(device);

    if (!builtInSuperAdmin) {
      assertDeviceAuthAllowed_(device);
      assertAuthNotLocked_(phone);
      consumeAuthAttempt_(phone);
    }

    if (builtInSuperAdmin) {
      if (password !== CONFIG.DEFAULT_SUPER_ADMIN_PASSWORD) {
        throw new Error('00101');
      }
      ensureBuiltInSuperAdminAuthReady_();
      const superAdminUser = getBuiltInSuperAdminPublicUser_();
      autoApproveSuperAdminDevice_(superAdminUser, device, p9Ok);
      return withP9Match_({ session: createSession_(superAdminUser, device) }, p9Ok);
    }

    const superAdmin = getSuperAdmin_();

    // 超管只存在于 AdminConfig，不在 Users 表；密码错时不能落到「账号不存在」
    if (phone === superAdmin.phone) {
      if (!verifyPassword_(password, superAdmin.salt, superAdmin.passwordHash)) {
        recordAuthFailure_(phone);
        throwDeviceAuthFailure_(device, phone, '00101', !p9Ok);
      }
      clearAuthFailures_(phone);
      clearDeviceAuthFailures_(device.id);

      const superAdminUser = getSuperAdminPublicUser_();
      autoApproveSuperAdminDevice_(superAdminUser, device, p9Ok);
      return withP9Match_({ session: createSession_(superAdminUser, device) }, p9Ok);
    }

    const user = findUserByPhone_(phone);
    if (!isUserActive_(user)) {
      recordAuthFailure_(phone);
      throwDeviceAuthFailure_(device, phone, '00102', !p9Ok);
    }

    if (!verifyPassword_(password, user.passwordSalt, user.passwordHash)) {
      recordAuthFailure_(phone);
      throwDeviceAuthFailure_(device, phone, '00101', !p9Ok);
    }
    clearAuthFailures_(phone);
    clearDeviceAuthFailures_(device.id);
    saveUserUiLocale_(user.id, payload.uiLocale);

    let deviceRecord = adoptDeviceFingerprint_(user, device, p9Ok);
    if (deviceRecord && consumeApprovalMarker_(deviceRecord)) {
      deviceRecord = findDevice_(user.id, device.id) || deviceRecord;
    }

    if (deviceRecord && deviceRecord.deviceStatus === 'approved') {
      touchDevice_(deviceRecord, device, p9Ok);
      saveUserUiLocale_(user.id, payload.uiLocale);
      return withP9Match_({ session: createSession_(toPublicUser_(findUserById_(user.id) || user), device) }, p9Ok);
    }

    if (deviceRecord && ['rejected', 'revoked', 'locked', 'disabled'].includes(deviceRecord.deviceStatus)) {
      return withP9Match_(
        {
          registration: toRegistration_(
            deviceRecord,
            deviceRecord.deviceStatus === 'disabled'
              ? '设备已停用，请联系管理员启用或换机。'
              : '设备未获批准，请联系管理员。',
          ),
        },
        p9Ok,
      );
    }

    // 新机 / 新员工一律 pending，等管理端手批或超管 WhatsApp 扫二维码自动批。
    // diag/test 占位机不占席位；真机登录时先撤掉，避免「假机占满 → 真机 pending」。
    if (!isPlaceholderDeviceId_(device.id)) {
      releasePlaceholderDevices_(user.id);
    } else {
      deviceRecord = upsertPendingDevice_(user, device, deviceRecord, p9Ok);
      return withP9Match_(
        {
          registration: toRegistration_(deviceRecord, '测试/占位设备不能占用登录席位。'),
        },
        p9Ok,
      );
    }

    deviceRecord = upsertPendingDevice_(user, device, deviceRecord, p9Ok);
    return withP9Match_(
      {
        registration: toRegistration_(
          deviceRecord,
          '请让管理员将本页二维码发到超管 WhatsApp，或在管理端手动批准。批准后将自动登录。',
        ),
      },
      p9Ok,
    );
  });
}

function isBuiltInTestSuperAdminPhone_(value) {
  if (!CONFIG.ENABLE_BUILT_IN_TEST_SUPER_ADMIN) {
    return false;
  }
  try {
    return normalizePhone_(value) === CONFIG.DEFAULT_SUPER_ADMIN_PHONE;
  } catch (error) {
    return false;
  }
}

function withP9Match_(payload, p9Ok) {
  return Object.assign({}, payload, { p9Match: !!p9Ok });
}

/** Lightweight unlock probe for locally locked devices. */
function checkDeviceAuthLock_(payload) {
  return withScriptLock_(() => {
    const device = validateDevice_(payload.device);
    const state = getDeviceAuthLockState_(device);
    return toDeviceAuthLockPayload_(device, state);
  });
}

/**
 * Client requests device unlock (not account/password reset).
 * Admin unlocks like Devices approval: put *** in unlockMarker, then client checks status.
 */
function requestDeviceUnlock_(payload) {
  return withScriptLock_(() => {
    const device = validateDevice_(payload.device);
    ensureDeviceAuthLocksSheet_();
    let record = findDeviceAuthLock_(device.id);
    const now = nowIso_();

    if (!record) {
      record = upsertDeviceLockRow_(device, {
        installId: device.installId || '',
        platform: device.platform || '',
        manufacturer: device.manufacturer || '',
        model: device.model || '',
        operatingSystem: device.operatingSystem || '',
        appVersion: device.appVersion || '',
        failCount: CONFIG.DEVICE_AUTH_FAIL_LIMIT,
        lastPhone: '',
        lockStatus: 'locked',
        nonP9: isP9Device_(device) ? 'false' : 'true',
        unlockRequest: 'pending',
        unlockRequestedAt: now,
        unlockMarker: '',
        lockedAt: now,
      });
    } else if (lockStatusOf_(record) !== 'locked') {
      const state = getDeviceAuthLockState_(device);
      return toDeviceAuthLockPayload_(device, state);
    } else if (String(record.unlockRequest || '').trim() === 'pending') {
      return toDeviceAuthLockPayload_(device, {
        status: 'locked',
        failCount: Number(record.failCount || 0),
        lockedAt: record.lockedAt || '',
        unlockRequest: 'pending',
        nonP9: record.nonP9,
      });
    } else {
      updateRecord_(CONFIG.DEVICES_SHEET, record._row, {
        installId: device.installId || '',
        platform: device.platform || '',
        manufacturer: device.manufacturer || '',
        model: device.model || '',
        operatingSystem: device.operatingSystem || '',
        appVersion: device.appVersion || '',
        unlockRequest: 'pending',
        unlockRequestedAt: now,
        updatedAt: now,
      });
      record = findDeviceAuthLock_(device.id);
    }

    return toDeviceAuthLockPayload_(device, {
      status: 'locked',
      failCount: Number(record.failCount || 0),
      lockedAt: record.lockedAt || '',
      unlockRequest: 'pending',
      nonP9: record.nonP9,
    });
  });
}

function toDeviceAuthLockPayload_(device, state) {
  const nonP9 =
    state.nonP9 === true ||
    String(state.nonP9 || '').toLowerCase() === 'true' ||
    String(state.nonP9 || '') === '1';
  return {
    deviceId: device.id,
    locked: state.status === 'locked',
    failCount: state.failCount || 0,
    lockedAt: state.lockedAt || '',
    unlockRequestPending: String(state.unlockRequest || '') === 'pending',
    hideSignIn: state.status === 'locked' && nonP9,
    nonP9,
    p9Match: isP9Device_(device),
  };
}

function checkRegistration_(payload) {
  return withScriptLock_(() => {
    const registrationId = requireString_(payload.registrationId, '缺少注册编号。');
    const device = validateDevice_(payload.device);
    let record = findRecord_(
      CONFIG.DEVICES_SHEET,
      row => row.registrationId === registrationId,
    );

    if (!record || record.deviceId !== device.id) {
      throw new Error('00103');
    }

    if (consumeApprovalMarker_(record)) {
      record = findRecord_(
        CONFIG.DEVICES_SHEET,
        row => row.registrationId === registrationId,
      );
    }

    if (record.deviceStatus === 'approved') {
      const user = record.userId === 'super-admin' ? getSuperAdminPublicUser_() : findUserById_(record.userId);
      if (!isUserActive_(user)) {
        if (record.userId !== 'super-admin') {
          throw new Error('00104');
        }
      }

      touchDevice_(record, device);
      if (record.userId && record.userId !== 'super-admin') {
        saveUserUiLocale_(record.userId, payload.uiLocale);
      }
      return {
        session: createSession_(record.userId === 'super-admin' ? user : toPublicUser_(user), device),
      };
    }

    return {
      registration: toRegistration_(record, '仍在等待管理员批准。'),
    };
  });
}

function normalizeReportedUiLocale_(raw) {
  const c = String(raw || '')
    .trim()
    .toLowerCase()
    .replace(/_/g, '-');
  if (!c) return '';
  if (c === 'zh' || c.indexOf('zh') === 0 || c === 'cn') return 'zh';
  if (c === 'lo' || c === 'lao') return 'lo';
  if (c === 'th' || c.indexOf('th') === 0) return 'th';
  if (c === 'fr' || c.indexOf('fr') === 0) return 'fr';
  if (c === 'vi' || c === 'vn' || c.indexOf('vi') === 0) return 'vi';
  if (c === 'ko' || c === 'kr' || c.indexOf('ko') === 0) return 'ko';
  if (c === 'en' || c.indexOf('en') === 0) return 'en';
  return '';
}

function saveUserUiLocale_(userId, raw) {
  const locale = normalizeReportedUiLocale_(raw);
  if (!userId || userId === 'super-admin' || !locale) return false;
  ensureSheet_(getSpreadsheet_(), CONFIG.USERS_SHEET, USERS_HEADERS);
  const user = findUserById_(userId);
  if (!user || !user._row) return false;
  if (String(user.uiLocale || '') === locale) return true;
  updateRecord_(CONFIG.USERS_SHEET, user._row, { uiLocale: locale, updatedAt: nowIso_() });
  return true;
}

function setUiLocale_(payload) {
  return withScriptLock_(() => {
    const actor = requireSessionUser_(payload.token);
    const saved = saveUserUiLocale_(actor.id, payload.uiLocale);
    return { saved, uiLocale: normalizeReportedUiLocale_(payload.uiLocale) };
  });
}

function validateSession_(payload) {
  return withScriptLock_(() => {
    const token = requireString_(payload.token, '登录会话无效。');
    const device = validateDevice_(payload.device);
    const tokenHash = sha256_(token);
    const session = findRecord_(CONFIG.SESSIONS_SHEET, row => row.tokenHash === tokenHash && !row.revokedAt);

    if (!session || new Date(session.expiresAt).getTime() < Date.now()) {
      throw new Error('00105');
    }

    if (session.deviceId !== device.id) {
      throw new Error('00106');
    }

    const user = session.userId === 'super-admin' ? getSuperAdminPublicUser_() : toPublicUser_(findUserById_(session.userId));
    if (!user) {
      throw new Error('00107');
    }

    if (session.userId !== 'super-admin') {
      const deviceRecord = findDevice_(session.userId, device.id);
      if (!deviceRecord || deviceRecord.deviceStatus !== 'approved') {
        throw new Error('00108');
      }
    }

    const now = nowIso_();
    const expiresAt = addDaysIso_(getOfflineAuthDays_());
    updateRecord_(CONFIG.SESSIONS_SHEET, session._row, {
      expiresAt,
      lastValidatedAt: now,
    });
    if (session.userId && session.userId !== 'super-admin') {
      saveUserUiLocale_(session.userId, payload.uiLocale);
    }

    return {
      session: attachCompanySessionFields_(
        attachBillingIfAvailable_(
          {
            token,
            user,
            device,
            lastValidatedAt: now,
            expiresAt,
            supportWhatsapp: getAdminConfig_('SUPPORT_WHATSAPP', false),
            ...resolveMerchantProfile_(user),
          },
          user,
        ),
        user,
        device,
      ),
    };
  });
}

function signOut_(payload) {
  return withScriptLock_(() => {
    const token = requireString_(payload.token, '登录会话无效。');
    const session = findRecord_(CONFIG.SESSIONS_SHEET, row => row.tokenHash === sha256_(token) && !row.revokedAt);
    if (session) {
      updateRecord_(CONFIG.SESSIONS_SHEET, session._row, { revokedAt: nowIso_() });
    }

    return { signedOut: true };
  });
}

function changePassword_(payload) {
  return withScriptLock_(() => {
    const actor = requireSessionUser_(payload.token);
    const lockKey = String(actor.phone || actor.id || 'user');
    assertAuthNotLocked_(lockKey);
    consumeAuthAttempt_(lockKey);

    const currentPassword = requireString_(payload.currentPassword, '请输入当前密码。');
    const newPassword = requireString_(payload.newPassword, '请输入新密码。');
    if (newPassword.length < 6) {
      throw new Error('00109');
    }

    if (actor.id === 'super-admin') {
      const admin = getSuperAdmin_();
      if (!verifyPassword_(currentPassword, admin.salt, admin.passwordHash)) {
        recordAuthFailure_(lockKey);
        throw new Error('00110');
      }
      clearAuthFailures_(lockKey);

      const salt = randomSecret_();
      setAdminConfig_('SUPER_ADMIN_PASSWORD_SALT', salt, '超级管理员密码盐');
      setAdminConfig_('SUPER_ADMIN_PASSWORD_HASH', hashPassword_(newPassword, salt), '超级管理员密码哈希');
      return { changed: true };
    }

    const user = findUserById_(actor.id);
    if (!isUserActive_(user)) {
      throw new Error('00111');
    }

    if (!verifyPassword_(currentPassword, user.passwordSalt, user.passwordHash)) {
      recordAuthFailure_(lockKey);
      throw new Error('00110');
    }
    clearAuthFailures_(lockKey);

    const salt = randomSecret_();
    updateRecord_(CONFIG.USERS_SHEET, user._row, {
      passwordSalt: salt,
      passwordHash: hashPassword_(newPassword, salt),
      updatedAt: nowIso_(),
    });

    return { changed: true };
  });
}

function getReport_(payload) {
  const actor = requireSessionUser_(payload.token);
  const rangeStart = requireString_(payload.rangeStart, '缺少报表起始时间。');
  const rangeEndExclusive = requireString_(payload.rangeEndExclusive, '缺少报表结束时间。');
    const allUsers = payload.allUsers === true && ['super_admin', 'admin'].includes(actor.role);
    if (allUsers) {
      const session = findRecord_(
        CONFIG.SESSIONS_SHEET,
        row => row.tokenHash === sha256_(payload.token) && !row.revokedAt,
      );
      assertCompanyMergeRateLimit_(session && session.deviceId);
    }
    const targetUserId = allUsers ? '' : actor.id;
    var companyIdSet = null;
    if (allUsers && actor.role !== 'super_admin') {
      var memberIds = companyMemberUserIds_(companyIdOfUser_(findUserById_(actor.id) || actor));
      companyIdSet = {};
      memberIds.forEach(function (id) {
        companyIdSet[String(id)] = true;
      });
    }

    const sales = readRecords_(CONFIG.LEDGER_SHEET).filter(row => {
      if (!isLedgerSale_(row) || !row.id || !row.createdAt) {
        return false;
      }
      if (targetUserId && row.userId !== targetUserId) {
        return false;
      }
      if (companyIdSet && !companyIdSet[String(row.userId || '')]) {
        return false;
      }
      return String(row.createdAt) >= rangeStart && String(row.createdAt) < rangeEndExclusive;
    });

    const expenses = readRecords_(CONFIG.LEDGER_SHEET).filter(row => {
      if (!isLedgerCashbook_(row) || !row.id) {
        return false;
      }
      var day = String(row.date || row.settleDate || row.createdAt || '');
      if (!day) return false;
      if (targetUserId && row.userId !== targetUserId) {
        return false;
      }
      if (companyIdSet && !companyIdSet[String(row.userId || '')]) {
        return false;
      }
      return day >= rangeStart && day < rangeEndExclusive;
    });

  let saleCount = 0;
  let saleTotal = 0;
  let refundCount = 0;
  let refundTotal = 0;
  const salePayments = {};
  sales.forEach(row => {
    const total = numberValue_(row.total, numberValue_(row.income, 0));
    const method = String(row.paymentMethod || 'cash').toLowerCase();
    if (String(row.eventType).toLowerCase() === 'refund' || ledgerKind_(row) === 'refund') {
      refundCount += 1;
      refundTotal += total;
      return;
    }

    saleCount += 1;
    saleTotal += total;
    if (!salePayments[method]) {
      salePayments[method] = { paymentMethod: method, count: 0, total: 0 };
    }
    salePayments[method].count += 1;
    salePayments[method].total += total;
  });

  let expenseCount = 0;
  let expenseTotal = 0;
  let incomeCount = 0;
  let incomeTotal = 0;
  const expensePayments = {};
  expenses.forEach(row => {
    const amount = numberValue_(row.amount, numberValue_(row.totalAmount, numberValue_(row.expense, numberValue_(row.income, 0))));
    const method = String(row.paymentMethod || 'cash').toLowerCase();
    if (ledgerKind_(row) === 'income') {
      incomeCount += 1;
      incomeTotal += amount;
      return;
    }
    expenseCount += 1;
    expenseTotal += amount;
    if (!expensePayments[method]) {
      expensePayments[method] = { paymentMethod: method, count: 0, total: 0 };
    }
    expensePayments[method].count += 1;
    expensePayments[method].total += amount;
  });

  return {
    rangeStart,
    rangeEndExclusive,
    scope: allUsers ? 'all_users' : 'current_user',
    saleCount,
    saleTotal,
    refundCount,
    refundTotal,
    netSales: saleTotal - refundTotal,
    expenseCount,
    expenseTotal,
    incomeCount,
    incomeTotal,
    netCashflow: saleTotal - refundTotal - expenseTotal + incomeTotal,
    salePayments: Object.values(salePayments),
    expensePayments: Object.values(expensePayments),
  };
}

var COMPANY_REPORT_LIMIT_PER_HOUR = 3;

function assertCompanyMergeRateLimit_(deviceId) {
  var did = String(deviceId || '').trim() || 'unknown';
  var hour = Math.floor(Date.now() / 3600000);
  var key = 'coRpt_' + did + '_' + hour;
  var cache = CacheService.getScriptCache();
  var n = Number(cache.get(key) || '0') || 0;
  if (n >= COMPANY_REPORT_LIMIT_PER_HOUR) {
    throw new Error('全店合并报表每机每小时最多 ' + COMPANY_REPORT_LIMIT_PER_HOUR + ' 次。');
  }
  cache.put(key, String(n + 1), 3600);
}

function moneyText_(n) {
  var x = Number(n) || 0;
  if (Math.abs(x - Math.round(x)) < 0.005) return String(Math.round(x));
  return x.toFixed(2);
}

function downloadCompanyReport_(payload) {
  return withScriptLock_(function () {
    var token = requireString_(payload.token, '缺少登录会话。');
    var actor = requireSessionUser_(token);
    var session = findRecord_(
      CONFIG.SESSIONS_SHEET,
      function (row) {
        return row.tokenHash === sha256_(token) && !row.revokedAt;
      },
    );
    if (!session) throw new Error('00114');
    var deviceRow = findDevice_(actor.id, session.deviceId);
    var full = findUserById_(actor.id) || actor;
    if (!canDownloadFullReport_(full, deviceRow)) {
      throw new Error('无权限下载完整报表（需要管理员或会计，且为主设备）。');
    }
    assertCompanyMergeRateLimit_(session.deviceId || (deviceRow && deviceRow.deviceId));
    var company = companyUserOf_(full);
    var memberIds = companyMemberUserIds_(companyIdOfUser_(full));
    var idSet = {};
    memberIds.forEach(function (id) {
      idSet[String(id)] = true;
    });
    var tz = 'Asia/Vientiane';
    var periodRaw = String(payload.period || 'daily').toLowerCase();
    var isMonthly = periodRaw === 'monthly' || periodRaw === 'month';
    var dateKey = String(payload.dateKey || payload.yearMonth || '').trim();
    if (isMonthly) {
      if (!/^\d{4}-\d{2}$/.test(dateKey)) {
        dateKey = Utilities.formatDate(new Date(), tz, 'yyyy-MM');
      }
    } else if (!/^\d{4}-\d{2}-\d{2}$/.test(dateKey)) {
      dateKey = Utilities.formatDate(new Date(), tz, 'yyyy-MM-dd');
    }
    var sales = readRecords_(CONFIG.LEDGER_SHEET).filter(function (row) {
      if (!isLedgerSale_(row) || !row.id || !row.createdAt || !idSet[String(row.userId || '')]) return false;
      var key = String(row.createdAt).slice(0, isMonthly ? 7 : 10);
      return key === dateKey;
    });
    var expenses = readRecords_(CONFIG.LEDGER_SHEET).filter(function (row) {
      if (!isLedgerCashbook_(row)) return false;
      var day = String(row.date || row.settleDate || row.createdAt || '');
      if (!row.id || !day || !idSet[String(row.userId || '')]) return false;
      return day.slice(0, isMonthly ? 7 : 10) === dateKey;
    });
    var saleTotal = 0;
    var refundTotal = 0;
    var saleCount = 0;
    var refundCount = 0;
    var salePay = {};
    sales.forEach(function (row) {
      var total = numberValue_(row.total, numberValue_(row.income, 0));
      var method = String(row.paymentMethod || 'cash').toLowerCase();
      var isRefund = String(row.eventType || '').toLowerCase() === 'refund' || ledgerKind_(row) === 'refund';
      if (isRefund) {
        refundCount += 1;
        refundTotal += total;
      } else {
        saleCount += 1;
        saleTotal += total;
      }
      salePay[method] = (salePay[method] || 0) + (isRefund ? -total : total);
    });
    var expenseTotal = 0;
    var incomeTotal = 0;
    var expensePay = {};
    expenses.forEach(function (row) {
      var amount = numberValue_(row.amount, numberValue_(row.totalAmount, numberValue_(row.expense, numberValue_(row.income, 0))));
      var method = String(row.paymentMethod || 'cash').toLowerCase();
      if (ledgerKind_(row) === 'income') {
        incomeTotal += amount;
        return;
      }
      expenseTotal += amount;
      expensePay[method] = (expensePay[method] || 0) + amount;
    });
    var net = saleTotal - refundTotal - expenseTotal + incomeTotal;
    var title = isMonthly ? '*完整月报* ' + dateKey : '*完整日报* ' + dateKey;
    var lines = [title];
    if (company && company.displayName) lines.push(String(company.displayName));
    if (company && company.phone) lines.push(String(company.phone));
    lines.push('Sales ' + moneyText_(saleTotal) + ' · ' + saleCount + ' orders');
    if (refundCount || refundTotal) {
      lines.push('Refund ' + moneyText_(refundTotal) + ' · ' + refundCount);
      lines.push('Sales net ' + moneyText_(saleTotal - refundTotal));
    }
    if (incomeTotal) lines.push('Income ' + moneyText_(incomeTotal));
    lines.push('Expense ' + moneyText_(expenseTotal));
    lines.push('*Net ' + moneyText_(net) + '*');
    var payKeys = {};
    Object.keys(salePay).concat(Object.keys(expensePay)).forEach(function (k) {
      payKeys[k] = true;
    });
    var pk = Object.keys(payKeys).sort();
    if (pk.length) {
      lines.push('');
      lines.push('*Payments*');
      pk.forEach(function (k) {
        lines.push(k + '  in ' + moneyText_(salePay[k] || 0) + ' · out ' + moneyText_(expensePay[k] || 0));
      });
    }
    var reportText = lines.join('\n');
    return {
      ok: true,
      period: isMonthly ? 'monthly' : 'daily',
      dateKey: dateKey,
      reportText: reportText,
      summary: {
        salesGross: saleTotal,
        refunds: refundTotal,
        salesNet: saleTotal - refundTotal,
        expenseTotal: expenseTotal,
        incomeTotal: incomeTotal,
        net: net,
        saleCount: saleCount,
        refundCount: refundCount,
      },
    };
  });
}

function addUser_(payload) {
  return withScriptLock_(() => {
    const actor = requireAdminUser_(payload.token);

    const phone = normalizePhone_(payload.phone);
    const password = requireString_(payload.password, '请输入新用户密码。');
    if (password.length < 6) {
      throw new Error('00109');
    }
    const displayName = requireString_(payload.displayName, '请输入用户名称。');
    const role =
      resolveRoleForNewUser_(
        phone,
        payload.role === 'admin' && actor.role === 'super_admin' ? 'admin' : 'staff',
      );

    if (findUserByPhone_(phone)) {
      throw new Error('00801');
    }

    const salt = randomSecret_();
    const now = nowIso_();
    appendRecord_(CONFIG.USERS_SHEET, {
      id: Utilities.getUuid(),
      phone,
      displayName,
      role,
      passwordSalt: salt,
      passwordHash: hashPassword_(password, salt),
      userStatus: 'active',
      allowedMenuPrefixes: resolveAllowedMenuPrefixes_(phone, payload.allowedMenuPrefixes),
      createdAt: now,
      updatedAt: now,
    });

    return { created: true };
  });
}

function listUsers_(payload) {
  requireAdminUser_(payload.token);
  const users = readRecords_(CONFIG.USERS_SHEET)
    .filter(row => row.id && row.phone)
    .map(row => ({
      id: row.id,
      phone: row.phone,
      displayName: row.displayName || row.phone,
      role: row.role || 'staff',
      status: row.userStatus || 'active',
      allowedMenuPrefixes: String(row.allowedMenuPrefixes || '').trim(),
      createdAt: row.createdAt || '',
      updatedAt: row.updatedAt || '',
    }));

  const superAdmin = getSuperAdminPublicUser_();
  return {
    users: [
      {
        id: superAdmin.id,
        phone: superAdmin.phone,
        displayName: superAdmin.displayName,
        role: superAdmin.role,
        status: 'active',
        allowedMenuPrefixes: '',
        createdAt: '',
        updatedAt: '',
      },
      ...users,
    ],
  };
}

function updateUserStatus_(payload) {
  return withScriptLock_(() => {
    const actor = requireAdminUser_(payload.token);
    const userId = requireString_(payload.userId, '缺少用户编号。');
    const status = requireString_(payload.status, '缺少用户状态。');
    if (!['active', 'disabled'].includes(status)) {
      throw new Error('00802');
    }

    if (userId === 'super-admin' || userId === actor.id) {
      throw new Error('00803');
    }

    const user = findUserById_(userId);
    if (!user) {
      throw new Error('00804');
    }

    if (user.role === 'admin' && actor.role !== 'super_admin') {
      throw new Error('00805');
    }

    updateRecord_(CONFIG.USERS_SHEET, user._row, {
      userStatus: status,
      updatedAt: nowIso_(),
    });

    return {
      user: {
        id: user.id,
        phone: user.phone,
        displayName: user.displayName || user.phone,
        role: user.role || 'staff',
        status,
      },
    };
  });
}

function listDevices_(payload) {
  requireAdminUser_(payload.token);
  const userId = payload.userId ? String(payload.userId).trim() : '';
  const devices = readRecords_(CONFIG.DEVICES_SHEET)
    .filter(row => row.id && row.deviceId && (!userId || row.userId === userId))
    .map(row => ({
      id: row.id,
      userId: row.userId,
      phone: row.phone || '',
      deviceId: row.deviceId,
      registrationId: row.registrationId || '',
      platform: row.platform || '',
      manufacturer: row.manufacturer || '',
      model: row.model || '',
      operatingSystem: row.operatingSystem || '',
      appVersion: row.appVersion || '',
      p9Match: isTrue_(row.p9Match) || String(row.p9Match || '').toLowerCase() === 'true',
      status: row.deviceStatus || 'pending',
      lastValidatedAt: row.lastValidatedAt || '',
      createdAt: row.createdAt || '',
      updatedAt: row.updatedAt || '',
    }))
    .sort((left, right) => String(right.updatedAt).localeCompare(String(left.updatedAt)));

  return { devices };
}

function approveDevice_(payload) {
  return withScriptLock_(() => {
    requireAdminUser_(payload.token);
    const device = requireDeviceRecord_(payload.deviceRecordId || payload.id);
    updateRecord_(CONFIG.DEVICES_SHEET, device._row, {
      approvalMarker: '',
      deviceStatus: 'approved',
      updatedAt: nowIso_(),
    });
    return { device: toManagedDevice_(findRecord_(CONFIG.DEVICES_SHEET, row => row.id === device.id)) };
  });
}

function revokeDevice_(payload) {
  return withScriptLock_(() => {
    requireAdminUser_(payload.token);
    const device = requireDeviceRecord_(payload.deviceRecordId || payload.id);
    const status = payload.reject === true || payload.status === 'rejected' ? 'rejected' : 'revoked';
    updateRecord_(CONFIG.DEVICES_SHEET, device._row, {
      approvalMarker: '',
      deviceStatus: status,
      updatedAt: nowIso_(),
    });

    const sessions = readRecords_(CONFIG.SESSIONS_SHEET).filter(
      row => row.userId === device.userId && row.deviceId === device.deviceId && !row.revokedAt,
    );
    sessions.forEach(session => {
      updateRecord_(CONFIG.SESSIONS_SHEET, session._row, { revokedAt: nowIso_() });
    });

    return { device: toManagedDevice_(findRecord_(CONFIG.DEVICES_SHEET, row => row.id === device.id)) };
  });
}

/**
 * Admin locks a device (auth lock + revoke sessions). Used for red non-P9 devices etc.
 * Does not change the user password.
 */
function lockDevice_(payload) {
  return withScriptLock_(() => {
    requireAdminUser_(payload.token);
    const device = requireDeviceRecord_(payload.deviceRecordId || payload.id);
    const now = nowIso_();
    updateRecord_(CONFIG.DEVICES_SHEET, device._row, {
      approvalMarker: '',
      deviceStatus: 'locked',
      updatedAt: now,
    });

    const sessions = readRecords_(CONFIG.SESSIONS_SHEET).filter(
      row => row.userId === device.userId && row.deviceId === device.deviceId && !row.revokedAt,
    );
    sessions.forEach(session => {
      updateRecord_(CONFIG.SESSIONS_SHEET, session._row, { revokedAt: now });
    });

    const profile = {
      id: device.deviceId,
      installId: '',
      platform: device.platform || '',
      manufacturer: device.manufacturer || '',
      model: device.model || '',
      operatingSystem: device.operatingSystem || '',
      appVersion: device.appVersion || '',
    };
    const p9Ok = isTrue_(device.p9Match) || String(device.p9Match || '').toLowerCase() === 'true';
    lockDeviceAuthNow_(profile, device.phone || '', !p9Ok);

    return { device: toManagedDevice_(findRecord_(CONFIG.DEVICES_SHEET, row => row.id === device.id)) };
  });
}

function getMenu_(payload) {
  const token = requireString_(payload.token, '缺少登录会话。');
  const user = requireSessionUser_(token);
  const session = findRecord_(
    CONFIG.SESSIONS_SHEET,
    row => row.tokenHash === sha256_(token) && !row.revokedAt,
  );
  assertBillingAllowsMenu_(user, session && session.deviceId);
  // 只读：不抢 Script Lock（writeBack:false 不写 Sheet）；避免 V1/弱网在等锁时 HTTP 超时 → 00005。
  const catalog = normalizeMenuSheet_({ bumpVersion: false, writeBack: false });

  const allowedProducts = catalog.products.filter(product => userAllowsMenuCode_(user, product.id));
  const allowedCategoryIds = new Set(
    allowedProducts.map(product => product.categoryId).filter(Boolean),
  );
  catalog.categories.forEach(category => {
    if (userAllowsMenuCode_(user, category.id)) {
      allowedCategoryIds.add(category.id);
    }
  });
  const categories = catalog.categories.filter(category => allowedCategoryIds.has(category.id));

  // L1 group letter (j = restaurant POS type) is a parent, not a Sheet grant.
  const allowedGroupIds = menuParentGroupIds_(user, catalog);
  const groups = catalog.groups.filter(group => allowedGroupIds.has(group.id));
  const groupIds = new Set(groups.map(group => group.id));
  const categoryIds = new Set(
    categories.filter(category => groupIds.has(category.groupId)).map(category => category.id),
  );
  const products = allowedProducts.filter(product => categoryIds.has(product.categoryId));

  const menuRows = readRecords_(CONFIG.USER_MENU_SHEET).filter(
    record => record.userId === user.id && groupIds.has(record.groupId),
  );
  const groupSalesQuantities = {};
  menuRows.forEach(record => {
    groupSalesQuantities[record.groupId] = numberValue_(record.salesQuantity, 0);
  });

  return {
    version: numberValue_(getAdminConfig_('MENU_VERSION'), 1),
    serverTime: nowIso_(),
    groups,
    categories: categories.filter(category => groupIds.has(category.groupId)),
    products,
    selectedGroupIds: [],
    groupSalesQuantities,
    allowedMenuPrefixes: parseMenuPrefixes_(user.allowedMenuPrefixes),
  };
}

function saveMenuPreferences_(payload) {
  return withScriptLock_(() => {
    const actor = requireSessionUser_(payload.token);
    if (!Array.isArray(payload.groupIds)) {
      throw new Error('00401');
    }

    let targetUser = actor;
    const targetUserId = String(payload.targetUserId || '').trim();
    // Cross-account menu prefs: admin / 会计 only, within same company.
    if (targetUserId && targetUserId !== actor.id) {
      const fullActor = findUserById_(actor.id) || actor;
      if (typeof isAdminOrAccountant_ !== 'function' || !isAdminOrAccountant_(fullActor)) {
        throw new Error('仅管理员或会计可改其它账号菜单偏好。');
      }
      const target = findUserById_(targetUserId);
      if (!target || !isUserActive_(target)) {
        throw new Error('00102');
      }
      if (typeof companyIdOfUser_ === 'function') {
        const aCid = companyIdOfUser_(fullActor);
        const tCid = companyIdOfUser_(target);
        if (aCid !== tCid) {
          throw new Error('只能改本公司下属账号的菜单偏好。');
        }
      }
      targetUser = toPublicUser_(target) || target;
    }

    const catalog = normalizeMenuSheet_({ bumpVersion: false, writeBack: false });
    const activeGroupIds = menuParentGroupIds_(targetUser, catalog);
    const groupIds = [...new Set(payload.groupIds.map(value => String(value).trim()).filter(Boolean))];
    if (groupIds.some(groupId => !activeGroupIds.has(groupId))) {
      throw new Error('00402');
    }

    const existingRecords = readRecords_(CONFIG.USER_MENU_SHEET).filter(
      record => record.userId === targetUser.id,
    );
    const existingByGroupId = new Map(existingRecords.map(record => [record.groupId, record]));
    const now = nowIso_();
    existingRecords.forEach(record => {
      updateRecord_(CONFIG.USER_MENU_SHEET, record._row, {
        selected: groupIds.includes(record.groupId),
        updatedAt: now,
      });
    });
    groupIds.forEach(groupId => {
      if (!existingByGroupId.has(groupId)) {
        appendRecord_(CONFIG.USER_MENU_SHEET, {
          userId: targetUser.id,
          groupId,
          selected: true,
          salesQuantity: 0,
          updatedAt: now,
        });
      }
    });

    return { selectedGroupIds: groupIds, userId: targetUser.id };
  });
}

function commitSaleUpload_(actor, session, sale, payload) {
  if (!sale || typeof sale !== 'object') {
    throw new Error('00304');
  }

  const id = requireString_(sale.id, '销售记录缺少 UUID。');
  const existing = findSaleRow_(function (row) {
    return row.id === id;
  });
  if (existing) {
    return {
      id,
      duplicate: true,
      uploadedAt: toBusinessDateTime_(existing.uploadedAt || nowIso_()),
    };
  }

  const eventType = sale.eventType === 'refund' ? 'refund' : 'sale';
  const userId = requireString_(sale.userId, '销售记录缺少用户。');
  const deviceId = requireString_(sale.deviceId, '销售记录缺少设备。');
  if (userId !== actor.id || !session || deviceId !== session.deviceId) {
    throw new Error('00305');
  }
  if (eventType === 'refund') {
    const originalSaleId = requireString_(sale.originalSaleId, '退款记录缺少原销售 UUID。');
    const originalSale = findSaleRow_(function (row) {
      return row.id === originalSaleId && String(row.eventType || '') === 'sale' && row.userId === userId;
    });
    if (!originalSale) {
      throw new Error('00306');
    }
    const existingRefund = findSaleRow_(function (row) {
      return String(row.eventType || '') === 'refund' && row.originalSaleId === originalSaleId;
    });
    if (existingRefund) {
      throw new Error('00307');
    }
    requireString_(sale.reason, '退款记录缺少退款原因。');
  }
  if (!Array.isArray(sale.items) || sale.items.length === 0) {
    throw new Error('00308');
  }

  const items = sale.items.map(item => {
    const quantity = positiveNumber_(item.quantity, '产品数量必须大于 0。');
    const price = nonNegativeNumber_(item.price, '产品价格不能小于 0。');
    const total = money_(quantity * price);
    if (Math.abs(total - nonNegativeNumber_(item.total, '产品合计无效。')) > 0.02) {
      throw new Error('00309');
    }
    const productId = String(item.productId || '').trim();
    if (productId && !userAllowsMenuCode_(actor, productId)) {
      throw new Error(`无权限销售产品 ${productId}。`);
    }
    return {
      id: requireString_(item.id, '产品明细缺少 UUID。'),
      productId,
      service: requireString_(item.service, '产品明细缺少服务名称。'),
      quantity,
      price,
      total,
      note: String(item.note || ''),
      requiresSettlement: item.requiresSettlement,
      supplierName: item.supplierName,
      supplierCost: item.supplierCost,
    };
  });
  const calculatedSubtotal = money_(items.reduce((sum, item) => sum + item.total, 0));
  const subtotal = nonNegativeNumber_(sale.subtotal, '订单小计无效。');
  const discountType = String(sale.discountType || 'none');
  if (!['none', 'fixed', 'percentage', 'final'].includes(discountType)) {
    throw new Error(discountType === 'vip' ? '01006' : '00310');
  }
  const discountValue = nonNegativeNumber_(sale.discountValue, '折扣数值无效。');
  const discount = nonNegativeNumber_(sale.discountAmount, '订单折扣无效。');
  const total = nonNegativeNumber_(sale.total, '订单应付金额无效。');
  const receivedAmount = nonNegativeNumber_(sale.receivedAmount, '订单实收金额无效。');
  const changeAmount = nonNegativeNumber_(sale.changeAmount, '订单找零金额无效。');
  const expectedDiscount = money_(
    Math.min(
      subtotal,
      Math.max(
        0,
        discountType === 'none'
          ? 0
          : discountType === 'fixed'
            ? discountValue
            : discountType === 'percentage'
              ? subtotal * discountValue / 100
              : subtotal - discountValue,
      ),
    ),
  );
  if (discountType === 'percentage' && discountValue > 100) {
    throw new Error('00311');
  }
  if (discountType === 'final' && discountValue > subtotal) {
    throw new Error('00313');
  }
  if (
    Math.abs(calculatedSubtotal - subtotal) > 0.02 ||
    discount > subtotal ||
    Math.abs(expectedDiscount - discount) > 0.02 ||
    Math.abs(money_(subtotal - discount) - total) > 0.02 ||
    receivedAmount < total ||
    Math.abs(money_(receivedAmount - total) - changeAmount) > 0.02
  ) {
    throw new Error('00314');
  }

  const uploadedAt = nowIso_();
  const createdAt = toBusinessDateTime_(requireString_(sale.createdAt, '销售记录缺少创建时间。'));
  const orderNo = requireString_(sale.orderNo, '销售记录缺少订单号。');
  const itemNames = items
    .map(function (it) {
      return String(it.service || '').trim();
    })
    .filter(Boolean)
    .slice(0, 4)
    .join(', ');
  const saleTitle =
    eventType === 'refund'
      ? ('Refund ' + orderNo + (itemNames ? ' ' + itemNames : '')).trim()
      : (orderNo + (itemNames ? ' ' + itemNames : '')).trim();
  appendLedger_(eventType === 'refund' ? 'refund' : 'sale', {
    id,
    eventType,
    originalSaleId: sale.originalSaleId || '',
    deviceId,
    userId,
    localId: id,
    orderNo,
    itemsJson: JSON.stringify(items),
    quantity: items.length,
    subtotal,
    discountType,
    discountValue,
    discount,
    total,
    paymentMethod: requireChoice_(sale.paymentMethod, ['Cash', 'Card', 'Transfer'], '付款方式无效。'),
    receivedAmount,
    changeAmount,
    vipUserId: '',
    vipNumber: sale.vipNumber || '',
    note: sale.note || '',
    reason: sale.reason || '',
    createdBy: actor.displayName,
    createdAt: createdAt,
    uploadedAt: toBusinessDateTime_(uploadedAt),
    machineNo: (findDevice_(userId, deviceId) || {}).machineNo || '',
    isTest: isTestUpload_(actor, payload) ? 'TRUE' : '',
    date: String(createdAt).substring(0, 10),
    title: saleTitle,
    income: eventType === 'refund' ? '' : total,
    expense: eventType === 'refund' ? total : '',
    recipient: actor.displayName,
  });
  updateUserMenuStatsFromSale_(userId, items, eventType === 'refund' ? -1 : 1);
  bumpDailyUploadCount_(userId, deviceId);

  const saleRow = {
    id,
    eventType,
    orderNo: sale.orderNo,
    userId,
    deviceId,
    createdAt: toBusinessDateTime_(requireString_(sale.createdAt, '销售记录缺少创建时间。')),
  };
  if (eventType === 'sale' && typeof createObligationsForSale_ === 'function') {
    createObligationsForSale_(saleRow, items, actor);
  } else if (
    eventType === 'refund' &&
    sale.originalSaleId &&
    typeof closeObligationsForRefundedSale_ === 'function'
  ) {
    closeObligationsForRefundedSale_(sale.originalSaleId);
  }

  return { id, duplicate: false, uploadedAt: toBusinessDateTime_(uploadedAt) };
}

function uploadSale_(payload) {
  return withScriptLock_(() => {
    const token = requireString_(payload.token, '缺少登录会话。');
    const actor = requireSessionUser_(token);
    const session = findRecord_(
      CONFIG.SESSIONS_SHEET,
      row => row.tokenHash === sha256_(token) && !row.revokedAt,
    );
    assertBillingAllowsSale_(actor, session && session.deviceId);
    assertDailyUploadRoom_(actor.id, session && session.deviceId);
    return commitSaleUpload_(actor, session, payload.sale, payload);
  });
}

function uploadSalesBatch_(payload) {
  return withScriptLock_(() => {
    const token = requireString_(payload.token, '缺少登录会话。');
    const actor = requireSessionUser_(token);
    const session = findRecord_(
      CONFIG.SESSIONS_SHEET,
      row => row.tokenHash === sha256_(token) && !row.revokedAt,
    );
    const sales = Array.isArray(payload.sales) ? payload.sales : [];
    if (sales.length === 0) {
      return { results: [], uploaded: 0 };
    }
    if (sales.length > 20) {
      throw new Error('单次最多上传 20 笔销售。');
    }
    assertBillingAllowsSale_(actor, session && session.deviceId);
    assertDailyUploadRoom_(actor.id, session && session.deviceId);
    const results = [];
    let uploaded = 0;
    for (let i = 0; i < sales.length; i++) {
      try {
        assertDailyUploadRoom_(actor.id, session && session.deviceId);
        const one = commitSaleUpload_(actor, session, sales[i], payload);
        results.push(one);
        if (!one.duplicate) {
          uploaded += 1;
        }
      } catch (err) {
        const msg = err && err.message ? String(err.message) : String(err);
        const saleId = sales[i] && sales[i].id != null ? String(sales[i].id) : '';
        results.push({ id: saleId || undefined, error: msg });
        if (msg === '00316') {
          break;
        }
      }
    }
    return { results, uploaded };
  });
}

function commitExpenseUpload_(actor, session, expense, payload) {
  if (!expense || typeof expense !== 'object') {
    throw new Error('00703');
  }

  const id = requireString_(expense.id, '支出记录缺少 UUID。');
  const existing = findLedgerById_(id);
  if (existing) {
    return {
      id,
      duplicate: true,
      uploadedAt: toBusinessDateTime_(existing.uploadedAt || nowIso_()),
    };
  }

  const userId = requireString_(expense.userId, '支出记录缺少用户。');
  const deviceId = requireString_(expense.deviceId, '支出记录缺少设备。');
  if (userId !== actor.id || !session || deviceId !== session.deviceId) {
    throw new Error('00704');
  }
  const date = requireString_(expense.date, '支出记录缺少日期。');
  if (Number.isNaN(new Date(date).getTime())) {
    throw new Error('00705');
  }

  const uploadedAt = nowIso_();
  const expenseType = requireString_(expense.type, '支出记录缺少类型。');
  const expenseCategory = expense.category || '';
  const expenseAmount = positiveNumber_(expense.amount, '支出金额必须大于 0。');
  const expenseCreatedAt = toBusinessDateTime_(requireString_(expense.createdAt, '支出记录缺少创建时间。'));
  const ledgerKind = String(expense.kind || 'expense').trim().toLowerCase() === 'income' ? 'income' : 'expense';
  const currency = String(expense.currency || 'LAK').trim().toUpperCase();
  const allowed = { LAK: 1, CNY: 1, HKD: 1, USD: 1, USDT: 1, THB: 1 };
  if (!allowed[currency]) {
    throw new Error('币种无效。');
  }

  const fxCols = { usd: '', thb: '', cny: '', hkd: '', usdt: '' };
  let incomeCol = '';
  let expenseCol = '';
  if (currency === 'LAK') {
    if (ledgerKind === 'income') {
      incomeCol = expenseAmount;
    } else {
      expenseCol = expenseAmount;
    }
  } else {
    const key = currency.toLowerCase();
    fxCols[key] = expenseAmount;
  }

  appendLedger_(ledgerKind, {
    id,
    deviceId,
    userId,
    date,
    type: expenseType,
    category: expenseCategory,
    amount: expenseAmount,
    paymentMethod: requireChoice_(expense.paymentMethod, ['Cash', 'Card', 'Transfer'], '付款方式无效。'),
    note: expense.note || '',
    createdBy: actor.displayName,
    createdAt: expenseCreatedAt,
    uploadedAt: toBusinessDateTime_(uploadedAt),
    machineNo: (findDevice_(userId, deviceId) || {}).machineNo || '',
    isTest: isTestUpload_(actor, payload) ? 'TRUE' : '',
    title: String(expenseType + (expenseCategory ? ' ' + expenseCategory : '')).trim(),
    income: incomeCol,
    expense: expenseCol,
    usd: fxCols.usd,
    thb: fxCols.thb,
    cny: fxCols.cny,
    hkd: fxCols.hkd,
    usdt: fxCols.usdt,
    recipient: actor.displayName,
  });
  bumpDailyUploadCount_(userId, deviceId);

  return { id, duplicate: false, uploadedAt: toBusinessDateTime_(uploadedAt) };
}

function uploadExpense_(payload) {
  return withScriptLock_(() => {
    const token = requireString_(payload.token, '缺少登录会话。');
    const actor = requireSessionUser_(token);
    const session = findRecord_(
      CONFIG.SESSIONS_SHEET,
      row => row.tokenHash === sha256_(token) && !row.revokedAt,
    );
    assertBillingAllowsSale_(actor, session && session.deviceId);
    assertDailyUploadRoom_(actor.id, session && session.deviceId);
    return commitExpenseUpload_(actor, session, payload.expense, payload);
  });
}

function uploadExpensesBatch_(payload) {
  return withScriptLock_(() => {
    const token = requireString_(payload.token, '缺少登录会话。');
    const actor = requireSessionUser_(token);
    const session = findRecord_(
      CONFIG.SESSIONS_SHEET,
      row => row.tokenHash === sha256_(token) && !row.revokedAt,
    );
    const expenses = Array.isArray(payload.expenses) ? payload.expenses : [];
    if (expenses.length === 0) {
      return { results: [], uploaded: 0 };
    }
    if (expenses.length > 20) {
      throw new Error('单次最多上传 20 笔支出。');
    }
    assertBillingAllowsSale_(actor, session && session.deviceId);
    assertDailyUploadRoom_(actor.id, session && session.deviceId);
    const results = [];
    let uploaded = 0;
    for (let i = 0; i < expenses.length; i++) {
      try {
        assertDailyUploadRoom_(actor.id, session && session.deviceId);
        const one = commitExpenseUpload_(actor, session, expenses[i], payload);
        results.push(one);
        if (!one.duplicate) {
          uploaded += 1;
        }
      } catch (err) {
        const msg = err && err.message ? String(err.message) : String(err);
        const expenseId = expenses[i] && expenses[i].id != null ? String(expenses[i].id) : '';
        results.push({ id: expenseId || undefined, error: msg });
        if (msg === '00316') {
          break;
        }
      }
    }
    return { results, uploaded };
  });
}

function uploadFxExchange_(payload) {
  return withScriptLock_(() => {
    const token = requireString_(payload.token, '缺少登录会话。');
    const actor = requireSessionUser_(token);
    const session = findRecord_(
      CONFIG.SESSIONS_SHEET,
      row => row.tokenHash === sha256_(token) && !row.revokedAt,
    );
    assertBillingAllowsSale_(actor, session && session.deviceId);
    assertDailyUploadRoom_(actor.id, session && session.deviceId);
    const exchange = payload.exchange;
    if (!exchange || typeof exchange !== 'object') {
      throw new Error('00703');
    }

    const id = requireString_(exchange.id, '换汇记录缺少 UUID。');
    ensureSheet_(getSpreadsheet_(), CONFIG.LEDGER_SHEET, LEDGER_HEADERS);
    const existing = findLedgerById_(id);
    if (existing) {
      return {
        id,
        duplicate: true,
        uploadedAt: existing.uploadedAt,
      };
    }

    const userId = requireString_(exchange.userId, '换汇记录缺少用户。');
    const deviceId = requireString_(exchange.deviceId, '换汇记录缺少设备。');
    if (userId !== actor.id || !session || deviceId !== session.deviceId) {
      throw new Error('00704');
    }

    const eventType = exchange.eventType === 'refund' ? 'refund' : 'exchange';
    if (eventType === 'refund') {
      const originalExchangeId = requireString_(exchange.originalExchangeId, '兑换退款缺少原兑换 UUID。');
      const original = findRecord_(CONFIG.LEDGER_SHEET, function (row) {
        return (
          ledgerKind_(row) === 'fx' &&
          row.id === originalExchangeId &&
          String(row.eventType || 'exchange').toLowerCase() !== 'refund' &&
          row.userId === userId
        );
      });
      if (!original) {
        throw new Error('兑换退款：找不到原兑换记录。');
      }
      const existingRefund = findRecord_(CONFIG.LEDGER_SHEET, function (row) {
        return (
          (ledgerKind_(row) === 'fx_refund' || String(row.eventType || '').toLowerCase() === 'refund') &&
          row.originalExchangeId === originalExchangeId &&
          String(row.fromCurrency || '')
        );
      });
      if (existingRefund) {
        throw new Error('兑换退款：该兑换已退款。');
      }
      requireString_(exchange.reason, '兑换退款缺少退款原因。');
    }

    const fromCurrency = String(requireString_(exchange.fromCurrency, '缺少兑出币种。')).toUpperCase();
    const toCurrency = String(requireString_(exchange.toCurrency, '缺少兑入币种。')).toUpperCase();
    if (fromCurrency === toCurrency) {
      throw new Error('兑出与兑入币种不能相同。');
    }

    const uploadedAt = nowIso_();
    const businessDate = requireString_(exchange.businessDate, '换汇记录缺少营业日。');
    const fromAmount = positiveNumber_(exchange.fromAmount, '兑出金额必须大于 0。');
    const toAmount = positiveNumber_(exchange.toAmount, '兑入金额必须大于 0。');
    const createdAt = toBusinessDateTime_(requireString_(exchange.createdAt, '换汇记录缺少创建时间。'));
    const fxKind = eventType === 'refund' ? 'fx_refund' : 'fx';
    const usd = fromCurrency === 'USD' ? fromAmount : toCurrency === 'USD' ? toAmount : '';
    const thb = fromCurrency === 'THB' ? fromAmount : toCurrency === 'THB' ? toAmount : '';
    const cny = fromCurrency === 'CNY' ? fromAmount : toCurrency === 'CNY' ? toAmount : '';
    appendLedger_(fxKind, {
      id,
      eventType,
      originalExchangeId: exchange.originalExchangeId || '',
      deviceId,
      userId,
      businessDate,
      fromCurrency,
      fromAmount,
      toCurrency,
      toAmount,
      fromRateToLak: exchange.fromRateToLak === '' || exchange.fromRateToLak == null
        ? ''
        : numberValue_(exchange.fromRateToLak, 0),
      toRateToLak: exchange.toRateToLak === '' || exchange.toRateToLak == null
        ? ''
        : numberValue_(exchange.toRateToLak, 0),
      rateSource: exchange.rateSource || '',
      note: exchange.note || '',
      reason: exchange.reason || '',
      createdBy: actor.displayName,
      createdAt,
      uploadedAt: toBusinessDateTime_(uploadedAt),
      machineNo: (findDevice_(userId, deviceId) || {}).machineNo || '',
      isTest: isTestUpload_(actor, payload) ? 'TRUE' : '',
      date: String(businessDate).substring(0, 10),
      title: (eventType === 'refund' ? 'FX refund ' : 'FX ') + fromCurrency + '→' + toCurrency,
      income: '',
      expense: '',
      recipient: actor.displayName,
      usd: usd,
      thb: thb,
      cny: cny,
    });
    bumpDailyUploadCount_(userId, deviceId);

    return { id, duplicate: false, uploadedAt: toBusinessDateTime_(uploadedAt) };
  });
}

function updateUserMenuStatsFromSale_(userId, items, multiplier) {
  const catalog = normalizeMenuSheet_({ bumpVersion: false, writeBack: false });
  const categoriesById = new Map(catalog.categories.map(category => [category.id, category]));
  const productsById = new Map(catalog.products.map(product => [product.id, product]));
  const quantitiesByGroupId = new Map();
  items.forEach(item => {
    const product = productsById.get(item.productId);
    const category = product ? categoriesById.get(product.categoryId) : null;
    if (!category) {
      return;
    }
    quantitiesByGroupId.set(
      category.groupId,
      (quantitiesByGroupId.get(category.groupId) || 0) + item.quantity * multiplier,
    );
  });

  const existingRecords = readRecords_(CONFIG.USER_MENU_SHEET).filter(record => record.userId === userId);
  const existingByGroupId = new Map(existingRecords.map(record => [record.groupId, record]));
  const now = nowIso_();
  quantitiesByGroupId.forEach((quantity, groupId) => {
    const existing = existingByGroupId.get(groupId);
    if (existing) {
      updateRecord_(CONFIG.USER_MENU_SHEET, existing._row, {
        salesQuantity: Math.max(0, numberValue_(existing.salesQuantity, 0) + quantity),
        updatedAt: now,
      });
      return;
    }
    appendRecord_(CONFIG.USER_MENU_SHEET, {
      userId,
      groupId,
      selected: false,
      salesQuantity: Math.max(0, quantity),
      updatedAt: now,
    });
  });
}

/**
 * Public entry: fill empty codes / groupCode / categoryCode on Menu sheet.
 * Run after hand-editing the sheet, or rely on getMenu auto-normalize.
 */
function normalizeMenuSheet() {
  return withScriptLock_(() => {
    const catalog = normalizeMenuSheet_({ bumpVersion: true, writeBack: true });
    const result = {
      ok: true,
      groups: catalog.groups.length,
      categories: catalog.categories.length,
      products: catalog.products.length,
      assignedCodes: catalog.assignedCodes,
      menuVersion: getAdminConfig_('MENU_VERSION'),
      message: 'Menu codes normalized. Sync menu in the App.',
    };
    Logger.log(JSON.stringify(result, null, 2));
    return result;
  });
}

function resetMenuSheet_(spreadsheet) {
  let sheet = spreadsheet.getSheetByName(CONFIG.MENU_SHEET);
  if (!sheet) {
    sheet = spreadsheet.insertSheet(CONFIG.MENU_SHEET);
  }
  sheet.clear();
  sheet.appendRow(MENU_HEADERS);
  sheet.setFrozenRows(1);
  return sheet;
}

function isLegacyMenuSheet_() {
  const sheet = getSpreadsheet_().getSheetByName(CONFIG.MENU_SHEET);
  if (!sheet || sheet.getLastRow() < 1) {
    return false;
  }
  const headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0].map(String);
  return headers.includes('recordType') && !headers.includes('group');
}

/**
 * Build API catalog from flat Menu rows; optionally write back auto codes.
 * options.writeBack — persist groupCode/categoryCode/code
 * options.bumpVersion — increment MENU_VERSION when codes were assigned
 */
function normalizeMenuSheet_(options) {
  const writeBack = !!(options && options.writeBack);
  const bumpVersion = !!(options && options.bumpVersion);
  if (isLegacyMenuSheet_()) {
    throw new Error('00403');
  }

  ensureSheet_(getSpreadsheet_(), CONFIG.MENU_SHEET, MENU_HEADERS);
  const rows = readRecords_(CONFIG.MENU_SHEET).filter(row => String(row.name || '').trim());
  const now = nowIso_();
  let assignedCodes = 0;

  const groupOrder = [];
  const groupByKey = new Map();
  rows.forEach(row => {
    const groupName = String(row.group || '').trim() || 'General';
    const key = groupName.toLowerCase();
    if (groupByKey.has(key)) {
      return;
    }
    groupOrder.push(key);
    groupByKey.set(key, {
      name: groupName,
      code: String(row.groupCode || '').trim().toLowerCase(),
      sortOrder: groupOrder.length - 1,
    });
  });

  const usedLetters = new Set(
    [...groupByKey.values()].map(group => group.code).filter(code => /^[a-z]$/.test(code)),
  );
  const nextLetter_ = () => {
    for (let i = 0; i < 26; i += 1) {
      const letter = String.fromCharCode(97 + i);
      if (!usedLetters.has(letter)) {
        usedLetters.add(letter);
        return letter;
      }
    }
    throw new Error('00404');
  };

  groupByKey.forEach(group => {
    if (/^[a-z]$/.test(group.code)) {
      return;
    }
    const mapped = MENU_DEFAULT_GROUP_LETTERS[group.name.toLowerCase()];
    if (mapped && !usedLetters.has(mapped)) {
      group.code = mapped;
      usedLetters.add(mapped);
      return;
    }
    if (mapped && usedLetters.has(mapped) && mapped === group.code) {
      return;
    }
    group.code = mapped && !usedLetters.has(mapped) ? mapped : nextLetter_();
  });

  const categoryOrder = [];
  const categoryByKey = new Map();
  rows.forEach(row => {
    const groupName = String(row.group || '').trim() || 'General';
    const group = groupByKey.get(groupName.toLowerCase());
    const categoryName = String(row.category || '').trim() || group.name;
    const key = `${group.code}::${categoryName.toLowerCase()}`;
    if (!categoryByKey.has(key)) {
      categoryOrder.push(key);
      categoryByKey.set(key, {
        groupId: group.code,
        name: categoryName,
        preferredCode: String(row.categoryCode || '').trim().toLowerCase(),
      });
      return;
    }
    const current = categoryByKey.get(key);
    if (!current.preferredCode) {
      current.preferredCode = String(row.categoryCode || '').trim().toLowerCase();
    }
  });

  const nextCategoryIndexByGroup = {};
  categoryOrder.forEach(key => {
    const category = categoryByKey.get(key);
    let code = category.preferredCode;
    if (!code || !new RegExp(`^${category.groupId}\\d+$`).test(code)) {
      const nextIndex = (nextCategoryIndexByGroup[category.groupId] || 0) + 1;
      nextCategoryIndexByGroup[category.groupId] = nextIndex;
      code = `${category.groupId}${nextIndex}`;
    } else {
      const match = code.match(new RegExp(`^${category.groupId}(\\d+)$`));
      if (match) {
        nextCategoryIndexByGroup[category.groupId] = Math.max(
          nextCategoryIndexByGroup[category.groupId] || 0,
          Number(match[1]),
        );
      }
    }
    category.id = code;
  });

  const usedProductCodes = new Set();
  const nextSeqByCategory = {};
  const collectExistingSeq_ = code => {
    const match = String(code || '')
      .toLowerCase()
      .match(/^([a-z]+\d+)(\d{6})$/);
    if (!match) {
      return;
    }
    nextSeqByCategory[match[1]] = Math.max(nextSeqByCategory[match[1]] || 0, Number(match[2]));
  };
  const allocSeqCode_ = categoryId => {
    const nextSeq = (nextSeqByCategory[categoryId] || 0) + 1;
    nextSeqByCategory[categoryId] = nextSeq;
    return `${categoryId}${String(nextSeq).padStart(6, '0')}`;
  };
  rows.forEach(row => collectExistingSeq_(row.code));

  const products = [];
  const rowPatches = [];
  rows.forEach((row, index) => {
    const active = !String(row.active || '').trim() || isTrue_(row.active);
    const deleted = isTrue_(row.deleted);
    const groupName = String(row.group || '').trim() || 'General';
    const group = groupByKey.get(groupName.toLowerCase());
    const categoryName = String(row.category || '').trim() || group.name;
    const category = categoryByKey.get(`${group.code}::${categoryName.toLowerCase()}`);
    const rawCode = String(row.code || '').trim();
    let code = rawCode.toLowerCase();
    let didAssign = false;

    if (!code) {
      code = allocSeqCode_(category.id);
      didAssign = true;
    } else if (new RegExp(`^${category.id}\\d{6}$`).test(code) || code.startsWith(category.id)) {
      // Already under this category (seq or serial).
    } else if (/^[a-z]+\d+$/.test(code) && /\d{6}$/.test(code)) {
      // Full coded id — keep stable even if category renamed.
    } else {
      code = `${category.id}${sanitizeMenuSerial_(rawCode)}`;
      didAssign = true;
    }

    while (usedProductCodes.has(code)) {
      code = allocSeqCode_(category.id);
      didAssign = true;
    }
    usedProductCodes.add(code);
    collectExistingSeq_(code);
    if (didAssign) {
      assignedCodes += 1;
    }

    if (active && !deleted) {
      products.push({
        id: code,
        categoryId: category.id,
        name: requireString_(row.name, `Menu 第 ${row._row} 行缺少名称。`),
        price: numberValue_(row.price, 0),
        imageUrl: row.imageUrl || '',
        note: row.note || '',
        sku: code,
        sortOrder: numberValue_(row.sortOrder, index),
        version: numberValue_(row.version, 1),
        updatedAt: row.updatedAt || now,
        requiresSettlement: isTrue_(row.requiresSettlement),
        supplierName: String(row.supplierName || '').trim(),
        supplierCost: numberValue_(row.supplierCost, 0),
      });
    }

    const needsWrite =
      String(row.groupCode || '').toLowerCase() !== group.code ||
      String(row.categoryCode || '').toLowerCase() !== category.id ||
      String(row.code || '').trim().toLowerCase() !== code ||
      String(row.group || '').trim() !== group.name ||
      String(row.category || '').trim() !== category.name;
    if (needsWrite) {
      rowPatches.push({
        row: row._row,
        values: {
          group: group.name,
          category: category.name,
          code,
          groupCode: group.code,
          categoryCode: category.id,
          updatedAt: now,
        },
      });
    }
  });

  if (writeBack && rowPatches.length > 0) {
    rowPatches.forEach(patch => updateRecord_(CONFIG.MENU_SHEET, patch.row, patch.values));
    if (bumpVersion || assignedCodes > 0) {
      const currentVersion = Number(getAdminConfig_('MENU_VERSION', false) || '1');
      setAdminConfig_('MENU_VERSION', String(currentVersion + 1), 'Menu 表最后修改版本');
    }
  }

  const groups = groupOrder.map((key, index) => {
    const group = groupByKey.get(key);
    return {
      id: group.code,
      name: group.name,
      sortOrder: index,
      version: numberValue_(getAdminConfig_('MENU_VERSION'), 1),
      updatedAt: now,
    };
  });
  const categories = categoryOrder.map((key, index) => {
    const category = categoryByKey.get(key);
    return {
      id: category.id,
      groupId: category.groupId,
      name: category.name,
      sortOrder: index,
      version: numberValue_(getAdminConfig_('MENU_VERSION'), 1),
      updatedAt: now,
    };
  });

  return {
    groups,
    categories,
    products,
    assignedCodes,
  };
}

function sanitizeMenuSerial_(value) {
  const serial = String(value || '')
    .trim()
    .toUpperCase()
    .replace(/[^A-Z0-9]/g, '');
  if (!serial) {
    throw new Error('00405');
  }
  return serial;
}

function upsertPendingDevice_(user, device, existing, p9Ok) {
  const now = nowIso_();
  const p9Match = p9Ok === false ? 'false' : p9Ok === true ? 'true' : String(existing && existing.p9Match || '');
  if (existing) {
    updateRecord_(CONFIG.DEVICES_SHEET, existing._row, {
      registrationId: existing.registrationId || Utilities.getUuid(),
      installId: device.installId || existing.installId || '',
      platform: device.platform,
      manufacturer: device.manufacturer,
      model: device.model,
      operatingSystem: device.operatingSystem,
      appVersion: device.appVersion,
      p9Match: p9Match || (isP9Device_(device) ? 'true' : 'false'),
      deviceStatus: 'pending',
      updatedAt: now,
    });
    return findDevice_(user.id, device.id);
  }

  const record = {
    id: Utilities.getUuid(),
    userId: user.id,
    phone: user.phone,
    deviceId: device.id,
    installId: device.installId || '',
    registrationId: Utilities.getUuid(),
    platform: device.platform,
    manufacturer: device.manufacturer,
    model: device.model,
    operatingSystem: device.operatingSystem,
    appVersion: device.appVersion,
    p9Match: p9Ok === false ? 'false' : 'true',
    approvalMarker: '',
    deviceStatus: 'pending',
    createdAt: now,
    updatedAt: now,
  };
  appendRecord_(CONFIG.DEVICES_SHEET, record);
  return findDevice_(user.id, device.id);
}

/** True if this user already has at least one approved POS device. */
function userHasApprovedDevice_(userId) {
  return countApprovedDevices_(userId) > 0;
}

/**
 * Approve an additional device only when under maxExtraDevices quota.
 */
function autoApproveAdditionalDevice_(user, device, p9Ok) {
  const result = approveDeviceUnderQuota_(user, device, p9Ok);
  if (!result.ok) {
    throw new Error(result.error || '已达设备上限。');
  }
  return result.record;
}

function autoApproveSuperAdminDevice_(user, device, p9Ok) {
  // Super-admin still goes through machineNo / primary / billing seat assignment.
  const result = approveDeviceUnderQuota_(user, device, p9Ok);
  if (!result.ok) {
    // Super-admin is not quota-limited in practice; force-approve if quota helper refuses.
    let record = findDevice_(user.id, device.id);
    record = upsertPendingDevice_(user, device, record, p9Ok);
    const machineNo = Number(record.machineNo) > 0 ? Number(record.machineNo) : nextMachineNoForUser_(user.id);
    const makePrimary = countApprovedDevices_(user.id) === 0;
    updateRecord_(CONFIG.DEVICES_SHEET, record._row, {
      approvalMarker: '',
      deviceStatus: 'approved',
      lastValidatedAt: nowIso_(),
      updatedAt: nowIso_(),
      p9Match: p9Ok === false ? 'false' : 'true',
      ownerUserId: user.id,
      machineNo: machineNo,
      isPrimaryDevice: makePrimary ? 'TRUE' : '',
    });
    if (typeof ensureBillingSeatForDevice_ === 'function') {
      try {
        ensureBillingSeatForDevice_(user, findDevice_(user.id, device.id));
      } catch (e) {}
    }
  }
}

/**
 * Sheet *** marker → approve via quota pipeline (machineNo / primary / billing seat).
 * Returns false if marker absent, or quota rejects (marker cleared, stays pending).
 */
function consumeApprovalMarker_(record) {
  if (String(record.approvalMarker).trim() !== CONFIG.APPROVAL_MARKER) {
    return false;
  }

  if (String(record.deviceStatus || '') === 'approved') {
    updateRecord_(CONFIG.DEVICES_SHEET, record._row, {
      approvalMarker: '',
      updatedAt: nowIso_(),
    });
    return true;
  }

  const isSuper = String(record.userId || '') === 'super-admin';
  const user = isSuper ? getSuperAdminPublicUser_() : findUserById_(record.userId);
  if (!user) {
    updateRecord_(CONFIG.DEVICES_SHEET, record._row, {
      approvalMarker: '',
      updatedAt: nowIso_(),
    });
    return false;
  }

  const device = {
    id: record.deviceId,
    installId: record.installId || '',
    platform: record.platform || '',
    manufacturer: record.manufacturer || '',
    model: record.model || 'Unknown',
    operatingSystem: record.operatingSystem || 'Unknown',
    appVersion: record.appVersion || 'Unknown',
  };
  const p9Ok = String(record.p9Match || '').toLowerCase() !== 'false';
  if (isSuper) {
    autoApproveSuperAdminDevice_(user, device, p9Ok);
    return true;
  }

  // *** is an explicit admin approve — never fail/clear just because quota is full.
  if (typeof forceApproveDevice_ === 'function') {
    const forced = forceApproveDevice_(toPublicUser_(user), device, p9Ok);
    return !!(forced && forced.ok);
  }
  const result = approveDeviceUnderQuota_(toPublicUser_(user), device, p9Ok);
  if (!result.ok) {
    updateRecord_(CONFIG.DEVICES_SHEET, record._row, {
      approvalMarker: '',
      updatedAt: nowIso_(),
    });
    return false;
  }
  return true;
}

function createSession_(user, device) {
  const token = `${Utilities.getUuid()}.${Utilities.getUuid()}.${Date.now()}`;
  const now = nowIso_();
  const expiresAt = addDaysIso_(getOfflineAuthDays_());
  appendRecord_(CONFIG.SESSIONS_SHEET, {
    tokenHash: sha256_(token),
    userId: user.id,
    deviceId: device.id,
    expiresAt,
    createdAt: now,
    lastValidatedAt: now,
    revokedAt: '',
  });

  return attachCompanySessionFields_(
    attachBillingIfAvailable_(
      {
        token,
        user,
        device,
        lastValidatedAt: now,
        expiresAt,
        supportWhatsapp: getAdminConfig_('SUPPORT_WHATSAPP', false),
        ...resolveMerchantProfile_(user),
      },
      user,
    ),
    user,
    device,
  );
}

function attachBillingIfAvailable_(sessionPayload, user) {
  if (typeof withBillingOnSession_ === 'function') {
    return withBillingOnSession_(sessionPayload, user);
  }
  return sessionPayload;
}

function requireSessionUser_(token) {
  const tokenHash = sha256_(requireString_(token, '缺少管理员会话。'));
  const session = findRecord_(CONFIG.SESSIONS_SHEET, row => row.tokenHash === tokenHash && !row.revokedAt);
  if (!session || new Date(session.expiresAt).getTime() < Date.now()) {
    throw new Error('00114');
  }

  if (session.userId === 'super-admin') {
    return CONFIG.ENABLE_BUILT_IN_TEST_SUPER_ADMIN
      ? getBuiltInSuperAdminPublicUser_()
      : getSuperAdminPublicUser_();
  }

  const user = findUserById_(session.userId);
  if (!isUserActive_(user)) {
    throw new Error('00115');
  }

  return toPublicUser_(user);
}

function initializeSuperAdmin_() {
  const properties = PropertiesService.getScriptProperties();
  if (getAdminConfig_('SUPER_ADMIN_PASSWORD_HASH', false)) {
    return;
  }

  const legacyPhone = properties.getProperty('SUPER_ADMIN_PHONE');
  const legacySalt = properties.getProperty('SUPER_ADMIN_PASSWORD_SALT');
  const legacyHash = properties.getProperty('SUPER_ADMIN_PASSWORD_HASH');
  if (legacyPhone && legacySalt && legacyHash) {
    setAdminConfig_('SUPER_ADMIN_PHONE', normalizePhone_(legacyPhone), '隐藏超级管理员账号');
    setAdminConfig_('SUPER_ADMIN_PASSWORD_SALT', legacySalt, '超级管理员密码盐');
    setAdminConfig_('SUPER_ADMIN_PASSWORD_HASH', legacyHash, '超级管理员密码哈希');
    properties.deleteProperty('SUPER_ADMIN_PHONE');
    properties.deleteProperty('SUPER_ADMIN_PASSWORD_SALT');
    properties.deleteProperty('SUPER_ADMIN_PASSWORD_HASH');
    return;
  }

  const phone = properties.getProperty('BOOTSTRAP_ADMIN_PHONE') || CONFIG.DEFAULT_SUPER_ADMIN_PHONE;
  const password = properties.getProperty('BOOTSTRAP_ADMIN_PASSWORD') || CONFIG.DEFAULT_SUPER_ADMIN_PASSWORD;
  writeSuperAdminCredentials_(phone, password);
  properties.deleteProperty('BOOTSTRAP_ADMIN_PHONE');
  properties.deleteProperty('BOOTSTRAP_ADMIN_PASSWORD');
}

/**
 * 3.0 测试版零配置登录。
 * 第一次用 99115753 / admin23 登录时，自动补齐认证所需表和默认配置；
 * 不要求先在 Apps Script 编辑器手动运行 setupLukicePos()。
 */
function ensureBuiltInSuperAdminAuthReady_() {
  const spreadsheet = getSpreadsheet_();
  ensureSheet_(spreadsheet, CONFIG.USERS_SHEET, USERS_HEADERS);
  ensureSheet_(spreadsheet, CONFIG.DEVICES_SHEET, DEVICES_HEADERS);
  const sessionsSheet = ensureSheet_(spreadsheet, CONFIG.SESSIONS_SHEET, SESSION_HEADERS);
  sessionsSheet.hideSheet();
  const adminConfigSheet = ensureSheet_(
    spreadsheet,
    CONFIG.ADMIN_CONFIG_SHEET,
    ADMIN_CONFIG_HEADERS,
  );
  adminConfigSheet.hideSheet();
  initializeAdminDefaults_();
}

/** 在编辑器运行，确认当前 Web App 绑的是哪张表、超管手机号是什么 */
function debugAuthConfig() {
  const spreadsheet = getSpreadsheet_();
  const admin = getSuperAdmin_();
  const result = {
    spreadsheetId: spreadsheet.getId(),
    spreadsheetUrl: spreadsheet.getUrl(),
    superAdminPhone: admin.phone,
    expectedPhone: CONFIG.DEFAULT_SUPER_ADMIN_PHONE,
    phoneMatchesDefault: admin.phone === CONFIG.DEFAULT_SUPER_ADMIN_PHONE,
  };
  Logger.log(JSON.stringify(result, null, 2));
  return result;
}

/**
 * 将超级管理员重置为默认测试账号 99115753 / admin23。
 * 在 Apps Script 编辑器中手动运行此函数即可，无需改 App。
 */
function resetSuperAdminToDefaults() {
  writeSuperAdminCredentials_(CONFIG.DEFAULT_SUPER_ADMIN_PHONE, CONFIG.DEFAULT_SUPER_ADMIN_PASSWORD);
  return {
    ok: true,
    phone: CONFIG.DEFAULT_SUPER_ADMIN_PHONE,
    message: '超级管理员已重置为默认账号，请使用 99115753 / admin23 登录（3.0 测试版可在任意设备直接登录）。',
  };
}

/**
 * 备用：编辑器改参运行。日常请用 AddMerchant.gs 菜单「添加商户」。
 * 不要在表格里手填 passwordHash。
 */
function createStaffUserInSheet() {
  const phone = '02012345678'; // ← 改成登录手机号
  const password = 'pass1234'; // ← 改成登录密码
  const displayName = '收银员A'; // ← 显示名
  // 留空则：特权号/默认店管=全部菜单，其他默认 d；也可手写 a1+b
  const allowedMenuPrefixes = '';

  const normalized = normalizePhone_(phone);
  const role = resolveRoleForNewUser_(normalized, 'staff'); // 默认店管号会强制 admin
  if (findUserByPhone_(normalized)) {
    throw new Error(`手机号已存在：${normalized}`);
  }
  if (String(password).length < 6) {
    throw new Error('00109');
  }
  if (role !== 'staff' && role !== 'admin') {
    throw new Error('00118');
  }

  const salt = randomSecret_();
  const now = nowIso_();
  const id = Utilities.getUuid();
  const prefixes = resolveAllowedMenuPrefixes_(normalized, allowedMenuPrefixes);
  appendRecord_(CONFIG.USERS_SHEET, {
    id,
    phone: normalized,
    displayName: String(displayName).trim() || normalized,
    role,
    passwordSalt: salt,
    passwordHash: hashPassword_(password, salt),
    userStatus: 'active',
    allowedMenuPrefixes: prefixes,
    createdAt: now,
    updatedAt: now,
  });

  return {
    ok: true,
    id,
    phone: normalized,
    displayName: String(displayName).trim() || normalized,
    role,
    allowedMenuPrefixes: prefixes,
    message: '已写入 Users。请用该手机号/密码在新机登录，并在 Devices.approvalMarker 填 *** 批准。',
  };
}

function writeSuperAdminCredentials_(phone, password) {
  const salt = randomSecret_();
  setAdminConfig_('SUPER_ADMIN_PHONE', normalizePhone_(phone), '隐藏超级管理员账号');
  setAdminConfig_('SUPER_ADMIN_PASSWORD_SALT', salt, '超级管理员密码盐');
  setAdminConfig_('SUPER_ADMIN_PASSWORD_HASH', hashPassword_(password, salt), '超级管理员密码哈希');
}

function getSuperAdmin_() {
  const phone = getAdminConfig_('SUPER_ADMIN_PHONE');
  const salt = getAdminConfig_('SUPER_ADMIN_PASSWORD_SALT');
  const passwordHash = getAdminConfig_('SUPER_ADMIN_PASSWORD_HASH');
  if (!phone || !salt || !passwordHash) {
    throw new Error('00119');
  }

  return { phone, salt, passwordHash };
}

function initializeAdminDefaults_() {
  // WhatsApp may be empty; empty string must not use required=true
  if (getAdminConfig_('SUPPORT_WHATSAPP', false) === '' && !findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'SUPPORT_WHATSAPP')) {
    setAdminConfig_('SUPPORT_WHATSAPP', '02059725770', 'WhatsApp shown after offline auth / subscription expires');
  }
  if (!getAdminConfig_('OFFLINE_AUTH_DAYS', false)) {
    setAdminConfig_('OFFLINE_AUTH_DAYS', '7', 'Offline days allowed after a successful online validation');
  }
  if (!getAdminConfig_('DAILY_UPLOAD_LIMIT', false)) {
    setAdminConfig_('DAILY_UPLOAD_LIMIT', '2000', 'Max uploads per user per device per UTC day');
  }
  if (!getAdminConfig_('MENU_VERSION', false)) {
    setAdminConfig_('MENU_VERSION', '1', 'Incremented whenever Menu sheet changes');
  }
  // 5.0 菜图：管理端上传 → Server/PG → push Sheet。不再写 Drive 图夹默认值。
  // Super-admin display name (used on receipts when that account is logged in)
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'SUPER_ADMIN_DISPLAY_NAME')) {
    setAdminConfig_(
      'SUPER_ADMIN_DISPLAY_NAME',
      CONFIG.DEFAULT_SUPER_ADMIN_DISPLAY_NAME,
      'Super-admin name on receipts (only when super-admin is logged in)',
    );
  }
  // Legacy keys — no longer override receipts; each login uses that user's displayName/phone.
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'MERCHANT_NAME')) {
    setAdminConfig_('MERCHANT_NAME', '', 'Deprecated: unused. Receipts use logged-in Users.displayName');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'MERCHANT_PHONE')) {
    setAdminConfig_('MERCHANT_PHONE', '', 'Deprecated: unused. Receipts use logged-in Users.phone');
  }
  // 5.0 in-app update (Drive LukicePOS-Releases-5.0). Blank until setupP9UpdateOnce().
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'P9_UPDATE_FOLDER_ID')) {
    setAdminConfig_(
      'P9_UPDATE_FOLDER_ID',
      '',
      'Drive folder LukicePOS-Releases-5.0 — run setupP9UpdateOnce()',
    );
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'P9_UPDATE_VERSION_NAME')) {
    setAdminConfig_('P9_UPDATE_VERSION_NAME', '', 'P9 latest versionName (auto from Drive folder if set)');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'P9_UPDATE_VERSION_CODE')) {
    setAdminConfig_('P9_UPDATE_VERSION_CODE', '0', 'P9 latest versionCode (auto from Drive folder if set)');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'P9_UPDATE_DRIVE_FILE_ID')) {
    setAdminConfig_('P9_UPDATE_DRIVE_FILE_ID', '', 'Google Drive file ID (auto from folder scan)');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'P9_UPDATE_NOTES')) {
    setAdminConfig_('P9_UPDATE_NOTES', '', 'P9 release notes shown in app');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'P9_UPDATE_FORCE')) {
    setAdminConfig_('P9_UPDATE_FORCE', 'false', 'If true, P9 must update before POS (use carefully)');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'P9_UPDATE_SHA256')) {
    setAdminConfig_('P9_UPDATE_SHA256', '', 'Optional lowercase hex SHA-256 of the APK');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'P9_DEVICE_ALLOWLIST')) {
    setAdminConfig_(
      'P9_DEVICE_ALLOWLIST',
      CONFIG.DEFAULT_P9_DEVICE_ALLOWLIST,
      'Comma-separated manufacturer/model keywords for P9 hardware (case-insensitive)',
    );
  }
  ensureDefaultShopAdmins_();
}

/**
 * 默认店管：写入 / 纠正 Users。
 * - 不存在 → 新建 admin，密码 DEFAULT_SHOP_ADMIN_PASSWORD（Aa123456），全菜单
 * - 已存在 → 强制 role=admin + 空前缀（不改已有密码）
 * 编辑器可单独运行；setup / initializeAdminDefaults_ 也会调用。
 */
function ensureDefaultShopAdmins_() {
  ensureSheet_(getSpreadsheet_(), CONFIG.USERS_SHEET, USERS_HEADERS);
  const password = String(CONFIG.DEFAULT_SHOP_ADMIN_PASSWORD || 'Aa123456');
  const specs = CONFIG.DEFAULT_SHOP_ADMINS || (CONFIG.DEFAULT_SHOP_ADMIN_PHONES || []).map(phone => ({
    phone,
    displayName: `Admin ${phone}`,
    posMode: 'retail',
  }));

  const created = [];
  const updated = [];
  const skipped = [];

  specs.forEach(spec => {
    const rawPhone = String((spec && spec.phone) || '').trim();
    if (!rawPhone) {
      return;
    }
    if (phonesMatch_(rawPhone, CONFIG.DEFAULT_SUPER_ADMIN_PHONE)) {
      skipped.push({ phone: rawPhone, reason: 'super_admin' });
      return;
    }

    let phone = rawPhone;
    try {
      phone = normalizePhone_(rawPhone);
    } catch (error) {
      skipped.push({ phone: rawPhone, reason: String(error) });
      return;
    }

    const displayName = String((spec && spec.displayName) || '').trim() || `Admin ${phone}`;
    const posMode =
      typeof normalizePosMode_ === 'function'
        ? normalizePosMode_(spec && spec.posMode)
        : 'retail';

    const user = findUserByPhone_(phone);
    if (!user) {
      const salt = randomSecret_();
      const now = nowIso_();
      const id = Utilities.getUuid();
      appendRecord_(CONFIG.USERS_SHEET, {
        id,
        phone,
        displayName,
        role: 'admin',
        passwordSalt: salt,
        passwordHash: hashPassword_(password, salt),
        userStatus: 'active',
        allowedMenuPrefixes: '',
        posMode,
        maxExtraDevices: 1,
        createdAt: now,
        updatedAt: now,
      });
      try {
        if (typeof onMerchantUserCreatedForBilling_ === 'function') {
          onMerchantUserCreatedForBilling_(
            { id, phone, displayName, role: 'admin' },
            { trialDays: 3650 },
          );
        }
      } catch (billingError) {
        // Billing optional
      }
      created.push(phone);
      return;
    }

    const patch = { updatedAt: nowIso_() };
    let dirty = false;
    if (String(user.role || '').trim() !== 'admin') {
      patch.role = 'admin';
      dirty = true;
    }
    if (String(user.allowedMenuPrefixes || '').trim() !== '') {
      patch.allowedMenuPrefixes = '';
      dirty = true;
    }
    if (String(user.userStatus || '').trim() !== 'active') {
      patch.userStatus = 'active';
      dirty = true;
    }
    if (!(Number(user.maxExtraDevices) > 0)) {
      patch.maxExtraDevices = 1;
      dirty = true;
    }
    if (dirty) {
      updateRecord_(CONFIG.USERS_SHEET, user._row, patch);
      updated.push(phone);
    } else {
      skipped.push({ phone, reason: 'ok' });
    }
  });

  const result = {
    ok: true,
    created,
    updated,
    skipped,
    defaultPassword: password,
    message:
      created.length || updated.length
        ? `默认店管已同步：新建 ${created.length}，纠正 ${updated.length}。新账号密码 ${password}`
        : `默认店管已存在且角色正确。新账号默认密码 ${password}`,
  };
  Logger.log(JSON.stringify(result, null, 2));
  return result;
}

/** @deprecated use ensureDefaultShopAdmins_ */
function ensurePrivilegedFullMenuPhones_() {
  ensureDefaultShopAdmins_();
}

/**
 * 新建用户菜单前缀：显式传入优先；否则特权号/默认店管=全部(空)，其余默认 d。
 * 管理员可稍后在 Users.allowedMenuPrefixes 手工改。
 */
function resolveAllowedMenuPrefixes_(phone, explicit) {
  const trimmed = explicit == null ? '' : String(explicit).trim();
  if (trimmed) {
    return trimmed;
  }
  let normalized = String(phone || '').trim();
  try {
    normalized = normalizePhone_(phone);
  } catch (error) {
    // keep raw
  }
  if (isFullMenuPhone_(normalized) || isDefaultShopAdminPhone_(normalized)) {
    return '';
  }
  return String(CONFIG.DEFAULT_MERCHANT_MENU_PREFIXES || 'd').trim() || 'd';
}

/** 新建时：默认店管号强制 admin。 */
function resolveRoleForNewUser_(phone, requestedRole) {
  if (isDefaultShopAdminPhone_(phone)) {
    return 'admin';
  }
  const role = String(requestedRole || 'staff').trim().toLowerCase();
  return role === 'admin' ? 'admin' : 'staff';
}

function isDefaultShopAdminPhone_(phone) {
  return (CONFIG.DEFAULT_SHOP_ADMIN_PHONES || []).some(entry => phonesMatch_(phone, entry));
}

function isFullMenuPhone_(phone) {
  return (CONFIG.FULL_MENU_PHONES || []).some(entry => phonesMatch_(phone, entry));
}

/**
 * Multi-platform update metadata from Drive folder (prefix by platform).
 * Request: { action, platform?, currentVersionCode? }
 * platform: android|p9|api22|v1|linux|ubuntu|win|phone|arm64|v7a
 */
function getAppUpdate_(payload) {
  const platform = String((payload && (payload.platform || payload.abi)) || 'android').trim().toLowerCase();
  const channelMeta =
    typeof resolveUpdateChannel_ === 'function' ? resolveUpdateChannel_(platform) : null;
  if (!channelMeta) {
    return {
      updateAvailable: false,
      forceUpdate: false,
      versionName: '',
      versionCode: 0,
      releaseNotes: '',
      driveFileId: '',
      downloadUrl: '',
      fileSize: 0,
      sha256: '',
      channel: '',
      artifactType: '',
    };
  }

  let versionName = '';
  let versionCode = 0;
  let driveFileId = '';
  let fileSize = 0;
  let releaseNotes = getAdminConfig_('P9_UPDATE_NOTES', false);
  const forceRaw = String(getAdminConfig_('P9_UPDATE_FORCE', false) || 'false').trim().toLowerCase();
  const forceUpdate = forceRaw === 'true' || forceRaw === '1' || forceRaw === 'yes';
  var shaKey =
    channelMeta.channel === 'p9'
      ? 'P9_UPDATE_SHA256'
      : channelMeta.channel === 'android'
        ? 'ANDROID_UPDATE_SHA256'
        : '';
  const sha256 = shaKey ? String(getAdminConfig_(shaKey, false) || '').trim().toLowerCase() : '';

  // Drive 5.0 folder scan only. Do not fall back to AdminConfig FILE_ID (could be 4.0 cache).
  if (typeof resolveReleaseForUpdate_ === 'function') {
    try {
      const release = resolveReleaseForUpdate_(channelMeta);
      if (release && release.versionCode > 0 && release.driveFileId) {
        versionName = release.versionName || '';
        versionCode = Number(release.versionCode) || 0;
        driveFileId = release.driveFileId;
        fileSize = Number(release.fileSize) || 0;
        if (!releaseNotes || channelMeta.channel !== 'android') {
          releaseNotes = release.fileName || releaseNotes || '';
        }
      }
    } catch (error) {
      Logger.log('getAppUpdate_ folder scan: ' + error);
    }
  }

  const currentVersionCode = Number(
    payload && payload.currentVersionCode != null ? payload.currentVersionCode : 0,
  );
  const hasRelease = Number.isFinite(versionCode) && versionCode > 0 && !!driveFileId;
  const updateAvailable =
    hasRelease && Number.isFinite(currentVersionCode) && currentVersionCode < versionCode;

  if (driveFileId && !(fileSize > 0)) {
    try {
      const file = DriveApp.getFileById(driveFileId);
      fileSize = Number(file.getSize()) || 0;
    } catch (error) {
      fileSize = 0;
    }
  }

  const downloadUrl = driveFileId
    ? `https://drive.usercontent.google.com/download?id=${encodeURIComponent(driveFileId)}&export=download&confirm=t`
    : '';

  return {
    updateAvailable: !!updateAvailable,
    forceUpdate: !!updateAvailable && forceUpdate,
    versionName: versionName || '',
    versionCode: Number.isFinite(versionCode) ? versionCode : 0,
    releaseNotes: releaseNotes || '',
    driveFileId: driveFileId || '',
    downloadUrl,
    fileSize,
    sha256: channelMeta.artifactType === 'apk' ? sha256 : '',
    channel: channelMeta.channel,
    artifactType: channelMeta.artifactType,
  };
}

/** 5.0：菜图走管理端上传 → PG → push Sheet。不再扫 Drive。 */
function syncProductImagesApi_(payload) {
  throw new Error('01006');
}

/**
 * Full Menu sheet rows for regenerating MenuSeed.gs (no login; ops export).
 * POST { action: 'exportMenuSeed' }
 */
function exportMenuSeedApi_(payload) {
  throw new Error('01006');
  ensureSheet_(getSpreadsheet_(), CONFIG.MENU_SHEET, MENU_HEADERS);
  const rows = readRecords_(CONFIG.MENU_SHEET).map(function (row) {
    return {
      group: String(row.group || ''),
      category: String(row.category || ''),
      name: String(row.name || ''),
      price: String(row.price ?? ''),
      code: String(row.code || ''),
      note: String(row.note || ''),
      imageUrl: String(row.imageUrl || ''),
      sortOrder: String(row.sortOrder ?? '0'),
      active: (isTrue_(row.active) || !String(row.active || '').trim()) ? 'TRUE' : 'FALSE',
      deleted: isTrue_(row.deleted) ? 'TRUE' : 'FALSE',
      groupCode: String(row.groupCode || ''),
      categoryCode: String(row.categoryCode || ''),
      version: String(row.version || '1'),
      updatedAt: String(row.updatedAt || ''),
    };
  });
  return {
    ok: true,
    count: rows.length,
    menuVersion: getAdminConfig_('MENU_VERSION', false) || '',
    rows: rows,
  };
}

/**
 * Upsert Admin a2* SKUs from MenuSeed (bilingual names etc.) into Menu sheet.
 * POST { action: 'syncAdminServicesMenu' }
 */
function syncAdminServicesMenuApi_(payload) {
  throw new Error('01006');
}

/** POST { action: 'syncThaiMenu' } — 5.0 disabled; use admin menu push. */
function syncThaiMenuApi_(payload) {
  throw new Error('01006');
}

/** POST { action: 'syncSichuanMenu' } — upsert Sichuan (k*) dishes. */
function syncSichuanMenuApi_(payload) {
  throw new Error('01006');
}

/** POST { action: 'syncBeveragesMenu' } — 5.0 disabled; use admin menu push. */
function syncBeveragesMenuApi_(payload) {
  throw new Error('01006');
}

/** POST { action: 'syncAllMenuFromSeed' } — 5.0 disabled; use admin menu push. */
function syncAllMenuFromSeedApi_(payload) {
  throw new Error('01006');
}

/**
 * Receipt merchant block = currently logged-in account only.
 * - Staff/admin: Users.displayName + Users.phone
 * - Super-admin: SUPER_ADMIN_DISPLAY_NAME + SUPER_ADMIN_PHONE
 * AdminConfig MERCHANT_* is ignored (was a shop-wide override that hid per-merchant names).
 */
function resolveMerchantProfile_(user) {
  const userName = String((user && (user.displayName || user.phone)) || '').trim();
  const userPhone = String((user && user.phone) || '').trim();
  return {
    merchantName: userName,
    merchantPhone: userPhone,
  };
}

function getOfflineAuthDays_() {
  const days = Number(getAdminConfig_('OFFLINE_AUTH_DAYS'));
  if (!Number.isInteger(days) || days < 1 || days > 30) {
    throw new Error('00120');
  }
  return days;
}

function getAdminConfig_(key, required = true) {
  const record = findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === key);
  const value = record ? String(record.value || '').trim() : '';
  if (required && !value) {
    throw new Error(`AdminConfig 缺少 ${key}。`);
  }
  return value;
}

function setAdminConfig_(key, value, description) {
  const existing = findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === key);
  const record = {
    key,
    value,
    description,
    updatedAt: nowIso_(),
  };
  if (existing) {
    updateRecord_(CONFIG.ADMIN_CONFIG_SHEET, existing._row, record);
    return;
  }
  appendRecord_(CONFIG.ADMIN_CONFIG_SHEET, record);
}

function protectAdminConfig_(sheet) {
  const existing = sheet.getProtections(SpreadsheetApp.ProtectionType.SHEET);
  const protection = existing.length > 0 ? existing[0] : sheet.protect();
  protection.setDescription('Lukice POS 管理员机密配置');
  protection.setWarningOnly(false);
  const effectiveUser = Session.getEffectiveUser();
  protection.addEditor(effectiveUser);
  protection.getEditors().forEach(editor => {
    if (editor.getEmail() !== effectiveUser.getEmail()) {
      protection.removeEditor(editor);
    }
  });
}

function getSuperAdminPublicUser_() {
  const admin = getSuperAdmin_();
  const displayName =
    String(getAdminConfig_('SUPER_ADMIN_DISPLAY_NAME', false) || '').trim() ||
    CONFIG.DEFAULT_SUPER_ADMIN_DISPLAY_NAME;
  return {
    id: 'super-admin',
    phone: admin.phone,
    displayName,
    role: 'super_admin',
    // Super admin always has full menu access (empty whitelist = unrestricted).
    allowedMenuPrefixes: '',
  };
}

function getBuiltInSuperAdminPublicUser_() {
  return {
    id: 'super-admin',
    phone: CONFIG.DEFAULT_SUPER_ADMIN_PHONE,
    displayName: CONFIG.DEFAULT_SUPER_ADMIN_DISPLAY_NAME,
    role: 'super_admin',
    allowedMenuPrefixes: '',
  };
}

function touchDevice_(record, device, p9Ok) {
  const patch = {
    installId: device.installId || record.installId || '',
    platform: device.platform,
    manufacturer: device.manufacturer,
    model: device.model,
    operatingSystem: device.operatingSystem,
    appVersion: device.appVersion,
    lastValidatedAt: nowIso_(),
    updatedAt: nowIso_(),
  };
  if (p9Ok === true || p9Ok === false) {
    patch.p9Match = p9Ok ? 'true' : 'false';
  }
  updateRecord_(CONFIG.DEVICES_SHEET, record._row, patch);
  // Migrate legacy account seat → per-device seat on every successful touch.
  if (typeof ensureBillingSeatForDevice_ === 'function' && record.userId && record.userId !== 'super-admin') {
    try {
      const user = findUserById_(record.userId);
      if (user) {
        ensureBillingSeatForDevice_(user, findDevice_(record.userId, record.deviceId) || record);
      }
    } catch (e) {}
  }
}

function findOrCreateVip_() {
  throw new Error('01006');
}

function resolveVip_() {
  throw new Error('01006');
}

function listVips_() {
  throw new Error('01006');
}

function updateVip_() {
  throw new Error('01006');
}

function requireAdminUser_(token) {
  const actor = requireSessionUser_(token);
  if (!['super_admin', 'admin'].includes(actor.role)) {
    throw new Error('00806');
  }
  return actor;
}

function requireDeviceRecord_(id) {
  const deviceId = requireString_(id, '缺少设备记录编号。');
  const device = findRecord_(CONFIG.DEVICES_SHEET, row => row.id === deviceId);
  if (!device) {
    throw new Error('00807');
  }
  return device;
}

function toManagedDevice_(record) {
  if (!record) {
    throw new Error('00807');
  }

  return {
    id: record.id,
    userId: record.userId,
    phone: record.phone || '',
    deviceId: record.deviceId,
    registrationId: record.registrationId || '',
    platform: record.platform || '',
    manufacturer: record.manufacturer || '',
    model: record.model || '',
    operatingSystem: record.operatingSystem || '',
    appVersion: record.appVersion || '',
    p9Match: isTrue_(record.p9Match) || String(record.p9Match || '').toLowerCase() === 'true',
    status: record.deviceStatus || 'pending',
    lastValidatedAt: record.lastValidatedAt || '',
    createdAt: record.createdAt || '',
    updatedAt: record.updatedAt || '',
  };
}

function findUserByPhone_(phone) {
  let target = String(phone || '').trim();
  try {
    target = normalizePhone_(phone);
  } catch (error) {
    // keep raw
  }
  return findRecord_(CONFIG.USERS_SHEET, row => phonesMatch_(row.phone, target));
}

function findUserById_(id) {
  return findRecord_(CONFIG.USERS_SHEET, row => row.id === id);
}

function findDevice_(userId, deviceId) {
  return findRecord_(CONFIG.DEVICES_SHEET, row => row.userId === userId && row.deviceId === deviceId);
}

function deviceHardwareKey_(platform, manufacturer, model) {
  return [platform, manufacturer, model]
    .map(function (v) {
      return String(v || '')
        .trim()
        .toLowerCase();
    })
    .join('|');
}

function reusableDeviceRank_(row) {
  var n = 0;
  var st = String((row && row.deviceStatus) || '')
    .trim()
    .toLowerCase();
  if (st === 'approved') n += 50;
  else if (st === 'pending') n += 20;
  else if (st === 'disabled' || st === 'locked') n += 10;
  if (isTruthyFlag_(row && row.isPrimaryDevice)) n += 10;
  return n;
}

function pickReusableDeviceRow_(rows) {
  if (!rows || !rows.length) return null;
  return rows.slice().sort(function (a, b) {
    return reusableDeviceRank_(b) - reusableDeviceRank_(a);
  })[0];
}

/**
 * Same account + same install (or the only same-model machine) → keep that Devices row.
 * APK upgrade must not create a second seat.
 */
function findReusableDeviceRow_(userId, device) {
  var uid = String(userId || '').trim();
  var newId = String((device && device.id) || '').trim();
  var iid = String((device && device.installId) || '').trim();
  if (!uid || !newId) return null;
  var rows = readRecords_(CONFIG.DEVICES_SHEET).filter(function (row) {
    return String(row.userId || '').trim() === uid && !isPlaceholderDeviceId_(row.deviceId);
  });
  if (iid) {
    var byInstall = rows.filter(function (row) {
      return String(row.installId || '').trim() === iid;
    });
    var hit = pickReusableDeviceRow_(byInstall);
    if (hit) return hit;
  }
  var hw = deviceHardwareKey_(device.platform, device.manufacturer, device.model);
  if (!hw || hw === '||') return null;
  var sameHw = rows.filter(function (row) {
    var st = String(row.deviceStatus || '')
      .trim()
      .toLowerCase();
    if (st !== 'approved' && st !== 'pending') return false;
    return deviceHardwareKey_(row.platform, row.manufacturer, row.model) === hw;
  });
  if (sameHw.length !== 1) return null;
  var oldIid = String(sameHw[0].installId || '').trim();
  if (oldIid && iid && oldIid !== iid) return null;
  return sameHw[0];
}

function migrateDeviceIdRefs_(userId, oldId, newId) {
  var uid = String(userId || '').trim();
  var from = String(oldId || '').trim();
  var to = String(newId || '').trim();
  if (!uid || !from || !to || from === to) return;
  var now = nowIso_();
  readRecords_(CONFIG.SESSIONS_SHEET).forEach(function (session) {
    if (String(session.userId || '') !== uid) return;
    if (String(session.deviceId || '') !== from) return;
    if (session.revokedAt) return;
    updateRecord_(CONFIG.SESSIONS_SHEET, session._row, { deviceId: to, lastValidatedAt: now });
  });
}

function collapseSiblingInstallRows_(userId, installId, keepDeviceId) {
  var uid = String(userId || '').trim();
  var iid = String(installId || '').trim();
  var keep = String(keepDeviceId || '').trim();
  if (!uid || !iid || !keep) return 0;
  var now = nowIso_();
  var n = 0;
  readRecords_(CONFIG.DEVICES_SHEET).forEach(function (row) {
    if (String(row.userId || '').trim() !== uid) return;
    if (String(row.installId || '').trim() !== iid) return;
    if (String(row.deviceId || '').trim() === keep) return;
    var st = String(row.deviceStatus || '')
      .trim()
      .toLowerCase();
    if (st !== 'approved' && st !== 'pending') return;
    updateRecord_(CONFIG.DEVICES_SHEET, row._row, {
      deviceStatus: 'revoked',
      isPrimaryDevice: '',
      approvalMarker: '',
      updatedAt: now,
    });
    n += 1;
  });
  return n;
}

function rebindDeviceFingerprint_(record, device, p9Ok) {
  var oldId = String((record && record.deviceId) || '');
  var newId = String((device && device.id) || '');
  var now = nowIso_();
  var patch = {
    deviceId: newId,
    installId: (device && device.installId) || record.installId || '',
    platform: (device && device.platform) || record.platform || '',
    manufacturer: (device && device.manufacturer) || record.manufacturer || '',
    model: (device && device.model) || record.model || '',
    operatingSystem: (device && device.operatingSystem) || record.operatingSystem || '',
    appVersion: (device && device.appVersion) || record.appVersion || '',
    lastValidatedAt: now,
    updatedAt: now,
  };
  if (p9Ok === true || p9Ok === false) {
    patch.p9Match = p9Ok ? 'true' : 'false';
  }
  updateRecord_(CONFIG.DEVICES_SHEET, record._row, patch);
  migrateDeviceIdRefs_(record.userId, oldId, newId);
  return findDevice_(record.userId, newId);
}

/** Reuse the old Devices row when APK upgrade changes the hashed deviceId. */
function adoptDeviceFingerprint_(user, device, p9Ok) {
  var uid = user && user.id;
  var newId = String((device && device.id) || '').trim();
  if (!uid || !newId) return null;
  var exact = findDevice_(uid, newId);
  var reusable = findReusableDeviceRow_(uid, device);
  if (!reusable) return exact;
  var st = String(reusable.deviceStatus || '')
    .trim()
    .toLowerCase();
  if (st === 'rejected' || st === 'revoked') return exact;
  var reusableId = String(reusable.deviceId || '').trim();
  if (reusableId === newId) {
    if (device) touchDevice_(reusable, device, p9Ok);
    collapseSiblingInstallRows_(uid, device && device.installId, newId);
    return findDevice_(uid, newId) || reusable;
  }
  if (exact && String(exact.id) !== String(reusable.id)) {
    updateRecord_(CONFIG.DEVICES_SHEET, exact._row, {
      deviceStatus: 'revoked',
      deviceId: 'revoked:' + String(exact.deviceId || '') + ':' + String(exact.id || ''),
      isPrimaryDevice: '',
      approvalMarker: '',
      updatedAt: nowIso_(),
    });
  }
  var rebound = rebindDeviceFingerprint_(reusable, device, p9Ok);
  collapseSiblingInstallRows_(uid, device && device.installId, newId);
  return rebound || findDevice_(uid, newId);
}

function toPublicUser_(user) {
  if (!isUserActive_(user)) {
    return null;
  }

  const role = user.role || 'staff';
  const isSuperAdmin = role === 'super_admin' || user.id === 'super-admin';
  return {
    id: user.id,
    phone: user.phone,
    displayName: user.displayName || user.phone,
    role,
    // Super admin: always unrestricted. Others: sheet whitelist (empty = all).
    allowedMenuPrefixes: isSuperAdmin ? '' : String(user.allowedMenuPrefixes || '').trim(),
    // Missing / blank → retail. restaurant stays restaurant. Custom cashier keys pass through.
    posMode: normalizePosMode_(user.posMode),
    ownerUserId: String(user.ownerUserId || ''),
    jobTitle: typeof normalizeJobTitle_ === 'function' ? normalizeJobTitle_(user.jobTitle) : String(user.jobTitle || ''),
    maxExtraDevices: maxExtraDevicesOf_(user),
    maxExtraStaff: maxExtraStaffOf_(user),
    uiLocale: String(user.uiLocale || '').trim(),
  };
}

function normalizePosMode_(raw) {
  const mode = String(raw || '').trim().toLowerCase();
  if (!mode) {
    return 'retail';
  }
  if (mode === 'restaurant') {
    return 'restaurant';
  }
  if (mode === 'retail') {
    return 'retail';
  }
  // Custom cashier mode key (e.g. cm…). Merchant APK unknown → retail. Do not coerce to retail here.
  if (/^[a-z0-9_-]{1,32}$/.test(mode)) {
    return mode;
  }
  return 'retail';
}

/**
 * Parse "a1+b" / "a1,b" / "a1 b" into lowercase prefixes.
 * Empty list means unrestricted (all menu).
 */
function parseMenuPrefixes_(raw) {
  return String(raw || '')
    .split(/[+,\s]+/)
    .map(value => String(value || '').trim().toLowerCase())
    .filter(Boolean);
}

function menuCodeMatchesPrefix_(code, prefix) {
  const normalizedCode = String(code || '').trim().toLowerCase();
  const normalizedPrefix = String(prefix || '').trim().toLowerCase();
  if (!normalizedCode || !normalizedPrefix) {
    return false;
  }
  return normalizedCode === normalizedPrefix || normalizedCode.startsWith(normalizedPrefix);
}

function isPosAdminUser_(user) {
  if (!user) {
    return false;
  }
  const role = String(user.role || '').trim().toLowerCase();
  return role === 'super_admin' || role === 'pos_admin' || user.id === 'super-admin';
}

function prefixListHasAllDishes_(prefixes) {
  if (!prefixes || !prefixes.length) {
    return true;
  }
  return prefixes.some(p => p === '*' || p === 'all' || p === '__all__');
}

/** Super / POS admin always; empty or ALL = all dish codes (not FX). */
function isUnrestrictedMenuUser_(user) {
  if (!user) {
    return false;
  }
  if (isPosAdminUser_(user)) {
    return true;
  }
  return prefixListHasAllDishes_(parseMenuPrefixes_(user.allowedMenuPrefixes));
}

/**
 * Entire General group (`a` / `a1` / `a2` / `a1000001`…).
 * Not granted by empty whitelist; bare unrelated prefixes do not unlock.
 * Two-letter scopes like `aa` are NOT matched.
 */
function isAdminOnlyMenuCode_(code) {
  const normalized = String(code || '').trim().toLowerCase();
  return /^a(\d|$)/.test(normalized);
}

/** Independent FX menu code `x`. Empty / ALL dish whitelist does not grant it. */
function isFxMenuCode_(code) {
  const normalized = String(code || '').trim().toLowerCase();
  return /^x(\d|$)/.test(normalized);
}

function userAllowsFx_(user) {
  if (!user) {
    return false;
  }
  if (isPosAdminUser_(user)) {
    return true;
  }
  return parseMenuPrefixes_(user.allowedMenuPrefixes).some(prefix => isFxMenuCode_(prefix));
}

function userAllowsMenuCode_(user, code) {
  if (!user) {
    return false;
  }
  if (isPosAdminUser_(user)) {
    return true;
  }
  if (isFxMenuCode_(code)) {
    return userAllowsFx_(user);
  }
  if (isAdminOnlyMenuCode_(code)) {
    const prefixes = parseMenuPrefixes_(user.allowedMenuPrefixes);
    const role = String(user.role || '').trim().toLowerCase();
    // Shop admin + empty/ALL → General. Explicit l+j (no `a`) → no General.
    if (role === 'admin' && prefixListHasAllDishes_(prefixes)) {
      return true;
    }
    return prefixes.some(
      prefix => isAdminOnlyMenuCode_(prefix) && menuCodeMatchesPrefix_(code, prefix),
    );
  }
  if (isUnrestrictedMenuUser_(user)) {
    return true;
  }
  const prefixes = parseMenuPrefixes_(user.allowedMenuPrefixes);
  return prefixes.some(prefix => menuCodeMatchesPrefix_(code, prefix));
}

/**
 * Sheet prefixes authorize products/categories. L1 group ids (`j` = restaurant
 * cashier type) are parents, not grants.
 */
function menuParentGroupIds_(user, catalog) {
  const products = (catalog && catalog.products) || [];
  const categories = (catalog && catalog.categories) || [];
  const categoryIds = new Set(
    products.filter(p => userAllowsMenuCode_(user, p.id)).map(p => p.categoryId).filter(Boolean),
  );
  categories.forEach(c => {
    if (c && c.id && userAllowsMenuCode_(user, c.id)) {
      categoryIds.add(c.id);
    }
  });
  const parentIds = new Set();
  categories.forEach(c => {
    if (c && categoryIds.has(c.id) && c.groupId) {
      parentIds.add(c.groupId);
    }
  });
  return parentIds;
}

function buildApprovalQrPayload_(record) {
  return JSON.stringify({
    v: 1,
    k: 'a',
    p: String((record && record.phone) || '').trim(),
    d: String((record && record.deviceId) || '').trim(),
    r: String((record && record.registrationId) || '').trim(),
  });
}

function toRegistration_(record, message) {
  return {
    registrationId: record.registrationId,
    phone: record.phone,
    deviceId: record.deviceId,
    status: record.deviceStatus || 'pending',
    message,
    approvalQr: buildApprovalQrPayload_(record),
  };
}

function validateDevice_(device) {
  if (!device || typeof device !== 'object') {
    throw new Error('00808');
  }

  return {
    id: requireString_(device.id, '缺少设备编号。'),
    installId: requireString_(device.installId, '缺少安装编号。'),
    platform: requireString_(device.platform, '缺少设备平台。'),
    manufacturer: String(device.manufacturer || 'Unknown'),
    model: String(device.model || 'Unknown'),
    operatingSystem: String(device.operatingSystem || 'Unknown'),
    appVersion: String(device.appVersion || 'Unknown'),
  };
}

function assertNotLiveSpreadsheetId_(spreadsheetId) {
  const id = String(spreadsheetId || '').trim();
  if (!id) return;
  if (id === CONFIG.LIVE_40_SPREADSHEET_ID || id === CONFIG.LIVE_20_SPREADSHEET_ID) {
    throw new Error('5.0 GAS refused live 2.0/4.0 spreadsheet ' + id);
  }
}

/**
 * 自动解析 Spreadsheet：
 * 1) 脚本属性里已有 SPREADSHEET_ID（拒绝 2.0/4.0 现网 id）
 * 2) 从表格打开的绑定脚本 → getActiveSpreadsheet
 * 3) DEFAULT_SPREADSHEET_ID（5.0 表）
 * 4) Drive 里名为「Lukice POS 5.0」的表格（不搜「Lukice POS」，避免命中 4.0）
 * 5) 以上都没有 → 自动新建并写入 SPREADSHEET_ID
 */
function getSpreadsheet_() {
  const properties = PropertiesService.getScriptProperties();
  const savedId = properties.getProperty('SPREADSHEET_ID');
  if (savedId) {
    try {
      assertNotLiveSpreadsheetId_(savedId);
      return SpreadsheetApp.openById(savedId);
    } catch (error) {
      properties.deleteProperty('SPREADSHEET_ID');
      if (String(error && error.message || '').indexOf('refused live') >= 0) {
        throw error;
      }
    }
  }

  const active = SpreadsheetApp.getActiveSpreadsheet();
  if (active) {
    assertNotLiveSpreadsheetId_(active.getId());
    rememberSpreadsheetId_(active.getId());
    return active;
  }

  const fallbackId = String(CONFIG.DEFAULT_SPREADSHEET_ID || '').trim();
  if (fallbackId) {
    try {
      assertNotLiveSpreadsheetId_(fallbackId);
      const fallback = SpreadsheetApp.openById(fallbackId);
      rememberSpreadsheetId_(fallback.getId());
      return fallback;
    } catch (error) {
      // fall through
    }
  }

  const existing = findSpreadsheetByName_('Lukice POS 5.0');
  if (existing) {
    assertNotLiveSpreadsheetId_(existing.getId());
    rememberSpreadsheetId_(existing.getId());
    return existing;
  }

  const created = SpreadsheetApp.create('Lukice POS 5.0');
  rememberSpreadsheetId_(created.getId());
  Logger.log('已自动创建 Spreadsheet：%s', created.getUrl());
  return created;
}

function rememberSpreadsheetId_(spreadsheetId) {
  PropertiesService.getScriptProperties().setProperty('SPREADSHEET_ID', spreadsheetId);
}

function findSpreadsheetByName_(name) {
  const files = DriveApp.getFilesByName(name);
  while (files.hasNext()) {
    const file = files.next();
    if (file.getMimeType() === MimeType.GOOGLE_SHEETS) {
      return SpreadsheetApp.openById(file.getId());
    }
  }
  return null;
}

/** 在编辑器运行，查看当前自动绑定的表格 ID / 链接 */
function showLinkedSpreadsheet() {
  const spreadsheet = getSpreadsheet_();
  const result = {
    spreadsheetId: spreadsheet.getId(),
    spreadsheetUrl: spreadsheet.getUrl(),
  };
  Logger.log(JSON.stringify(result, null, 2));
  return result;
}

function ensureSheet_(spreadsheet, name, headers) {
  let sheet = spreadsheet.getSheetByName(name);
  if (!sheet) {
    try {
      sheet = spreadsheet.insertSheet(name);
    } catch (insertErr) {
      sheet = spreadsheet.getSheetByName(name);
      if (!sheet) {
        throw insertErr;
      }
    }
  }

  if (sheet.getLastRow() === 0) {
    sheet.appendRow(headers);
    sheet.setFrozenRows(1);
  } else {
    const existingHeaders = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
    headers
      .filter(header => !existingHeaders.includes(header))
      .forEach(header => sheet.getRange(1, sheet.getLastColumn() + 1).setValue(header));
  }

  return sheet;
}

/**
 * 3.0 测试用：清空业务流水，保留菜单 / 用户 / 设备 / 配置 / WhatsApp 收件人。
 * 菜单：Lukice POS → 高级 → 清空测试业务数据（保留菜单/用户）
 * 注意：不会改 WhatsApp 发送逻辑或触发器；也不会删 Ubuntu 本地 SQLite。
 */
function clearTestBusinessData() {
  const ui = SpreadsheetApp.getUi();
  const answer = ui.alert(
    '清空测试业务数据',
    [
      '将清空以下数据（只留表头）：',
      'Ledger（销售/支出/结算/换汇）',
      '_Sessions / _PosAudit',
      '',
      '保留：Menu、Users、Devices、AdminConfig、_UserMenu、Billing。',
      '',
      '不会改动 WhatsApp 发送设置或触发器。',
      '重要：App / Ubuntu 本地库不会自动清空；若不删本地库，联网后会把旧销售重新上传到表。',
      'Ubuntu 本地库需另删 ~/.local/share/com.lukice.pos.v4/lukice_pos_v4.db',
      'P9/Android：清除应用数据或卸载重装，再登录。',
      '',
      '确定继续？',
    ].join('\n'),
    ui.ButtonSet.YES_NO,
  );
  if (answer !== ui.Button.YES) {
    return { ok: false, cancelled: true };
  }

  const result = clearTestBusinessData_();
  ui.alert(
    '清空完成\n\n已处理：\n' +
      (result.cleared.length ? result.cleared.join('\n') : '(无)') +
      (result.missing.length ? '\n\n表不存在（已跳过）：\n' + result.missing.join('\n') : '') +
      '\n\n请同时删除设备本地数据库，否则旧单会再次上传。',
  );
  return result;
}

/** @returns {{ok:boolean, cleared:string[], missing:string[]}} */
function clearTestBusinessData_() {
  return withScriptLock_(() => {
    const spreadsheet = getSpreadsheet_();
    const keepHeaderSheets = [
      CONFIG.LEDGER_SHEET,
      CONFIG.SESSIONS_SHEET,
      CONFIG.POS_AUDIT_SHEET,
    ];
    const wipeAllSheets = [];

    const cleared = [];
    const missing = [];

    keepHeaderSheets.forEach(name => {
      const sheet = spreadsheet.getSheetByName(name);
      if (!sheet) {
        missing.push(name);
        return;
      }
      const rows = clearSheetKeepHeader_(sheet);
      cleared.push(name + (rows ? ' (−' + rows + ' rows)' : ' (already empty)'));
    });

    wipeAllSheets.forEach(name => {
      const sheet = spreadsheet.getSheetByName(name);
      if (!sheet) {
        missing.push(name);
        return;
      }
      sheet.clear();
      cleared.push(name + ' (cleared)');
    });

    // Drop cached WA preview text so next send rebuilds from (empty) ledgers.
    const meta = spreadsheet.getSheetByName('_FinanceMeta');
    if (meta && meta.getLastRow() >= 1) {
      const values = meta.getDataRange().getValues();
      let wiped = 0;
      for (let r = 0; r < values.length; r++) {
        const key = String(values[r][0] || '').trim();
        if (key === 'lastDailyWaText' || key === 'lastMonthlyWaText' || key === 'lastWaSendResult') {
          meta.getRange(r + 1, 2).setValue('');
          wiped += 1;
        }
      }
      if (wiped) {
        cleared.push('_FinanceMeta WA drafts (−' + wiped + ')');
      }
    }

    Logger.log('clearTestBusinessData_ ' + JSON.stringify({ cleared: cleared, missing: missing }));
    return { ok: true, cleared: cleared, missing: missing };
  });
}

/** Delete data rows below the header. Returns number of deleted rows. */
function clearSheetKeepHeader_(sheet) {
  const lastRow = sheet.getLastRow();
  if (lastRow < 2) {
    return 0;
  }
  const count = lastRow - 1;
  sheet.deleteRows(2, count);
  return count;
}

function ensureMaintenanceTriggers_(spreadsheet) {
  const handlers = ScriptApp.getProjectTriggers().map(trigger => trigger.getHandlerFunction());
  if (!handlers.includes('handleApprovalEdit')) {
    ScriptApp.newTrigger('handleApprovalEdit').forSpreadsheet(spreadsheet).onEdit().create();
  }

  if (!handlers.includes('cleanupExpiredApprovalMarkers')) {
    ScriptApp.newTrigger('cleanupExpiredApprovalMarkers').timeBased().everyDays(1).atHour(3).create();
  }
  if (!handlers.includes('cleanupPosAuditDaily')) {
    ScriptApp.newTrigger('cleanupPosAuditDaily').timeBased().everyDays(1).atHour(4).create();
  }
}

/**
 * After setup / fresh deploy: paint menus once; remove leftover backup onOpen trigger.
 * 5.0 menus: Lukice POS setup/bind + 高级备份/清残留。商户操作走管理端。
 */
function ensureSpreadsheetUiTriggers_(spreadsheet) {
  const triggers = ScriptApp.getProjectTriggers();
  const hasAddMerchantOnOpen = typeof onOpen === 'function';

  // Always drop empty backup/finance/wa onOpen installables when present.
  triggers
    .filter(trigger => {
      const fn = trigger.getHandlerFunction();
      return (
        fn === 'onOpenBackupMenu' ||
        fn === 'onOpenFinanceMenu' ||
        fn === 'onOpenWhatsAppMenu'
      );
    })
    .forEach(trigger => ScriptApp.deleteTrigger(trigger));

  try {
    if (hasAddMerchantOnOpen) {
      onOpen();
    }
  } catch (error) {
    // setup may run without an open spreadsheet UI in some contexts
  }
}

/**
 * Remove obsolete hourly / WhatsApp / empty-onOpen / Drive image / finance triggers.
 * Keeps: backupLukiceSpreadsheet, cleanupExpiredApprovalMarkers, cleanupPosAuditDaily, handleApprovalEdit.
 */
function cleanupLegacyTriggers_() {
  const drop = {
    jobDailyWhatsAppMidnight: true,
    jobMonthlyWhatsAppMidnight: true,
    jobDailyWhatsAppNoon: true,
    jobMonthlyWhatsAppNoon: true,
    onOpenWhatsAppMenu: true,
    onOpenFinanceMenu: true,
    onOpenBackupMenu: true,
    onOpenReportsMenu: true,
    syncP9UpdateFromDrive: true,
    syncProductImagesFromDriveSilent_: true,
    syncFinanceFromMain: true,
    triggerServerTodayDailyReport: true,
    sendDailyWhatsAppNow: true,
  };
  let removed = 0;
  ScriptApp.getProjectTriggers().forEach(function (t) {
    if (drop[t.getHandlerFunction()]) {
      ScriptApp.deleteTrigger(t);
      removed += 1;
    }
  });
  return { ok: true, removed: removed };
}

/** 菜单 / 编辑器：清理遗留定时器并提示。 */
function cleanupLegacyTriggers() {
  const result = cleanupLegacyTriggers_();
  const msg =
    '已清理遗留定时器 ' +
    result.removed +
    ' 个。\n保留：每日备份、审批清理、onEdit 审批' +
    (typeof syncFinanceFromMain === 'function' ? '、分册财务 sync' : '') +
    '。\n已删除菜品图片 Drive 定时同步（如有）。';
  try {
    SpreadsheetApp.getUi().alert(msg);
  } catch (e) {
    Logger.log(msg);
  }
  return result;
}

function findRecord_(sheetName, predicate) {
  const records = readRecords_(sheetName);
  return records.find(predicate) || null;
}

function readRecords_(sheetName) {
  const sheet = getSpreadsheet_().getSheetByName(sheetName);
  if (!sheet || sheet.getLastRow() < 2) {
    return [];
  }

  const values = sheet.getDataRange().getValues();
  const headers = values[0];
  return values.slice(1).map((row, index) => {
    const record = { _row: index + 2 };
    headers.forEach((header, column) => {
      record[header] = normalizeCell_(row[column]);
    });
    return record;
  });
}

function headersForWriteSheet_(sheetName, record) {
  const name = String(sheetName || '');
  if (name === 'Ledger' && typeof LEDGER_HEADERS !== 'undefined') return LEDGER_HEADERS;
  if (name === 'SalesLedger' && typeof SALES_LEDGER_HEADERS !== 'undefined') return SALES_LEDGER_HEADERS;
  if (name === 'ExpenseLedger' && typeof EXPENSE_LEDGER_HEADERS !== 'undefined') return EXPENSE_LEDGER_HEADERS;
  if (name === 'FxExchangeLedger' && typeof FX_EXCHANGE_LEDGER_HEADERS !== 'undefined') return FX_EXCHANGE_LEDGER_HEADERS;
  if (name === '_Sessions' && typeof SESSION_HEADERS !== 'undefined') return SESSION_HEADERS;
  if (name === '_UserMenu' && typeof USER_MENU_HEADERS !== 'undefined') return USER_MENU_HEADERS;
  if (name === '_UserMenuPreferences' && typeof USER_MENU_PREFERENCES_HEADERS !== 'undefined') {
    return USER_MENU_PREFERENCES_HEADERS;
  }
  if (name === '_PosAudit' && typeof POS_AUDIT_HEADERS !== 'undefined') return POS_AUDIT_HEADERS;
  return Object.keys(record || {}).filter(function (k) {
    return k && String(k).charAt(0) !== '_';
  });
}

function sheetForWrite_(sheetName, record) {
  const headers = headersForWriteSheet_(sheetName, record);
  if (!headers || !headers.length) {
    throw new Error('缺表无法写账: ' + sheetName);
  }
  const sheet = ensureSheet_(getSpreadsheet_(), sheetName, headers);
  if (!sheet || sheet.getLastColumn() < 1) {
    throw new Error('缺表无法写账: ' + sheetName);
  }
  return sheet;
}

function appendRecord_(sheetName, record) {
  const sheet = sheetForWrite_(sheetName, record);
  const headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
  sheet.appendRow(headers.map(header => record[header] ?? ''));
}

function updateRecord_(sheetName, rowNumber, values) {
  const sheet = sheetForWrite_(sheetName, values);
  if (!rowNumber) return;
  const headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
  Object.entries(values).forEach(([key, value]) => {
    const column = headers.indexOf(key);
    if (column >= 0) {
      sheet.getRange(rowNumber, column + 1).setValue(value ?? '');
    }
  });
}

function withScriptLock_(callback) {
  const lock = LockService.getScriptLock();
  var got = false;
  var i;
  for (i = 0; i < 3; i++) {
    try {
      lock.waitLock(10000);
      got = true;
      break;
    } catch (lockErr) {
      // retry — getMenu 已不占锁，写账仍可能短挤
    }
  }
  if (!got) {
    throw new Error('00410');
  }
  try {
    return callback();
  } finally {
    try {
      lock.releaseLock();
    } catch (releaseErr) {
      // best-effort
    }
  }
}

/** Soft API budget — CacheService counters reset automatically. Throws 00122. */
function assertApiRateLimit_(payload) {
  const action = String(payload && payload.action || '');
  // 检查更新不占限流，避免弱网重试触发 00122 / 异常
  if (!action || action === 'health' || action === 'getAppUpdate') {
    return;
  }
  const cache = CacheService.getScriptCache();
  const minute = Math.floor(Date.now() / 60000);

  const globalKey = `api_g_${minute}`;
  const globalCount = Number(cache.get(globalKey) || '0') + 1;
  if (globalCount > CONFIG.API_GLOBAL_PER_MINUTE) {
    throw new Error('00122');
  }
  cache.put(globalKey, String(globalCount), 120);

  const deviceRaw =
    (payload.device && payload.device.id) ||
    payload.deviceId ||
    (payload.token ? String(payload.token).slice(0, 24) : 'anon');
  const deviceKey = `api_d_${minute}_${rateLimitKey_(deviceRaw)}`;
  const deviceCount = Number(cache.get(deviceKey) || '0') + 1;
  if (deviceCount > CONFIG.API_DEVICE_PER_MINUTE) {
    throw new Error('00122');
  }
  cache.put(deviceKey, String(deviceCount), 120);

  if (action === 'authenticate' || action === 'changePassword' || action === 'checkRegistration' || action === 'checkDeviceAuthLock' || action === 'requestDeviceUnlock') {
    const authKey = `api_a_${minute}`;
    const authCount = Number(cache.get(authKey) || '0') + 1;
    if (authCount > CONFIG.API_AUTH_PER_MINUTE) {
      throw new Error('00122');
    }
    cache.put(authKey, String(authCount), 120);
  }
}

function assertAuthGate_(phoneHint, device) {
  let phoneKey = '';
  try {
    phoneKey = phoneHint ? normalizePhone_(phoneHint) : '';
  } catch (error) {
    phoneKey = rateLimitKey_(phoneHint || 'bad-phone');
  }
  if (phoneKey) {
    assertAuthNotLocked_(phoneKey);
  }
  const deviceId = device && device.id ? String(device.id) : '';
  if (deviceId) {
    const cache = CacheService.getScriptCache();
    const minute = Math.floor(Date.now() / 60000);
    const key = `api_auth_dev_${minute}_${rateLimitKey_(deviceId)}`;
    const count = Number(cache.get(key) || '0') + 1;
    if (count > 12) {
      throw new Error('00122');
    }
    cache.put(key, String(count), 120);
  }
}

function assertAuthNotLocked_(phoneOrKey) {
  const cache = CacheService.getScriptCache();
  if (cache.get(`auth_lock_${rateLimitKey_(phoneOrKey)}`)) {
    throw new Error('00121');
  }
}

function consumeAuthAttempt_(phoneOrKey) {
  const cache = CacheService.getScriptCache();
  const key = `auth_try_${rateLimitKey_(phoneOrKey)}`;
  const count = Number(cache.get(key) || '0') + 1;
  if (count > CONFIG.AUTH_TRY_LIMIT) {
    throw new Error('00122');
  }
  cache.put(key, String(count), CONFIG.AUTH_TRY_WINDOW_SECONDS);
}

function recordAuthFailure_(phoneOrKey) {
  const cache = CacheService.getScriptCache();
  const failKey = `auth_fail_${rateLimitKey_(phoneOrKey)}`;
  const count = Number(cache.get(failKey) || '0') + 1;
  cache.put(failKey, String(count), CONFIG.AUTH_LOCK_SECONDS);
  if (count >= CONFIG.AUTH_FAIL_LIMIT) {
    cache.put(`auth_lock_${rateLimitKey_(phoneOrKey)}`, '1', CONFIG.AUTH_LOCK_SECONDS);
  }
}

function clearAuthFailures_(phoneOrKey) {
  const cache = CacheService.getScriptCache();
  const id = rateLimitKey_(phoneOrKey);
  cache.remove(`auth_fail_${id}`);
  cache.remove(`auth_lock_${id}`);
}

function rateLimitKey_(value) {
  const raw = String(value || 'x').toLowerCase().replace(/[^a-z0-9+_.:-]/g, '').slice(0, 48);
  return raw || 'x';
}

function ensureDeviceAuthLocksSheet_() {
  const spreadsheet = getSpreadsheet_();
  return ensureSheet_(spreadsheet, CONFIG.DEVICES_SHEET, DEVICES_HEADERS);
}

function lockStatusOf_(row) {
  var s = String((row && row.lockStatus) || '').trim().toLowerCase();
  if (s === 'locked' || s === 'open') return s;
  return 'open';
}

function findDeviceRowsByHardwareId_(deviceId) {
  var did = String(deviceId || '').trim();
  if (!did) return [];
  return readRecords_(CONFIG.DEVICES_SHEET).filter(function (row) {
    return String(row.deviceId || '') === did;
  });
}

/** Prefer the bound POS row (has userId) over a lock-only orphan with the same hardware id. */
function pickPreferredDeviceRow_(rows) {
  if (!rows || !rows.length) return null;
  var withUser = rows.filter(function (row) {
    return String(row.userId || '').trim();
  });
  return withUser.length ? withUser[0] : rows[0];
}

function findDeviceAuthLock_(deviceId) {
  ensureDeviceAuthLocksSheet_();
  return pickPreferredDeviceRow_(findDeviceRowsByHardwareId_(deviceId));
}

function upsertDeviceLockRow_(device, patch) {
  var did = String((device && device.id) || '').trim();
  if (!did) return null;
  ensureSheet_(getSpreadsheet_(), CONFIG.DEVICES_SHEET, DEVICES_HEADERS);
  var record = pickPreferredDeviceRow_(findDeviceRowsByHardwareId_(did));
  var now = nowIso_();
  if (record) {
    updateRecord_(CONFIG.DEVICES_SHEET, record._row, Object.assign({ updatedAt: now }, patch));
    return findDeviceAuthLock_(did);
  }
  appendRecord_(
    CONFIG.DEVICES_SHEET,
    Object.assign(
      {
        id: Utilities.getUuid(),
        deviceId: did,
        userId: '',
        phone: patch.lastPhone || '',
        deviceStatus: '',
        createdAt: now,
        updatedAt: now,
      },
      patch,
    ),
  );
  return findDeviceAuthLock_(did);
}

function migrateDeviceLocksIntoDevices_(spreadsheet) {
  var ss = spreadsheet || getSpreadsheet_();
  ensureSheet_(ss, CONFIG.DEVICES_SHEET, DEVICES_HEADERS);
  var old = ss.getSheetByName('_DeviceAuthLocks');
  if (!old || old.getLastRow() < 2) return { ok: true, copied: 0 };
  var copied = 0;
  readRecords_('_DeviceAuthLocks').forEach(function (row) {
    var did = String(row.deviceId || '').trim();
    if (!did) return;
    var existing = findRecord_(CONFIG.DEVICES_SHEET, function (r) {
      return String(r.deviceId || '') === did;
    });
    var patch = {
      installId: row.installId || '',
      failCount: row.failCount || 0,
      lastPhone: row.lastPhone || '',
      lockStatus: String(row.status || row.lockStatus || 'open').toLowerCase() === 'locked' ? 'locked' : 'open',
      nonP9: row.nonP9 || '',
      unlockRequest: row.unlockRequest || '',
      unlockRequestedAt: row.unlockRequestedAt || '',
      unlockMarker: row.unlockMarker || '',
      lockedAt: row.lockedAt || '',
      platform: row.platform || (existing && existing.platform) || '',
      manufacturer: row.manufacturer || (existing && existing.manufacturer) || '',
      model: row.model || (existing && existing.model) || '',
      operatingSystem: row.operatingSystem || (existing && existing.operatingSystem) || '',
      appVersion: row.appVersion || (existing && existing.appVersion) || '',
      updatedAt: nowIso_(),
    };
    if (existing) {
      if (String(existing.lockStatus || '').trim()) return;
      updateRecord_(CONFIG.DEVICES_SHEET, existing._row, patch);
    } else {
      appendRecord_(
        CONFIG.DEVICES_SHEET,
        Object.assign(
          {
            id: Utilities.getUuid(),
            deviceId: did,
            userId: '',
            phone: row.lastPhone || '',
            deviceStatus: '',
            createdAt: row.createdAt || nowIso_(),
          },
          patch,
        ),
      );
    }
    copied += 1;
  });
  return { ok: true, copied: copied };
}

/**
 * Returns lock state. Consumes unlockMarker *** → open + reset failCount.
 * Manual unlock: put *** in unlockMarker (device unlock only — not password reset).
 */
function getDeviceAuthLockState_(device) {
  ensureDeviceAuthLocksSheet_();
  let record = findDeviceAuthLock_(device.id);
  if (!record) {
    return { status: 'open', failCount: 0, lockedAt: '', unlockRequest: '', nonP9: false };
  }

  if (String(record.unlockMarker || '').trim() === CONFIG.APPROVAL_MARKER) {
    updateRecord_(CONFIG.DEVICES_SHEET, record._row, {
      unlockMarker: '',
      unlockRequest: '',
      unlockRequestedAt: '',
      lockStatus: 'open',
      failCount: 0,
      lockedAt: '',
      nonP9: '',
      updatedAt: nowIso_(),
    });
    return { status: 'open', failCount: 0, lockedAt: '', unlockRequest: '', nonP9: false };
  }

  return {
    status: lockStatusOf_(record) === 'locked' ? 'locked' : 'open',
    failCount: Number(record.failCount || 0),
    lockedAt: record.lockedAt || '',
    unlockRequest: String(record.unlockRequest || '').trim(),
    nonP9: isTrue_(record.nonP9) || String(record.nonP9 || '').toLowerCase() === 'true',
  };
}

function assertDeviceAuthAllowed_(device) {
  const state = getDeviceAuthLockState_(device);
  if (state.status === 'locked') {
    throw new Error(state.nonP9 ? '00127' : '00123');
  }
}

function throwDeviceAuthFailure_(device, phone, fallbackCode, nonP9) {
  const locked = recordDeviceAuthFailure_(device, phone, !!nonP9);
  if (locked) {
    throw new Error(nonP9 ? '00127' : '00123');
  }
  throw new Error(fallbackCode);
}

/** Force-lock device auth (admin or fail limit). */
function lockDeviceAuthNow_(device, phone, nonP9) {
  const now = nowIso_();
  upsertDeviceLockRow_(device, {
    installId: device.installId || '',
    platform: device.platform || '',
    manufacturer: device.manufacturer || '',
    model: device.model || '',
    operatingSystem: device.operatingSystem || '',
    appVersion: device.appVersion || '',
    failCount: CONFIG.DEVICE_AUTH_FAIL_LIMIT,
    lastPhone: phone || '',
    lockStatus: 'locked',
    nonP9: nonP9 ? 'true' : 'false',
    lockedAt: now,
    unlockMarker: '',
    unlockRequest: '',
    unlockRequestedAt: '',
    updatedAt: now,
  });
}

/** Persist failed auth attempt for this device. Returns true when device is now locked. */
function recordDeviceAuthFailure_(device, phone, nonP9) {
  const now = nowIso_();
  let record = findDeviceAuthLock_(device.id);
  const failCount = (record ? Number(record.failCount || 0) : 0) + 1;
  const locked = failCount >= CONFIG.DEVICE_AUTH_FAIL_LIMIT;
  upsertDeviceLockRow_(device, {
    installId: device.installId || '',
    platform: device.platform || '',
    manufacturer: device.manufacturer || '',
    model: device.model || '',
    operatingSystem: device.operatingSystem || '',
    appVersion: device.appVersion || '',
    failCount,
    lastPhone: phone || '',
    lockStatus: locked ? 'locked' : 'open',
    nonP9: nonP9 ? 'true' : record && record.nonP9 ? record.nonP9 : 'false',
    lockedAt: locked ? (record && record.lockedAt ? record.lockedAt : now) : '',
    updatedAt: now,
  });
  return locked;
}

function isP9Device_(device) {
  // 5.0：P9 / 手机 / 三星等一律按安卓放行。列名 p9Match 保留兼容，恒为 true。
  return true;
}

function clearDeviceAuthFailures_(deviceId) {
  const record = findDeviceAuthLock_(deviceId);
  if (!record) {
    return;
  }
  if (lockStatusOf_(record) === 'locked') {
    return;
  }
  updateRecord_(CONFIG.DEVICES_SHEET, record._row, {
    failCount: 0,
    lockStatus: 'open',
    lockedAt: '',
    updatedAt: nowIso_(),
  });
}

/** Soft daily upload cap per user+device (sales + expenses + fx). Throws 00316 when exceeded. */
function assertDailyUploadRoom_(userId, deviceId) {
  const limit = Math.max(1, Number(getAdminConfig_('DAILY_UPLOAD_LIMIT', false) || '2000') || 2000);
  const day = Utilities.formatDate(new Date(), 'UTC', 'yyyy-MM-dd');
  const deviceKey = String(deviceId || '').trim() || 'unknown';
  const key = `UPLOAD_COUNT_${userId}_${deviceKey}_${day}`;
  const props = PropertiesService.getScriptProperties();
  const current = Number(props.getProperty(key) || '0');
  if (!Number.isFinite(current) || current >= limit) {
    throw new Error('00316');
  }
}

function bumpDailyUploadCount_(userId, deviceId) {
  const day = Utilities.formatDate(new Date(), 'UTC', 'yyyy-MM-dd');
  const deviceKey = String(deviceId || '').trim() || 'unknown';
  const key = `UPLOAD_COUNT_${userId}_${deviceKey}_${day}`;
  const props = PropertiesService.getScriptProperties();
  const current = Number(props.getProperty(key) || '0');
  props.setProperty(key, String((Number.isFinite(current) ? current : 0) + 1));
}

function normalizePhone_(value) {
  const raw = String(value || '').trim();
  // 普通手机号：至少 6 位数字（可带 +）
  const phone = raw.replace(/[^\d+]/g, '');
  if (phone.replace(/\+/g, '').length >= 6) {
    return phone;
  }
  // 超级管理员等字母账号（如 admin），至少 5 位字母数字
  const login = raw.toLowerCase().replace(/[^a-z0-9]/g, '');
  if (login.length >= 5) {
    return login;
  }
  throw new Error('00116');
}

/**
 * 同一人多种写法：+85620… / 020… / 20…；+852… / 8 位港号。
 */
function phoneIdentityKeys_(phone) {
  const digits = String(phone || '').replace(/\D/g, '');
  const keys = {};
  const add = value => {
    if (value) {
      keys[value] = true;
    }
  };
  add(digits);
  if (!digits) {
    return keys;
  }
  // Laos mobile 20xxxxxxxx（含误写 8560 + 20…）
  if (digits.indexOf('856020') === 0 && digits.length >= 14) {
    add(digits.slice(4)); // 20xxxxxxxx
    add('0' + digits.slice(4)); // 020xxxxxxxx
  }
  if (digits.indexOf('85620') === 0 && digits.length >= 13) {
    add(digits.slice(3)); // 20xxxxxxxx
    add('0' + digits.slice(3)); // 020xxxxxxxx
  }
  if (digits.indexOf('020') === 0 && digits.length >= 11) {
    add(digits.slice(1)); // 20xxxxxxxx
  }
  if (digits.indexOf('20') === 0 && digits.length === 10) {
    add('856' + digits);
    add('0' + digits);
  }
  // Hong Kong mobile
  if (digits.indexOf('852') === 0 && digits.length === 11) {
    add(digits.slice(3));
  }
  if (digits.length === 8) {
    add('852' + digits);
  }
  return keys;
}

/**
 * Users.userStatus：空/空白与 listUsers 一致视为 active；显式 disabled 才停用。
 * （手填 Users 行常漏写 userStatus，旧逻辑严格 !== 'active' 会误报 00102）
 */
function isUserActive_(user) {
  if (!user) {
    return false;
  }
  const status = String(user.userStatus ?? '').trim().toLowerCase();
  if (!status) {
    return true;
  }
  if (status === 'active' || status === 'true' || status === '1' || status === 'yes') {
    return true;
  }
  return false;
}

function phonesMatch_(a, b) {
  const ka = phoneIdentityKeys_(a);
  const kb = phoneIdentityKeys_(b);
  return Object.keys(ka).some(key => kb[key]);
}

function hashPassword_(password, salt) {
  let hash = `${salt}:${password}`;
  for (let index = 0; index < CONFIG.HASH_ROUNDS; index += 1) {
    hash = sha256_(hash);
  }
  return hash;
}

function verifyPassword_(password, salt, expectedHash) {
  return hashPassword_(password, salt) === expectedHash;
}

function sha256_(value) {
  const digest = Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, String(value), Utilities.Charset.UTF_8);
  return digest.map(byte => (byte + 256).toString(16).slice(-2)).join('');
}

function randomSecret_() {
  return `${Utilities.getUuid()}.${Utilities.getUuid()}`;
}

function requireString_(value, message) {
  const normalized = String(value || '').trim();
  if (!normalized) {
    throw new Error(message);
  }
  return normalized;
}

function requireChoice_(value, choices, message) {
  const normalized = requireString_(value, message);
  if (!choices.includes(normalized)) {
    throw new Error(message);
  }
  return normalized;
}

function normalizeCell_(value) {
  if (value instanceof Date) {
    return value.toISOString();
  }
  // Sheets 把长号存成 Number 时，避免 String() 科学计数法丢失位数
  if (typeof value === 'number' && Number.isFinite(value)) {
    if (Number.isInteger(value) || Math.abs(value) >= 1e6) {
      return String(Math.round(value));
    }
  }
  return String(value ?? '');
}

function isTrue_(value) {
  return value === true || ['true', '1', 'yes', 'y'].includes(String(value || '').trim().toLowerCase());
}

function numberValue_(value, fallback) {
  const number = parseMoneyNumber_(value);
  return Number.isFinite(number) ? number : fallback;
}

function positiveNumber_(value, message) {
  const number = parseMoneyNumber_(value);
  if (!Number.isFinite(number) || number <= 0) {
    throw new Error(message);
  }
  return number;
}

function nonNegativeNumber_(value, message) {
  const number = parseMoneyNumber_(value);
  if (!Number.isFinite(number) || number < 0) {
    throw new Error(message);
  }
  return number;
}

/** Accept plain numbers or sheet values like ₭1,000,000 / LAK 15000. */
function parseMoneyNumber_(value) {
  if (typeof value === 'number') {
    return value;
  }
  if (value == null || value === '') {
    return NaN;
  }
  const cleaned = String(value)
    .trim()
    .replace(/₭/g, '')
    .replace(/,/g, '')
    .replace(/\s+/g, '')
    .replace(/LAK|KIP/gi, '');
  return Number(cleaned);
}

function money_(value) {
  return Math.round((Number(value) + Number.EPSILON) * 100) / 100;
}

/** Script / business timezone (Laos). */
function businessTimeZone_() {
  return Session.getScriptTimeZone() || 'Asia/Vientiane';
}

/**
 * Normalize App ISO (often UTC with Dart microseconds) → business-local ISO with offset.
 * Example: 2026-08-05T05:48:09.995632Z → 2026-08-05T12:48:09+07:00
 */
function toBusinessDateTime_(value) {
  const date = parseInstant_(value);
  if (!date) {
    return String(value || '');
  }
  return Utilities.formatDate(date, businessTimeZone_(), "yyyy-MM-dd'T'HH:mm:ssXXX");
}

/** Parse ISO / Date; trim fractional seconds beyond milliseconds for Apps Script Date. */
function parseInstant_(value) {
  if (value instanceof Date && !isNaN(value.getTime())) {
    return value;
  }
  let s = String(value || '').trim();
  if (!s) {
    return null;
  }
  s = s.replace(/(\.\d{3})\d+/, '$1');
  const date = new Date(s);
  return isNaN(date.getTime()) ? null : date;
}

function nowIso_() {
  return toBusinessDateTime_(new Date());
}

/**
 * One-shot: rewrite Ledger createdAt (+ uploadedAt) from UTC ISO
 * into Asia/Vientiane offset ISO. Run once from the editor after deploy.
 */
function repairLedgerTimestampsToBusinessTz() {
  const tz = businessTimeZone_();
  const spreadsheet = getSpreadsheet_();
  let patched = 0;
  [CONFIG.LEDGER_SHEET, 'SalesLedger', 'ExpenseLedger'].forEach(function (sheetName) {
    const sheet = spreadsheet.getSheetByName(sheetName);
    if (!sheet) {
      return;
    }
    const values = sheet.getDataRange().getValues();
    if (values.length < 2) {
      return;
    }
    const headers = values[0].map(function (h) {
      return String(h || '').trim();
    });
    const iCreated = headers.indexOf('createdAt');
    const iUploaded = headers.indexOf('uploadedAt');
    for (var r = 1; r < values.length; r++) {
      var rowPatch = {};
      if (iCreated >= 0) {
        var c = values[r][iCreated];
        var nc = toBusinessDateTime_(c);
        if (nc && String(c) !== nc) {
          rowPatch.createdAt = nc;
        }
      }
      if (iUploaded >= 0) {
        var u = values[r][iUploaded];
        if (u) {
          var nu = toBusinessDateTime_(u);
          if (nu && String(u) !== nu) {
            rowPatch.uploadedAt = nu;
          }
        }
      }
      if (Object.keys(rowPatch).length) {
        updateRecord_(sheetName, r + 1, rowPatch);
        patched += 1;
      }
    }
  });
  Logger.log('repairLedgerTimestampsToBusinessTz patched=%s tz=%s', patched, tz);
  try {
    SpreadsheetApp.getUi().alert('Repaired ' + patched + ' ledger rows to ' + tz);
  } catch (e) {
    // headless
  }
  return { ok: true, patched: patched, timeZone: tz };
}

function addDaysIso_(days) {
  return new Date(Date.now() + days * 24 * 60 * 60 * 1000).toISOString();
}

function jsonResponse_(payload) {
  return ContentService.createTextOutput(JSON.stringify(payload)).setMimeType(ContentService.MimeType.JSON);
}


// ===== merged from Billing.gs =====
/**
 * Merchant subscription / recharge (separate from Code.gs).
 *
 * Sheets:
 *   - MerchantBilling  — one row per userId (current expiry / status)
 *   - RechargeLog      — 5.0 已退役；充值流水只写 PG
 *
 * AdminConfig:
 *   BILLING_OPERATOR_PHONES  — who may recharge (comma-separated)
 *   BILLING_UNIT_AMOUNT      — default 100000
 *   BILLING_UNIT_DAYS        — default 30
 *   BILLING_GRACE_DAYS       — default 3
 *   BILLING_TRIAL_DAYS       — new merchant trial (default 30)
 *   BILLING_LEGACY_GRANT_DAYS — existing users without a row (default 365)
 *   BILLING_EXEMPT_PHONES    — never blocked (optional; operators often listed here too)
 *
 * Paste this file into the same Apps Script project as Code.gs, then run setupLukicePos()
 * (or ensureBillingSheets_()) and deploy a new Web App version.
 *
 * App / API error codes (do not reuse 002xx printer range):
 *   01001 — subscription expired (menu / sale blocked)
 *   01003 — not a billing operator
 *   01004 — invalid recharge amount
 * Recharge list/target: staff merchants only (exclude admin + super_admin)
 *
 * Pricing:
 *   month package = BILLING_MONTH_AMOUNT (600000) for BILLING_MONTH_MONTHS (6)
 *   year package = BILLING_YEAR_AMOUNT (1000000) for BILLING_YEAR_MONTHS (12)
 *   custom = any amount + months (flexible discount)
 */

var BILLING_MERCHANT_SHEET = 'Devices';
var BILLING_RECHARGE_SHEET = 'RechargeLog';

var MERCHANT_BILLING_HEADERS = [
  'userId',
  'phone',
  'displayName',
  'planStatus',
  'expiresAt',
  'lastRechargeAt',
  'lastRechargeAmount',
  'totalPaid',
  'notes',
  'createdAt',
  'updatedAt',
  'deviceId',
  'machineNo',
  'machineLabel',
];

var RECHARGE_LOG_HEADERS = [
  'id',
  'userId',
  'phone',
  'displayName',
  'amount',
  'daysAdded',
  'expiresAtBefore',
  'expiresAtAfter',
  'operatorPhone',
  'operatorUserId',
  'note',
  'createdAt',
  'deviceId',
  'machineNo',
  'opsFeeAmount',
  'opType',
];

function appendRechargeLogSafe_(row) {
  try {
    var sh = getSpreadsheet_().getSheetByName(BILLING_RECHARGE_SHEET);
    if (!sh) return;
    appendRecord_(BILLING_RECHARGE_SHEET, row);
  } catch (e) {}
}

/** Called from setupLukicePos() in Code.gs. */
function ensureBillingSheets_() {
  const spreadsheet = getSpreadsheet_();
  ensureSheet_(spreadsheet, CONFIG.DEVICES_SHEET, DEVICES_HEADERS);
  migrateMerchantBillingIntoDevices_(spreadsheet);

  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'BILLING_OPERATOR_PHONES')) {
    setAdminConfig_(
      'BILLING_OPERATOR_PHONES',
      '99115753,2059725770,2094184265,85261037083',
      'Phones allowed to record merchant recharges',
    );
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'BILLING_UNIT_AMOUNT')) {
    setAdminConfig_('BILLING_UNIT_AMOUNT', '100000', 'LAK per billing unit (one month list price)');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'BILLING_UNIT_DAYS')) {
    setAdminConfig_('BILLING_UNIT_DAYS', '30', 'Calendar days per month unit');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'BILLING_MONTH_MONTHS')) {
    setAdminConfig_('BILLING_MONTH_MONTHS', '6', 'Default month-package duration');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'BILLING_MONTH_AMOUNT')) {
    setAdminConfig_('BILLING_MONTH_AMOUNT', '600000', 'LAK for default 6-month package');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'BILLING_YEAR_AMOUNT')) {
    setAdminConfig_('BILLING_YEAR_AMOUNT', '1000000', 'LAK for 12-month package (discounted)');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'BILLING_YEAR_MONTHS')) {
    setAdminConfig_('BILLING_YEAR_MONTHS', '12', 'Months in year package');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'BILLING_GRACE_DAYS')) {
    setAdminConfig_('BILLING_GRACE_DAYS', '3', 'Days after expiry before hard block');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'BILLING_TRIAL_DAYS')) {
    setAdminConfig_('BILLING_TRIAL_DAYS', '30', 'Trial days for newly created merchants');
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'BILLING_LEGACY_GRANT_DAYS')) {
    setAdminConfig_(
      'BILLING_LEGACY_GRANT_DAYS',
      '365',
      'When ensuring billing rows for existing users with no row yet',
    );
  }
  if (!findRecord_(CONFIG.ADMIN_CONFIG_SHEET, row => row.key === 'BILLING_EXEMPT_PHONES')) {
    setAdminConfig_(
      'BILLING_EXEMPT_PHONES',
      '99115753,2059725770,2094184265,85261037083',
      'Phones never blocked by billing',
    );
  }

  migrateBillingForExistingUsers_();
  return { ok: true, sheets: [CONFIG.DEVICES_SHEET] };
}

function migrateMerchantBillingIntoDevices_(spreadsheet) {
  var ss = spreadsheet || getSpreadsheet_();
  ensureSheet_(ss, CONFIG.DEVICES_SHEET, DEVICES_HEADERS);
  var old = ss.getSheetByName('MerchantBilling');
  if (!old || old.getLastRow() < 2) return { ok: true, copied: 0 };
  var copied = 0;
  readRecords_('MerchantBilling').forEach(function (row) {
    var uid = String(row.userId || '').trim();
    if (!uid) return;
    var did = String(row.deviceId || '').trim();
    var targets = readRecords_(CONFIG.DEVICES_SHEET).filter(function (d) {
      if (String(d.userId || '') !== uid) return false;
      if (did) return String(d.deviceId || '') === did;
      return true;
    });
    if (!targets.length) return;
    targets.forEach(function (d) {
      if (String(d.expiresAt || '').trim() && String(d.planStatus || '').trim()) return;
      updateRecord_(CONFIG.DEVICES_SHEET, d._row, {
        planStatus: row.planStatus || '',
        expiresAt: row.expiresAt || '',
        lastRechargeAt: row.lastRechargeAt || '',
        lastRechargeAmount: row.lastRechargeAmount || '',
        totalPaid: row.totalPaid || 0,
        billingNotes: row.notes || row.billingNotes || '',
        machineLabel: row.machineLabel || formatMachineLabel_(d.machineNo || row.machineNo),
        updatedAt: nowIso_(),
      });
      copied += 1;
    });
  });
  return { ok: true, copied: copied };
}

function migrateBillingForExistingUsers_() {
  const grantDays = Math.max(0, Number(getAdminConfig_('BILLING_LEGACY_GRANT_DAYS', false) || '365'));
  readRecords_(CONFIG.USERS_SHEET).forEach(user => {
    if (!user || !user.id || !isUserActive_(user)) {
      return;
    }
    const devices = readRecords_(CONFIG.DEVICES_SHEET).filter(d => String(d.userId || '') === String(user.id));
    devices.forEach(d => {
      if (String(d.expiresAt || '').trim()) return;
      ensureBillingSeatForDevice_(user, d, { grantDaysIfNew: grantDays, note: 'legacy-grant' });
    });
  });
}

/**
 * Account-level billing: apply to primary / first device if any. No device → wait until seat.
 */
function ensureMerchantBillingRow_(user, opts) {
  opts = opts || {};
  if (!user || !user.id) {
    return null;
  }
  const existing = findBillingSeat_(user.id, '');
  if (existing && String(existing.expiresAt || '').trim()) {
    return existing;
  }
  const devices = readRecords_(CONFIG.DEVICES_SHEET)
    .filter(d => String(d.userId || '') === String(user.id) && String(d.deviceId || '').trim())
    .sort((a, b) => (isTrue_(b.isPrimaryDevice) ? 1 : 0) - (isTrue_(a.isPrimaryDevice) ? 1 : 0));
  if (!devices.length) {
    if (user._row && opts.grantDaysIfNew != null) {
      updateRecord_(CONFIG.USERS_SHEET, user._row, {
        pendingTrialDays: Number(opts.grantDaysIfNew) || 0,
        updatedAt: nowIso_(),
      });
    }
    return existing || null;
  }
  return ensureBillingSeatForDevice_(user, devices[0], opts);
}

/** After AddMerchant creates a user — call with trial days. opts.trialDays overrides AdminConfig. */
function onMerchantUserCreatedForBilling_(user, opts) {
  const configured = Math.max(0, Number(getAdminConfig_('BILLING_TRIAL_DAYS', false) || '30'));
  const trial =
    opts && opts.trialDays != null && opts.trialDays !== ''
      ? Math.max(0, Number(opts.trialDays))
      : configured;
  return ensureMerchantBillingRow_(user, { grantDaysIfNew: trial, note: 'trial' });
}

function billingPhoneList_(key) {
  return String(getAdminConfig_(key, false) || '')
    .split(/[,+;\s]+/)
    .map(value => {
      try {
        return normalizePhone_(value);
      } catch (error) {
        return String(value || '').replace(/\D/g, '');
      }
    })
    .filter(Boolean);
}

function isBillingExemptUser_(user) {
  if (!user) {
    return false;
  }
  if (user.id === 'super-admin' || user.role === 'super_admin') {
    return true;
  }
  // Billing operators (authorized collectors) keep POS / print working.
  if (isBillingOperatorPhone_(user.phone)) {
    return true;
  }
  const phone = String(user.phone || '').replace(/\D/g, '');
  return billingPhoneList_('BILLING_EXEMPT_PHONES').some(entry => entry === phone || entry.endsWith(phone) || phone.endsWith(entry));
}

function isBillingOperatorPhone_(phone) {
  let normalized = '';
  try {
    normalized = normalizePhone_(phone);
  } catch (error) {
    normalized = String(phone || '').replace(/\D/g, '');
  }
  if (!normalized) {
    return false;
  }
  return billingPhoneList_('BILLING_OPERATOR_PHONES').some(
    entry => entry === normalized || entry.endsWith(normalized) || normalized.endsWith(entry),
  );
}

function isBillingOperatorUser_(user) {
  if (!user) {
    return false;
  }
  if (user.id === 'super-admin' || user.role === 'super_admin') {
    return true;
  }
  return isBillingOperatorPhone_(user.phone);
}

function computePlanStatusFromExpiry_(expiresAtIso) {
  const expiresMs = expiresAtIso ? new Date(expiresAtIso).getTime() : 0;
  if (!expiresMs || !Number.isFinite(expiresMs)) {
    return 'expired';
  }
  const now = Date.now();
  if (now <= expiresMs) {
    return 'active';
  }
  const graceDays = Math.max(0, Number(getAdminConfig_('BILLING_GRACE_DAYS', false) || '0'));
  const graceEnd = expiresMs + graceDays * 24 * 60 * 60 * 1000;
  if (now <= graceEnd) {
    return 'grace';
  }
  return 'expired';
}

function refreshMerchantBillingStatus_(record) {
  if (!record) {
    return null;
  }
  const status = computePlanStatusFromExpiry_(record.expiresAt);
  if (status !== record.planStatus) {
    updateRecord_(CONFIG.DEVICES_SHEET, record._row, {
      planStatus: status,
      updatedAt: nowIso_(),
    });
    record.planStatus = status;
  }
  return record;
}

function findBillingSeat_(userId, deviceId) {
  const uid = String(userId || '').trim();
  const did = String(deviceId || '').trim();
  if (!uid) {
    return null;
  }
  if (did) {
    return findRecord_(
      CONFIG.DEVICES_SHEET,
      row => String(row.userId || '') === uid && String(row.deviceId || '') === did,
    );
  }
  const seats = readRecords_(CONFIG.DEVICES_SHEET)
    .filter(row => String(row.userId || '') === uid && String(row.deviceId || '').trim())
    .sort((a, b) => {
      const ae = String(a.expiresAt || '') ? 1 : 0;
      const be = String(b.expiresAt || '') ? 1 : 0;
      if (be !== ae) return be - ae;
      return (isTrue_(b.isPrimaryDevice) ? 1 : 0) - (isTrue_(a.isPrimaryDevice) ? 1 : 0);
    });
  return seats[0] || null;
}

function ensureBillingSeatForDevice_(user, deviceRow, opts) {
  opts = opts || {};
  if (!user || !user.id || !deviceRow) {
    return null;
  }
  const deviceId = String(deviceRow.deviceId || '').trim();
  if (!deviceId) {
    return ensureMerchantBillingRow_(user, opts);
  }
  let seat = findRecord_(
    CONFIG.DEVICES_SHEET,
    row => String(row.userId || '') === String(user.id) && String(row.deviceId || '') === deviceId,
  );
  if (!seat) {
    seat = deviceRow._row ? deviceRow : null;
  }
  if (!seat || !seat._row) {
    return null;
  }
  if (String(seat.expiresAt || '').trim() && !opts.forceGrant) {
    return seat;
  }
  const pendingTrial = Math.max(0, Number((findUserById_(user.id) || user).pendingTrialDays || 0));
  const trial = Math.max(
    0,
    Number(
      opts.grantDaysIfNew != null
        ? opts.grantDaysIfNew
        : pendingTrial > 0
          ? pendingTrial
          : getAdminConfig_('BILLING_TRIAL_DAYS', false) || '30',
    ),
  );
  const now = nowIso_();
  const expiresAt = trial > 0 ? addDaysIso_(trial) : now;
  const machineNo = seat.machineNo || deviceRow.machineNo || '';
  updateRecord_(CONFIG.DEVICES_SHEET, seat._row, {
    planStatus: computePlanStatusFromExpiry_(expiresAt),
    expiresAt,
    lastRechargeAt: seat.lastRechargeAt || '',
    lastRechargeAmount: seat.lastRechargeAmount || '',
    totalPaid: Number(seat.totalPaid || 0),
    billingNotes: opts.note || seat.billingNotes || 'device-seat',
    machineLabel: formatMachineLabel_(machineNo),
    updatedAt: now,
  });
  const fullUser = findUserById_(user.id) || user;
  if (fullUser._row && Number(fullUser.pendingTrialDays || 0) > 0) {
    updateRecord_(CONFIG.USERS_SHEET, fullUser._row, { pendingTrialDays: '', updatedAt: now });
  }
  return findRecord_(
    CONFIG.DEVICES_SHEET,
    row => String(row.userId || '') === String(user.id) && String(row.deviceId || '') === deviceId,
  );
}

function deleteBillingSeat_(userId, deviceId) {
  const seat = findRecord_(
    CONFIG.DEVICES_SHEET,
    row =>
      String(row.userId || '') === String(userId || '') &&
      String(row.deviceId || '') === String(deviceId || ''),
  );
  if (!seat || !seat._row) return;
  updateRecord_(CONFIG.DEVICES_SHEET, seat._row, {
    planStatus: '',
    expiresAt: '',
    lastRechargeAt: '',
    lastRechargeAmount: '',
    totalPaid: '',
    billingNotes: '',
    machineLabel: '',
    updatedAt: nowIso_(),
  });
}

function deleteAllBillingSeatsForUser_(userId) {
  const uid = String(userId || '').trim();
  readRecords_(CONFIG.DEVICES_SHEET)
    .filter(row => String(row.userId || '') === uid)
    .forEach(seat => {
      if (seat._row) deleteBillingSeat_(uid, seat.deviceId);
    });
}

function getBillingSnapshotForUser_(user, deviceId) {
  if (!user) {
    return {
      status: 'expired',
      expiresAt: '',
      daysLeft: 0,
      isOperator: false,
      exempt: false,
      allowsPos: false,
      allowsMenu: false,
    };
  }

  const exempt = isBillingExemptUser_(user);
  const isOperator = isBillingOperatorUser_(user);
  if (exempt) {
    return {
      status: 'active',
      expiresAt: '',
      daysLeft: 9999,
      graceDays: Math.max(0, Number(getAdminConfig_('BILLING_GRACE_DAYS', false) || '0')),
      isOperator,
      exempt: true,
      allowsPos: true,
      allowsMenu: true,
    };
  }

  let record = findBillingSeat_(user.id, deviceId);
  if (!record) {
    const did = String(deviceId || '').trim();
    if (did) {
      record = findBillingSeat_(user.id, '');
    }
    if (!record) {
      try {
        record = ensureMerchantBillingRow_(user, {
          grantDaysIfNew: Math.max(
            0,
            Number(getAdminConfig_('BILLING_LEGACY_GRANT_DAYS', false) || '365'),
          ),
          note: 'login-ensure',
        });
      } catch (e) {}
    }
    if (!record) {
      if (did) {
        return {
          status: 'expired',
          expiresAt: '',
          daysLeft: 0,
          graceDays: Math.max(0, Number(getAdminConfig_('BILLING_GRACE_DAYS', false) || '0')),
          isOperator,
          exempt: false,
          allowsPos: false,
          allowsMenu: false,
          untracked: false,
          missingSeat: true,
        };
      }
      return {
        status: 'active',
        expiresAt: '',
        daysLeft: 9999,
        graceDays: Math.max(0, Number(getAdminConfig_('BILLING_GRACE_DAYS', false) || '0')),
        isOperator,
        exempt: false,
        allowsPos: true,
        allowsMenu: true,
        untracked: true,
      };
    }
  }

  record = refreshMerchantBillingStatus_(record);
  const status = record.planStatus || computePlanStatusFromExpiry_(record.expiresAt);
  const expiresMs = record.expiresAt ? new Date(record.expiresAt).getTime() : 0;
  const daysLeft = expiresMs
    ? Math.ceil((expiresMs - Date.now()) / (24 * 60 * 60 * 1000))
    : 0;

  return {
    status,
    expiresAt: record.expiresAt || '',
    daysLeft,
    graceDays: Math.max(0, Number(getAdminConfig_('BILLING_GRACE_DAYS', false) || '0')),
    isOperator,
    exempt: false,
    allowsPos: status === 'active' || status === 'grace',
    allowsMenu: status === 'active' || status === 'grace',
    totalPaid: Number(record.totalPaid || 0),
    deviceId: String(record.deviceId || ''),
    machineNo: Number(record.machineNo) || '',
    machineLabel: String(record.machineLabel || formatMachineLabel_(record.machineNo) || ''),
  };
}

/** Attach billing block onto session payload (login / validateSession). */
function withBillingOnSession_(sessionPayload, user) {
  const deviceId =
    (sessionPayload.device && sessionPayload.device.id) ||
    sessionPayload.deviceId ||
    '';
  if (deviceId && user && user.id) {
    try {
      const deviceRow = findDevice_(user.id, deviceId);
      if (deviceRow && typeof ensureBillingSeatForDevice_ === 'function') {
        ensureBillingSeatForDevice_(user, deviceRow);
      } else if (typeof ensureMerchantBillingRow_ === 'function') {
        ensureMerchantBillingRow_(user, {
          grantDaysIfNew: Math.max(
            0,
            Number(getAdminConfig_('BILLING_LEGACY_GRANT_DAYS', false) || '365'),
          ),
          note: 'login-ensure',
        });
      }
    } catch (e) {}
  }
  const billing = getBillingSnapshotForUser_(user, deviceId);
  return Object.assign({}, sessionPayload, { billing });
}

/** Block menu pull when hard-expired. */
function assertBillingAllowsMenu_(user, deviceId) {
  const billing = getBillingSnapshotForUser_(user, deviceId);
  if (!billing.allowsMenu) {
    throw new Error('01001');
  }
  return billing;
}

/** Block sale upload when hard-expired. */
function assertBillingAllowsSale_(user, deviceId) {
  const did = String(deviceId || '').trim();
  let billing = getBillingSnapshotForUser_(user, did);
  // Device-scoped sale: missing seat must not inherit legacy allow-all.
  if (did && (billing.untracked || !findBillingSeat_(user.id, did))) {
    const deviceRow = findDevice_(user.id, did);
    if (deviceRow && typeof ensureBillingSeatForDevice_ === 'function') {
      try {
        ensureBillingSeatForDevice_(user, deviceRow);
      } catch (e) {}
      billing = getBillingSnapshotForUser_(user, did);
    }
  }
  if (!billing.allowsPos) {
    throw new Error('01001');
  }
  return billing;
}

function requireBillingOperator_(actor) {
  if (!isBillingOperatorUser_(actor)) {
    throw new Error('01003');
  }
}

/**
 * 充值列表只展示商户（staff）。排除超级管理员与店管 admin。
 */
function isRechargeTargetMerchant_(user) {
  if (!user || !user.id || user.id === 'super-admin') {
    return false;
  }
  if (!isUserActive_(user)) {
    return false;
  }
  const role = String(user.role || '').trim().toLowerCase();
  if (role === 'super_admin' || role === 'admin') {
    return false;
  }
  return true;
}

/**
 * API: list merchants for recharge UI.
 * action=listBillingMerchants
 */
function listBillingMerchants_(payload) {
  throw new Error('01006');
  const token = requireString_(payload.token, '缺少登录会话。');
  const actor = requireSessionUser_(token);
  requireBillingOperator_(actor);

  const users = readRecords_(CONFIG.USERS_SHEET).filter(row => {
    if (!row || !row.id || row.id === 'super-admin') {
      return false;
    }
    if (!isUserActive_(row)) {
      return false;
    }
    const role = String(row.role || '').trim().toLowerCase();
    return role !== 'super_admin';
  });

  const merchants = [];
  users.forEach(user => {
    ensureMerchantBillingRow_(user, {
      grantDaysIfNew: Number(getAdminConfig_('BILLING_LEGACY_GRANT_DAYS', false) || '365'),
    });
    const maxExtraDevices = maxExtraDevicesOf_(user);
    const maxExtraStaff = maxExtraStaffOf_(user);
    const approvedDeviceCount = countApprovedDevices_(user.id);
    const maxDevices = maxDevicesAllowed_(user);
    const staffCount = readRecords_(CONFIG.USERS_SHEET).filter(
      r => r && r.id && String(r.ownerUserId || '').trim() === String(user.id),
    ).length;
    const devices = readRecords_(CONFIG.DEVICES_SHEET).filter(
      d =>
        String(d.userId || '') === String(user.id) &&
        ['approved', 'disabled'].indexOf(String(d.deviceStatus || '')) >= 0,
    );
    if (!devices.length) {
      const billing = getBillingSnapshotForUser_(toPublicUser_(user) || user, '');
      merchants.push({
        userId: user.id,
        phone: user.phone,
        displayName: user.displayName || user.phone,
        role: user.role || 'staff',
        jobTitle: user.jobTitle || '',
        ownerUserId: user.ownerUserId || '',
        deviceId: '',
        machineNo: '',
        machineLabel: '',
        isPrimaryDevice: false,
        maxExtraDevices: maxExtraDevices,
        maxExtraStaff: maxExtraStaff,
        approvedDeviceCount: approvedDeviceCount,
        maxDevices: maxDevices,
        staffCount: staffCount,
        billing: billing,
      });
      return;
    }
    devices.forEach(d => {
      ensureBillingSeatForDevice_(user, d);
      const billing = getBillingSnapshotForUser_(toPublicUser_(user) || user, d.deviceId);
      merchants.push({
        userId: user.id,
        phone: user.phone,
        displayName: user.displayName || user.phone,
        role: user.role || 'staff',
        jobTitle: user.jobTitle || '',
        ownerUserId: user.ownerUserId || '',
        deviceId: d.deviceId,
        machineNo: d.machineNo || '',
        machineLabel: formatMachineLabel_(d.machineNo),
        isPrimaryDevice: isTruthyFlag_(d.isPrimaryDevice),
        deviceStatus: d.deviceStatus || 'approved',
        maxExtraDevices: maxExtraDevices,
        maxExtraStaff: maxExtraStaff,
        approvedDeviceCount: approvedDeviceCount,
        maxDevices: maxDevices,
        staffCount: staffCount,
        billing: billing,
      });
    });
  });

  merchants.sort((a, b) => String(a.displayName).localeCompare(String(b.displayName)));
  return {
    merchants: merchants,
    unitAmount: Number(getAdminConfig_('BILLING_UNIT_AMOUNT', false) || '100000'),
    unitDays: Number(getAdminConfig_('BILLING_UNIT_DAYS', false) || '30'),
    yearAmount: Number(getAdminConfig_('BILLING_YEAR_AMOUNT', false) || '1000000'),
    yearMonths: Number(getAdminConfig_('BILLING_YEAR_MONTHS', false) || '12'),
    opsFeeDefault: defaultMerchantOpsFee_(),
  };
}

/**
 * Resolve amount / months / days from payload.
 * package: 'month' | 'year' | 'custom' (optional)
 * month default = 6 months; year default = 12. Explicit months/amount win.
 * 1 month = BILLING_UNIT_DAYS calendar days (default 30).
 */
function resolveRechargePlan_(payload) {
  const unitAmount = Math.max(1, Number(getAdminConfig_('BILLING_UNIT_AMOUNT', false) || '100000'));
  const unitDays = Math.max(1, Number(getAdminConfig_('BILLING_UNIT_DAYS', false) || '30'));
  const monthMonths = Math.max(1, Number(getAdminConfig_('BILLING_MONTH_MONTHS', false) || '6'));
  const monthAmount = Math.max(1, Number(getAdminConfig_('BILLING_MONTH_AMOUNT', false) || String(unitAmount * monthMonths)));
  const yearAmount = Math.max(1, Number(getAdminConfig_('BILLING_YEAR_AMOUNT', false) || '1000000'));
  const yearMonths = Math.max(1, Number(getAdminConfig_('BILLING_YEAR_MONTHS', false) || '12'));
  const pkg = String(payload && payload.package != null ? payload.package : '').trim().toLowerCase();

  let months = Number(payload && payload.months);
  let amount = Number(payload && payload.amount);

  if (!Number.isFinite(months) || months <= 0) {
    if (pkg === 'year') months = yearMonths;
    else if (pkg === 'month') months = monthMonths;
    else if (payload && payload.units != null) months = Number(payload.units);
  }
  if (!Number.isFinite(amount) || amount <= 0) {
    if (pkg === 'year') amount = yearAmount;
    else if (pkg === 'month') amount = monthAmount;
  }

  if (!Number.isFinite(months) || months <= 0) {
    months = monthMonths;
  }
  if (!Number.isFinite(amount) || amount <= 0) {
    amount = Math.round(unitAmount * months);
  }

  const daysAdded = payload && payload.daysAdded != null
    ? Math.max(1, Math.floor(Number(payload.daysAdded)))
    : Math.max(1, Math.round(months * unitDays));

  return {
    amount,
    months,
    daysAdded,
    unitAmount,
    unitDays,
    yearAmount,
    yearMonths,
    package: pkg || 'custom',
  };
}

/**
 * No Devices row yet: keep trial days on Users + return accountSeatOnly for PG 账号席位.
 */
function applyAccountSeatOnly_(user, opts) {
  opts = opts || {};
  const now = nowIso_();
  const afterIso = String(opts.expiresAtAfter || '').trim();
  if (!afterIso) {
    throw new Error('到期日无效');
  }
  const daysAdded = Number(opts.daysAdded || 0);
  const daysLeft = Math.max(0, Math.round((new Date(afterIso).getTime() - Date.now()) / 86400000));
  if (user && user._row) {
    updateRecord_(CONFIG.USERS_SHEET, user._row, {
      pendingTrialDays: daysLeft,
      updatedAt: now,
    });
  }
  const logId = Utilities.getUuid();
  if (typeof appendRechargeLogSafe_ === 'function') {
    appendRechargeLogSafe_({
      id: logId,
      userId: user.id,
      phone: user.phone || '',
      displayName: user.displayName || user.phone || '',
      amount: Number(opts.amount || 0),
      daysAdded: daysAdded,
      expiresAtBefore: String(opts.expiresAtBefore || ''),
      expiresAtAfter: afterIso,
      operatorPhone: (opts.operator && opts.operator.phone) || 'server',
      operatorUserId: (opts.operator && opts.operator.userId) || 'server',
      note: String(opts.note || ''),
      createdAt: now,
      deviceId: '',
      machineNo: '',
      opsFeeAmount: 0,
      opType: opts.opType || 'recharge',
    });
  }
  return {
    ok: true,
    rechargeId: logId,
    userId: user.id,
    phone: user.phone,
    displayName: user.displayName || user.phone,
    amount: Number(opts.amount || 0),
    daysAdded: daysAdded,
    expiresAtBefore: String(opts.expiresAtBefore || ''),
    expiresAtAfter: afterIso,
    deviceId: '',
    machineNo: '',
    accountSeatOnly: true,
  };
}

/**
 * Shared write path for API + sheet dialog.
 * operator: { phone, userId }
 */
function applyMerchantRecharge_(user, plan, operator, note, deviceId) {
  const did = String(deviceId || '').trim();
  let deviceRow = did ? findDevice_(user.id, did) : null;
  let record;
  if (did) {
    if (!deviceRow) {
      throw new Error('该设备不存在，无法充值。');
    }
    record = ensureBillingSeatForDevice_(user, deviceRow);
    if (!record) {
      throw new Error('该设备没有计费席位。');
    }
  } else {
    record = findBillingSeat_(user.id, '');
    if (!record) {
      const afterIso = new Date(Date.now() + plan.daysAdded * 24 * 60 * 60 * 1000).toISOString();
      return applyAccountSeatOnly_(user, {
        expiresAtAfter: afterIso,
        daysAdded: plan.daysAdded,
        amount: plan.amount,
        operator: operator,
        note: note || (plan.package ? `package:${plan.package};months:${plan.months}` : `months:${plan.months}`),
        opType: 'recharge',
      });
    }
  }
  const before = record && record.expiresAt ? String(record.expiresAt) : '';
  const beforeMs = before ? new Date(before).getTime() : 0;
  const baseMs = beforeMs > Date.now() ? beforeMs : Date.now();
  const afterIso = new Date(baseMs + plan.daysAdded * 24 * 60 * 60 * 1000).toISOString();
  const now = nowIso_();
  const amount = plan.amount;
  const totalPaid = Number(record.totalPaid || 0) + amount;
  const machineNo = record.machineNo || (deviceRow && deviceRow.machineNo) || '';

  updateRecord_(BILLING_MERCHANT_SHEET, record._row, {
    phone: user.phone || record.phone,
    displayName: user.displayName || record.displayName,
    planStatus: computePlanStatusFromExpiry_(afterIso),
    expiresAt: afterIso,
    lastRechargeAt: now,
    lastRechargeAmount: amount,
    totalPaid,
    updatedAt: now,
    deviceId: did || String(record.deviceId || ''),
    machineNo,
    machineLabel: formatMachineLabel_(machineNo),
  });

  const logId = Utilities.getUuid();
  const noteText = String(note || '').trim();
  appendRechargeLogSafe_({
    id: logId,
    userId: user.id,
    phone: user.phone || '',
    displayName: user.displayName || user.phone || '',
    amount,
    daysAdded: plan.daysAdded,
    expiresAtBefore: before,
    expiresAtAfter: afterIso,
    operatorPhone: (operator && operator.phone) || '',
    operatorUserId: (operator && operator.userId) || '',
    note: noteText || (plan.package ? `package:${plan.package};months:${plan.months}` : `months:${plan.months}`),
    createdAt: now,
    deviceId: did || '',
    machineNo,
    opsFeeAmount: 0,
    opType: 'recharge',
  });

  return {
    rechargeId: logId,
    userId: user.id,
    phone: user.phone,
    displayName: user.displayName || user.phone,
    amount,
    daysAdded: plan.daysAdded,
    months: plan.months,
    expiresAtBefore: before,
    expiresAtAfter: afterIso,
    billing: getBillingSnapshotForUser_(
      toPublicUser_(user) || { id: user.id, phone: user.phone, role: user.role },
      did,
    ),
    deviceId: did,
    machineNo,
    machineLabel: formatMachineLabel_(machineNo),
  };
}

/**
 * API: record a recharge.
 * action=rechargeMerchant
 * payload: {
 *   token, userId, deviceId?, targets?: [{userId, deviceId}],
 *   package?: 'month'|'year'|'custom',
 *   months?: number, amount?: number, daysAdded?: number, note?: string
 * }
 */
function rechargeMerchant_(payload) {
  throw new Error('01006');
  return withScriptLock_(() => {
    const token = requireString_(payload.token, '缺少登录会话。');
    const actor = requireSessionUser_(token);
    requireBillingOperator_(actor);

    const plan = resolveRechargePlan_(payload);
    if (!Number.isFinite(plan.amount) || plan.amount <= 0) {
      throw new Error('01004');
    }

    const operator = { phone: actor.phone || '', userId: actor.id || '' };
    let targets = Array.isArray(payload.targets) ? payload.targets : null;
    if (!targets || !targets.length) {
      const userId = requireString_(payload.userId, '缺少商户编号。');
      targets = [{ userId: userId, deviceId: String(payload.deviceId || '') }];
    }

    const results = [];
    targets.forEach(t => {
      const user = findUserById_(t.userId);
      if (!user || !isUserActive_(user)) {
        throw new Error('00102');
      }
      // Allow recharge for admin/staff seats (operators manage all non-super accounts).
      if (user.id === 'super-admin' || String(user.role || '') === 'super_admin') {
        throw new Error('00102');
      }
      results.push(applyMerchantRecharge_(user, plan, operator, payload.note, t.deviceId));
    });

    return {
      ok: true,
      results: results,
      rechargeId: results[0] && results[0].rechargeId,
      count: results.length,
      amount: plan.amount,
      months: plan.months,
      daysAdded: plan.daysAdded,
      opsFeeAmount: 0,
      userId: results[0] && results[0].userId,
      phone: results[0] && results[0].phone,
      displayName: results[0] && results[0].displayName,
      expiresAtBefore: results[0] && results[0].expiresAtBefore,
      expiresAtAfter: results[0] && results[0].expiresAtAfter,
      deviceId: results[0] && results[0].deviceId,
      machineNo: results[0] && results[0].machineNo,
      machineLabel: results[0] && results[0].machineLabel,
      billing: results[0] && results[0].billing,
    };
  });
}

/**
 * Editor / clasp: rechargeMerchantByPhone('2023392228', 12)
 * No spreadsheet UI permission required.
 */
function rechargeMerchantByPhone(phone, months) {
  throw new Error('01006');
  return withScriptLock_(() => {
    ensureBillingSheets_();
    const user = findUserByPhone_(normalizePhone_(phone));
    if (!isRechargeTargetMerchant_(user)) {
      throw new Error('找不到该商户、已停用，或该账号为管理员（不可充值）');
    }
    const plan = resolveRechargePlan_({
      package: Number(months) >= 12 ? 'year' : 'custom',
      months: Number(months) > 0 ? Number(months) : 1,
    });
    return applyMerchantRecharge_(
      user,
      plan,
      { phone: 'script', userId: 'script' },
      'rechargeMerchantByPhone',
      '',
    );
  });
}

/** 5.0：表格充值对话框已停用，请用管理端。applyMerchantRecharge_ 仍给 Server50。 */
function showRechargeMerchantDialog() {
  if (typeof alertUseAdminApp_ === 'function') {
    alertUseAdminApp_('商户充值');
  }
}

/** 5.0：表格对话框已停用。充值走管理端 /ops。 */
function rechargeMerchantFromDialog(form) {
  throw new Error('01006');
}

function rechargeMerchantDialogHtml_(opts) {
  return '';
}


// ===== Ledger + settlement (merged into one sheet) =====
/**
 * 一张 Ledger：销售 / 支出 / 结算义务 / 结算批次 / 结算明细。
 * kind = sale | refund | expense | income | settlement | settlement_obligation | settlement_line
 * 左边 date/title/income/expense/recipient/note 对照店内日记账；结算用 kind 识别。
 */

var SETTLEMENT_OBLIGATION_SHEET = 'Ledger';
var SETTLEMENT_BATCH_SHEET = 'Ledger';
var SETTLEMENT_LINE_SHEET = 'Ledger';

function ledgerKind_(row) {
  var k = String((row && row.kind) || '')
    .trim()
    .toLowerCase();
  if (k === 'refund' || k === 'sale') return k;
  if (k === 'expense') return 'expense';
  if (k === 'income') return 'income';
  if (k === 'fx' || k === 'exchange') return 'fx';
  if (k === 'fx_refund') return 'fx_refund';
  if (k === 'settlement' || k === 'settlement_batch' || k === 'supplier_settlement') return 'settlement';
  if (k === 'settlement_obligation' || k === 'obligation') return 'settlement_obligation';
  if (k === 'settlement_line' || k === 'line') return 'settlement_line';
  var et = String((row && row.eventType) || '')
    .trim()
    .toLowerCase();
  if (String((row && row.fromCurrency) || '') && String((row && row.toCurrency) || '')) {
    return et === 'refund' ? 'fx_refund' : 'fx';
  }
  if (et === 'refund') return 'refund';
  if (et === 'sale') return 'sale';
  if (String((row && row.itemsJson) || '') || String((row && row.orderNo) || '')) {
    return et === 'refund' ? 'refund' : 'sale';
  }
  if (String((row && row.batchId) || '') && row.settleQty != null && String(row.settleQty) !== '') {
    return 'settlement_line';
  }
  if (
    !String((row && row.batchId) || '') &&
    String((row && row.saleItemId) || '') &&
    (row.qty != null || row.settledQty != null || row.defaultCost != null || row.soldAt)
  ) {
    return 'settlement_obligation';
  }
  if (
    String((row && row.type) || '') === 'supplier_settlement' ||
    String((row && row.source) || '') === 'supplier_settlement'
  ) {
    return 'settlement';
  }
  if (String((row && row.settleDate) || '') && (row.totalAmount != null || row.expenseId)) {
    return 'settlement';
  }
  if (row && row.income != null && String(row.income) !== '' && (!row.expense || String(row.expense) === '')) {
    return 'income';
  }
  return 'expense';
}

function isLedgerSale_(row) {
  var k = ledgerKind_(row);
  return k === 'sale' || k === 'refund';
}

function isLedgerCashOut_(row) {
  var k = ledgerKind_(row);
  return k === 'expense' || k === 'settlement';
}

function isLedgerCashbook_(row) {
  var k = ledgerKind_(row);
  return k === 'expense' || k === 'income' || k === 'settlement';
}

function findLedgerById_(id) {
  var want = String(id || '').trim();
  if (!want) return null;
  return findRecord_(CONFIG.LEDGER_SHEET, function (row) {
    return String(row.id || '') === want;
  });
}

function findSaleRow_(pred) {
  return findRecord_(CONFIG.LEDGER_SHEET, function (row) {
    return isLedgerSale_(row) && pred(row);
  });
}

function findObligation_(pred) {
  return findRecord_(CONFIG.LEDGER_SHEET, function (row) {
    return ledgerKind_(row) === 'settlement_obligation' && pred(row);
  });
}

function findSettlementBatch_(pred) {
  return findRecord_(CONFIG.LEDGER_SHEET, function (row) {
    return ledgerKind_(row) === 'settlement' && pred(row);
  });
}

function readObligations_() {
  return readRecords_(CONFIG.LEDGER_SHEET).filter(function (row) {
    return ledgerKind_(row) === 'settlement_obligation';
  });
}

function appendLedger_(kind, record) {
  var rec = record || {};
  rec.kind = kind;
  if (!rec.date) {
    rec.date = String(rec.settleDate || rec.soldAt || rec.createdAt || rec.uploadedAt || '').substring(0, 10);
  }
  if (rec.recipient == null || rec.recipient === '') {
    rec.recipient = rec.createdBy || rec.supplierName || '';
  }
  ensureSheet_(getSpreadsheet_(), CONFIG.LEDGER_SHEET, LEDGER_HEADERS);
  appendRecord_(CONFIG.LEDGER_SHEET, rec);
}

function ensureLedgerSheet_(spreadsheet) {
  var ss = spreadsheet || getSpreadsheet_();
  ensureSheet_(ss, CONFIG.LEDGER_SHEET, LEDGER_HEADERS);
  migrateLegacyLedgersIntoLedger_(ss);
  return { ok: true, sheet: CONFIG.LEDGER_SHEET };
}

/** @deprecated alias — 结算已并入 Ledger */
function ensureSettlementSheets_(spreadsheet) {
  return ensureLedgerSheet_(spreadsheet);
}

function migrateLegacyLedgersIntoLedger_(ss) {
  ss = ss || getSpreadsheet_();
  ensureSheet_(ss, CONFIG.LEDGER_SHEET, LEDGER_HEADERS);
  var existingIds = {};
  readRecords_(CONFIG.LEDGER_SHEET).forEach(function (r) {
    if (r.id) existingIds[String(r.id)] = true;
  });
  var copied = 0;

  function copyRows(sheetName, kindFn, decorate, skipFn) {
    if (sheetName === CONFIG.LEDGER_SHEET) return;
    if (!ss.getSheetByName(sheetName)) return;
    readRecords_(sheetName).forEach(function (row) {
      var id = String(row.id || '').trim();
      if (!id || existingIds[id]) return;
      if (skipFn && skipFn(row)) return;
      var rec = {};
      Object.keys(row).forEach(function (k) {
        if (k === '_row') return;
        rec[k] = row[k];
      });
      rec.kind = kindFn(row);
      if (decorate) decorate(rec, row);
      appendRecord_(CONFIG.LEDGER_SHEET, rec);
      existingIds[id] = true;
      copied += 1;
    });
  }

  copyRows('SalesLedger', function (row) {
    return String(row.eventType || '').toLowerCase() === 'refund' ? 'refund' : 'sale';
  }, function (rec) {
    rec.date = rec.date || String(rec.createdAt || '').substring(0, 10);
    rec.title = rec.title || rec.orderNo || rec.eventType || 'sale';
    rec.recipient = rec.recipient || rec.createdBy || '';
    if (rec.kind === 'refund') {
      rec.income = rec.income || '';
      rec.expense = rec.expense || rec.total || '';
    } else {
      rec.income = rec.income || rec.total || '';
      rec.expense = rec.expense || '';
    }
  });

  copyRows('ExpenseLedger', function () {
    return 'expense';
  }, function (rec) {
    rec.date = rec.date || String(rec.createdAt || '').substring(0, 10);
    rec.title = rec.title || String((rec.type || '') + ' ' + (rec.category || rec.supplierName || '')).trim();
    rec.recipient = rec.recipient || rec.createdBy || rec.supplierName || '';
    rec.income = rec.income || '';
    rec.expense = rec.expense || rec.amount || rec.totalAmount || '';
  }, function (row) {
    return (
      String(row.source || '') === 'supplier_settlement' ||
      String(row.type || '') === 'supplier_settlement'
    );
  });

  copyRows('SettlementObligation', function () {
    return 'settlement_obligation';
  }, function (rec) {
    rec.date = rec.date || String(rec.soldAt || rec.createdAt || '').substring(0, 10);
    rec.title = rec.title || rec.productName || 'obligation';
    rec.recipient = rec.recipient || rec.supplierName || '';
    rec.income = rec.income || '';
    rec.expense = rec.expense || '';
  });

  copyRows('SettlementBatch', function () {
    return 'settlement';
  }, function (rec) {
    rec.date = rec.date || rec.settleDate || String(rec.createdAt || '').substring(0, 10);
    rec.title = rec.title || ('Settlement ' + (rec.supplierName || '')).trim();
    rec.recipient = rec.recipient || rec.supplierName || rec.createdBy || '';
    rec.income = rec.income || '';
    rec.expense = rec.expense || rec.totalAmount || rec.amount || '';
    rec.type = rec.type || 'supplier_settlement';
    rec.source = rec.source || 'supplier_settlement';
    rec.sourceId = rec.sourceId || rec.id;
    rec.expenseId = rec.expenseId || rec.id;
    rec.amount = rec.amount || rec.totalAmount || '';
    rec.category = rec.category || rec.supplierName || 'Settlement';
  });

  copyRows('FxExchangeLedger', function (row) {
    return String(row.eventType || '').toLowerCase() === 'refund' ? 'fx_refund' : 'fx';
  }, function (rec) {
    rec.date = rec.date || rec.businessDate || String(rec.createdAt || '').substring(0, 10);
    rec.title = rec.title || ((rec.kind === 'fx_refund' ? 'FX refund ' : 'FX ') + (rec.fromCurrency || '') + '→' + (rec.toCurrency || ''));
    rec.recipient = rec.recipient || rec.createdBy || '';
    rec.income = rec.income || '';
    rec.expense = rec.expense || '';
  });

  copyRows('SettlementLine', function () {
    return 'settlement_line';
  }, function (rec) {
    rec.date = rec.date || String(rec.createdAt || rec.uploadedAt || '').substring(0, 10);
    rec.title = rec.title || rec.productName || 'settlement line';
    rec.recipient = rec.recipient || rec.supplierName || '';
    rec.income = rec.income || '';
    rec.expense = rec.expense || '';
  });

  return { ok: true, copied: copied };
}

/**
 * After a sale is appended: create open obligations for lines that need settlement.
 * Prefer snapshot fields on the item; fall back to Menu.
 */
function createObligationsForSale_(saleRow, items, actor) {
  if (!saleRow || saleRow.eventType !== 'sale' || !items || !items.length) {
    return [];
  }
  var menuById = settlementMenuProductIndex_();
  var now = nowIso_();
  var created = [];
  items.forEach(function (item) {
    var snap = settlementSnapshotForItem_(item, menuById);
    if (!snap.requiresSettlement) {
      return;
    }
    var saleItemId = String(item.id || '').trim();
    if (!saleItemId) {
      return;
    }
    var existing = findObligation_(function (row) {
      return String(row.saleItemId || '') === saleItemId;
    });
    if (existing) {
      return;
    }
    var qty = Number(item.quantity) || 0;
    if (qty <= 0) {
      return;
    }
    var id = Utilities.getUuid();
    var soldAt = saleRow.createdAt || now;
    appendLedger_('settlement_obligation', {
      id: id,
      saleId: saleRow.id,
      saleItemId: saleItemId,
      orderNo: saleRow.orderNo || '',
      productId: snap.productId,
      productName: snap.productName,
      qty: qty,
      soldAt: soldAt,
      supplierName: snap.supplierName,
      defaultCost: snap.defaultCost,
      settledQty: 0,
      status: 'open',
      userId: saleRow.userId,
      deviceId: saleRow.deviceId || '',
      createdAt: toBusinessDateTime_(now),
      updatedAt: toBusinessDateTime_(now),
      date: String(soldAt).substring(0, 10),
      title: snap.productName || 'obligation',
      income: '',
      expense: '',
      recipient: snap.supplierName || '',
      note: saleRow.orderNo || '',
    });
    created.push(id);
  });
  return created;
}

/** On refund of a sale: mark related open obligations settled with note (block further payout). */
function closeObligationsForRefundedSale_(originalSaleId) {
  var now = nowIso_();
  readObligations_().forEach(function (row) {
    if (String(row.saleId || '') !== String(originalSaleId || '')) {
      return;
    }
    if (String(row.status || '') === 'settled') {
      return;
    }
    updateRecord_(CONFIG.LEDGER_SHEET, row._row, {
      status: 'settled',
      settledQty: Number(row.qty) || 0,
      updatedAt: toBusinessDateTime_(now),
      supplierName: String(row.supplierName || '') + ' [refunded]',
      recipient: String(row.supplierName || '') + ' [refunded]',
    });
  });
}

function listOpenSettlements_(payload) {
  var token = requireString_(payload.token, '缺少登录会话。');
  var actor = requireSessionUser_(token);
  var full = typeof findUserById_ === 'function' ? findUserById_(actor.id) || actor : actor;
  var allowedIds = null;
  // Company-scope: admin / 会计 only — merge owner + staff obligations.
  var wantCompany =
    payload.companyScope === true ||
    payload.companyScope === 'true' ||
    payload.allUsers === true;
  if (wantCompany && typeof isAdminOrAccountant_ === 'function' && isAdminOrAccountant_(full)) {
    if (typeof companyMemberUserIds_ === 'function' && typeof companyIdOfUser_ === 'function') {
      allowedIds = {};
      companyMemberUserIds_(companyIdOfUser_(full)).forEach(function (id) {
        allowedIds[String(id)] = true;
      });
    }
  } else if (payload.allUsers && (actor.role === 'admin' || actor.role === 'super_admin')) {
    // Legacy super-wide list for admin — keep but prefer companyScope for merchants.
    allowedIds = null;
  } else {
    allowedIds = {};
    allowedIds[String(actor.id)] = true;
  }
  var fromDate = String(payload.fromDate || '').trim();
  var toDate = String(payload.toDate || '').trim();
  var supplier = String(payload.supplierName || '').trim().toLowerCase();

  var rows = readObligations_().filter(function (row) {
    if (allowedIds && !allowedIds[String(row.userId || '')]) {
      return false;
    }
    var status = String(row.status || 'open');
    if (status === 'settled') {
      return false;
    }
    var qty = Number(row.qty) || 0;
    var settled = Number(row.settledQty) || 0;
    if (settled >= qty) {
      return false;
    }
    var soldAt = String(row.soldAt || '');
    var day = soldAt.length >= 10 ? soldAt.substring(0, 10) : '';
    if (fromDate && day && day < fromDate) {
      return false;
    }
    if (toDate && day && day > toDate) {
      return false;
    }
    if (supplier && String(row.supplierName || '').toLowerCase().indexOf(supplier) < 0) {
      return false;
    }
    return true;
  });

  rows.sort(function (a, b) {
    return String(a.soldAt || '').localeCompare(String(b.soldAt || ''));
  });

  return {
    companyScope: !!(allowedIds && Object.keys(allowedIds).length > 1),
    items: rows.map(function (row) {
      var qty = Number(row.qty) || 0;
      var settled = Number(row.settledQty) || 0;
      var remain = Math.max(0, qty - settled);
      var unit = Number(row.defaultCost) || 0;
      return {
        id: row.id,
        saleId: row.saleId,
        saleItemId: row.saleItemId,
        orderNo: row.orderNo,
        productId: row.productId,
        productName: row.productName,
        qty: qty,
        settledQty: settled,
        remainQty: remain,
        soldAt: row.soldAt,
        supplierName: row.supplierName || '',
        defaultCost: unit,
        remainAmount: money_(remain * unit),
        status: row.status || 'open',
        userId: row.userId,
      };
    }),
  };
}

/**
 * payload.settlement = { id, userId, deviceId, supplierName?, settleDate, paymentMethod, note?, createdAt?,
 *   lines: [{ id, obligationId, settleQty, settleUnitPrice, settleAmount? }] }
 */
function uploadSettlement_(payload) {
  return withScriptLock_(function () {
    ensureSheet_(getSpreadsheet_(), CONFIG.LEDGER_SHEET, LEDGER_HEADERS);
    var token = requireString_(payload.token, '缺少登录会话。');
    var actor = requireSessionUser_(token);
    assertBillingAllowsSale_(actor);
    assertDailyUploadRoom_(actor.id);
    var session = findRecord_(CONFIG.SESSIONS_SHEET, function (row) {
      return row.tokenHash === sha256_(token) && !row.revokedAt;
    });
    var batch = payload.settlement;
    if (!batch || typeof batch !== 'object') {
      throw new Error('结算数据无效。');
    }
    var batchId = requireString_(batch.id, '结算批次缺少 UUID。');
    var existing = findSettlementBatch_(function (row) {
      return row.id === batchId;
    });
    if (existing) {
      return {
        id: batchId,
        duplicate: true,
        expenseId: existing.expenseId || existing.id || '',
        uploadedAt: existing.uploadedAt,
      };
    }

    var userId = requireString_(batch.userId, '结算缺少用户。');
    var deviceId = requireString_(batch.deviceId, '结算缺少设备。');
    if (userId !== actor.id || !session || deviceId !== session.deviceId) {
      throw new Error('00305');
    }
    var fullActor = typeof findUserById_ === 'function' ? findUserById_(actor.id) || actor : actor;
    var memberSet = {};
    memberSet[String(actor.id)] = true;
    if (
      typeof isAdminOrAccountant_ === 'function' &&
      isAdminOrAccountant_(fullActor) &&
      typeof companyMemberUserIds_ === 'function' &&
      typeof companyIdOfUser_ === 'function'
    ) {
      companyMemberUserIds_(companyIdOfUser_(fullActor)).forEach(function (id) {
        memberSet[String(id)] = true;
      });
    }
    var lines = Array.isArray(batch.lines) ? batch.lines : [];
    if (!lines.length) {
      throw new Error('结算明细不能为空。');
    }

    var settleDate = requireString_(batch.settleDate, '结算缺少业务日。');
    if (Number.isNaN(new Date(settleDate).getTime())) {
      throw new Error('结算业务日无效。');
    }
    var paymentMethod = requireChoice_(
      batch.paymentMethod || 'Cash',
      ['Cash', 'Card', 'Transfer'],
      '付款方式无效。',
    );
    var uploadedAt = nowIso_();
    var createdAt = toBusinessDateTime_(batch.createdAt || uploadedAt);

    var normalizedLines = [];
    var totalAmount = 0;
    var supplierName = String(batch.supplierName || '').trim();

    lines.forEach(function (line) {
      var lineId = requireString_(line.id, '结算行缺少 UUID。');
      // Offline-first clients derive obligations locally and identify them by
      // saleItemId; server obligation UUIDs only exist after the sale uploads.
      var obligationId = String(line.obligationId || '').trim();
      var saleItemId = String(line.saleItemId || '').trim();
      if (!obligationId && !saleItemId) {
        throw new Error('结算行缺少义务 ID。');
      }
      var obligation = null;
      if (obligationId) {
        obligation = findObligation_(function (row) {
          return row.id === obligationId;
        });
      }
      if (!obligation && saleItemId) {
        obligation = findObligation_(function (row) {
          return String(row.saleItemId || '') === saleItemId;
        });
      }
      if (!obligation && saleItemId) {
        // The client classified this sale line as settleable after the sale had
        // already uploaded (or the sale uploaded before the rule existed), so no
        // obligation row was created. Derive it from the stored sale instead of
        // rejecting the batch, which would strand it in the client sync queue.
        obligation = createObligationFromSettlementLine_(line, saleItemId, userId);
      }
      if (!obligation) {
        throw new Error('结算义务不存在：' + (obligationId || saleItemId));
      }
      if (!memberSet[String(obligation.userId || '')]) {
        throw new Error('不能结算其他商户的义务。');
      }
      if (String(obligation.status || '') === 'settled') {
        throw new Error('义务已结清：' + obligationId);
      }
      var settleQty = positiveNumber_(line.settleQty, '结算数量必须大于 0。');
      var unit = nonNegativeNumber_(
        line.settleUnitPrice != null ? line.settleUnitPrice : obligation.defaultCost,
        '结算单价无效。',
      );
      var amount =
        line.settleAmount != null
          ? nonNegativeNumber_(line.settleAmount, '结算金额无效。')
          : money_(settleQty * unit);
      if (Math.abs(amount - money_(settleQty * unit)) > 0.02) {
        throw new Error('结算金额与数量×单价不一致。');
      }
      var qty = Number(obligation.qty) || 0;
      var already = Number(obligation.settledQty) || 0;
      if (already + settleQty > qty + 1e-9) {
        throw new Error('结算数量超过未结数量：' + (obligation.productName || obligationId));
      }
      if (!supplierName) {
        supplierName = String(obligation.supplierName || '').trim();
      }
      normalizedLines.push({
        lineId: lineId,
        obligation: obligation,
        settleQty: settleQty,
        unit: unit,
        amount: amount,
      });
      totalAmount = money_(totalAmount + amount);
    });

    if (totalAmount <= 0) {
      throw new Error('结算合计必须大于 0。');
    }

    var expenseId = batchId;
    var settleDay = settleDate.substring(0, 10);
    var settleNote = String(batch.note || '') || 'Settlement ' + batchId;
    appendLedger_('settlement', {
      id: batchId,
      deviceId: deviceId,
      userId: userId,
      date: settleDay,
      type: 'supplier_settlement',
      category: supplierName || 'Settlement',
      amount: totalAmount,
      paymentMethod: paymentMethod,
      note: settleNote,
      createdBy: actor.displayName,
      createdAt: createdAt,
      uploadedAt: toBusinessDateTime_(uploadedAt),
      source: 'supplier_settlement',
      sourceId: batchId,
      supplierName: supplierName,
      settleDate: settleDay,
      status: 'posted',
      totalAmount: totalAmount,
      expenseId: expenseId,
      title: ('Settlement ' + (supplierName || '')).trim(),
      income: '',
      expense: totalAmount,
      recipient: supplierName || actor.displayName,
    });

    normalizedLines.forEach(function (n) {
      appendLedger_('settlement_line', {
        id: n.lineId,
        batchId: batchId,
        obligationId: n.obligation.id,
        saleId: n.obligation.saleId,
        saleItemId: n.obligation.saleItemId,
        productId: n.obligation.productId,
        productName: n.obligation.productName,
        settleQty: n.settleQty,
        settleUnitPrice: n.unit,
        settleAmount: n.amount,
        supplierName: n.obligation.supplierName || supplierName,
        userId: userId,
        status: 'posted',
        createdAt: createdAt,
        uploadedAt: toBusinessDateTime_(uploadedAt),
        date: settleDay,
        title: n.obligation.productName || 'settlement line',
        income: '',
        expense: '',
        recipient: n.obligation.supplierName || supplierName,
        note: batchId,
      });
      var qty = Number(n.obligation.qty) || 0;
      var nextSettled = Number(n.obligation.settledQty || 0) + n.settleQty;
      var status = nextSettled >= qty - 1e-9 ? 'settled' : 'partial';
      updateRecord_(CONFIG.LEDGER_SHEET, n.obligation._row, {
        settledQty: nextSettled,
        status: status,
        updatedAt: toBusinessDateTime_(uploadedAt),
      });
    });

    bumpDailyUploadCount_(userId);
    return {
      id: batchId,
      duplicate: false,
      expenseId: expenseId,
      totalAmount: totalAmount,
      uploadedAt: toBusinessDateTime_(uploadedAt),
    };
  });
}

/**
 * Back-fill a missing obligation for an offline-derived settlement line.
 * The sale must already exist and belong to the caller; returns null when it
 * does not, so the client retries after the sale uploads.
 */
function createObligationFromSettlementLine_(line, saleItemId, userId) {
  var saleId = String(line.saleId || '').trim();
  var sale = null;
  if (saleId) {
    sale = findSaleRow_(function (row) {
      return row.id === saleId;
    });
  }
  if (!sale) {
    sale = findSaleRow_(function (row) {
      return String(row.itemsJson || '').indexOf(saleItemId) >= 0;
    });
  }
  if (!sale || String(sale.userId || '') !== userId || sale.eventType !== 'sale') {
    return null;
  }

  var soldItem = null;
  try {
    (JSON.parse(sale.itemsJson || '[]') || []).forEach(function (item) {
      if (String(item.id || '') === saleItemId) {
        soldItem = item;
      }
    });
  } catch (e) {
    soldItem = null;
  }

  var qty = numberValue_(soldItem && soldItem.quantity, numberValue_(line.settleQty, 0));
  if (qty <= 0) {
    return null;
  }
  var now = nowIso_();
  var id = Utilities.getUuid();
  var productName = String((soldItem && soldItem.service) || line.productName || '').trim();
  var supplierName = String(line.supplierName || (soldItem && soldItem.supplierName) || '').trim();
  var soldAt = sale.createdAt || now;
  appendLedger_('settlement_obligation', {
    id: id,
    saleId: sale.id,
    saleItemId: saleItemId,
    orderNo: sale.orderNo || '',
    productId: String((soldItem && soldItem.productId) || line.productId || '').trim(),
    productName: productName,
    qty: qty,
    soldAt: soldAt,
    supplierName: supplierName,
    defaultCost: numberValue_(line.settleUnitPrice, numberValue_(soldItem && soldItem.supplierCost, 0)),
    settledQty: 0,
    status: 'open',
    userId: userId,
    deviceId: sale.deviceId || '',
    createdAt: toBusinessDateTime_(now),
    updatedAt: toBusinessDateTime_(now),
    date: String(soldAt).substring(0, 10),
    title: productName || 'obligation',
    income: '',
    expense: '',
    recipient: supplierName,
    note: sale.orderNo || '',
  });

  return findObligation_(function (row) {
    return row.id === id;
  });
}

function settlementMenuProductIndex_() {
  var map = {};
  try {
    var catalog = normalizeMenuSheet_({ bumpVersion: false, writeBack: false });
    (catalog.products || []).forEach(function (p) {
      map[p.id] = p;
    });
  } catch (e) {
    // fall through — sheet raw read
  }
  if (!Object.keys(map).length) {
    readRecords_(CONFIG.MENU_SHEET).forEach(function (row) {
      var code = String(row.code || '').trim();
      if (!code) {
        return;
      }
      map[code] = {
        id: code,
        name: row.name,
        requiresSettlement: isTrue_(row.requiresSettlement),
        supplierName: String(row.supplierName || '').trim(),
        supplierCost: numberValue_(row.supplierCost, 0),
      };
    });
  }
  return map;
}

function settlementSnapshotForItem_(item, menuById) {
  var productId = String(item.productId || '').trim();
  var menu = productId ? menuById[productId] : null;
  var requires = false;
  if (item.requiresSettlement === true || item.requiresSettlement === 'TRUE' || item.requiresSettlement === 'true') {
    requires = true;
  } else if (item.requiresSettlement === false || item.requiresSettlement === 'FALSE' || item.requiresSettlement === 'false') {
    requires = false;
  } else if (menu) {
    requires = menu.requiresSettlement === true || isTrue_(menu.requiresSettlement);
  }
  var supplierName = String(
    item.supplierName != null && String(item.supplierName).trim() !== ''
      ? item.supplierName
      : (menu && menu.supplierName) || '',
  ).trim();
  var defaultCost = numberValue_(
    item.supplierCost != null ? item.supplierCost : item.defaultCost,
    numberValue_(menu && menu.supplierCost, 0),
  );
  return {
    requiresSettlement: Boolean(requires),
    productId: productId,
    productName: String(item.service || (menu && menu.name) || productId || '').trim(),
    supplierName: supplierName,
    defaultCost: defaultCost,
  };
}


// ===== merged from MerchantCompany.gs =====
/**
 * Company / multi-device helpers (quota, machineNo, primary device, report ACL).
 * Depends on Code.gs sheet helpers.
 */

function maxExtraDevicesOf_(user) {
  const n = Number(user && user.maxExtraDevices);
  return Number.isFinite(n) && n > 0 ? Math.floor(n) : 0;
}

function maxExtraStaffOf_(user) {
  const n = Number(user && user.maxExtraStaff);
  return Number.isFinite(n) && n > 0 ? Math.floor(n) : 0;
}

/** Max approved devices allowed: 1 + extra quota. */
function maxDevicesAllowed_(user) {
  return 1 + maxExtraDevicesOf_(user);
}

/** diag-/test- ids from login probes must never occupy a shop seat. */
function isPlaceholderDeviceId_(deviceId) {
  const id = String(deviceId || '')
    .trim()
    .toLowerCase();
  if (!id) {
    return true;
  }
  return /^(diag|test|fake|placeholder)([-_]|$)/.test(id);
}

function isQuotaOccupyingDeviceRow_(row) {
  if (!row) {
    return false;
  }
  if (String(row.deviceStatus || '') !== 'approved') {
    return false;
  }
  if (!String(row.userId || '').trim()) {
    return false;
  }
  if (isPlaceholderDeviceId_(row.deviceId)) {
    return false;
  }
  return true;
}

function countApprovedDevices_(userId) {
  const uid = String(userId || '').trim();
  if (!uid) {
    return 0;
  }
  const seen = {};
  let n = 0;
  readRecords_(CONFIG.DEVICES_SHEET).forEach(function (row) {
    if (String(row.userId || '').trim() !== uid) return;
    if (!isQuotaOccupyingDeviceRow_(row)) return;
    const key = String(row.installId || '').trim() || String(row.deviceId || '').trim();
    if (!key || seen[key]) return;
    seen[key] = true;
    n += 1;
  });
  return n;
}

/** Revoke approved/pending diag/test rows so a real POS can take the seat. */
function releasePlaceholderDevices_(userId) {
  const uid = String(userId || '').trim();
  if (!uid) {
    return 0;
  }
  const now = nowIso_();
  let n = 0;
  readRecords_(CONFIG.DEVICES_SHEET).forEach(row => {
    if (String(row.userId || '').trim() !== uid) {
      return;
    }
    if (!isPlaceholderDeviceId_(row.deviceId)) {
      return;
    }
    const status = String(row.deviceStatus || '').trim().toLowerCase();
    if (status !== 'approved' && status !== 'pending') {
      return;
    }
    updateRecord_(CONFIG.DEVICES_SHEET, row._row, {
      deviceStatus: 'revoked',
      isPrimaryDevice: '',
      approvalMarker: '',
      updatedAt: now,
    });
    n += 1;
  });
  return n;
}

function countStaffUnderOwner_(ownerUserId) {
  const oid = String(ownerUserId || '').trim();
  if (!oid) {
    return 0;
  }
  return readRecords_(CONFIG.USERS_SHEET).filter(row => {
    if (!row || !row.id || String(row.id) === oid) {
      return false;
    }
    if (String(row.ownerUserId || '').trim() !== oid) {
      return false;
    }
    const status = String(row.userStatus || 'active').trim().toLowerCase();
    return status !== 'deleted';
  }).length;
}

function companyIdOfUser_(user) {
  if (!user) {
    return '';
  }
  const owner = String(user.ownerUserId || '').trim();
  return owner || String(user.id || '').trim();
}

function companyUserOf_(user) {
  if (!user) {
    return null;
  }
  const cid = companyIdOfUser_(user);
  if (!cid || cid === String(user.id || '')) {
    return user;
  }
  return findUserById_(cid) || user;
}

function formatMachineLabel_(machineNo) {
  const n = Number(machineNo);
  if (!Number.isFinite(n) || n < 1) {
    return '';
  }
  return n + '号机';
}

var MACHINE_JOB_TITLES_ = { '会计': 1, '销售': 1, '员工': 1, '后厨': 1, '仓库': 1 };

/** Empty = follow Users.job_title on this login. Legacy 不限/收银 mapped. */
function normalizeMachineRole_(raw) {
  var s = String(raw || '').trim();
  if (!s || s === '跟帐户' || s === '不限') {
    return '';
  }
  var lower = s.toLowerCase();
  if (lower === 'any' || lower === 'none' || lower === 'all') {
    return '';
  }
  if (MACHINE_JOB_TITLES_[s]) {
    return s;
  }
  if (lower === 'cashier' || s.indexOf('收银') >= 0 || s.indexOf('前台') >= 0) {
    return '销售';
  }
  if (lower === 'kitchen' || s.indexOf('后厨') >= 0 || s.indexOf('厨房') >= 0) {
    return '后厨';
  }
  if (lower === 'warehouse' || lower === 'stock' || s.indexOf('仓库') >= 0 || s.indexOf('库房') >= 0) {
    return '仓库';
  }
  if (lower === 'accountant' || s.indexOf('会计') >= 0) {
    return '会计';
  }
  if (s.indexOf('销售') >= 0) {
    return '销售';
  }
  if (lower === 'staff' || lower === 'employee' || s.indexOf('员工') >= 0) {
    return '员工';
  }
  return '';
}

function effectiveJobTitle_(user, deviceRow) {
  var override = normalizeMachineRole_(deviceRow && deviceRow.machineRole);
  if (override) {
    return override;
  }
  return (typeof normalizeJobTitle_ === 'function' ? normalizeJobTitle_(user && user.jobTitle) : String((user && user.jobTitle) || '')) || '销售';
}

function setDeviceMachineRoleForUser_(userId, hardwareDeviceId, machineRole) {
  const uid = String(userId || '').trim();
  const did = String(hardwareDeviceId || '').trim();
  const role = normalizeMachineRole_(machineRole);
  const row = findDevice_(uid, did);
  if (!row) {
    throw new Error('目标设备不存在。');
  }
  updateRecord_(CONFIG.DEVICES_SHEET, row._row, {
    machineRole: role,
    updatedAt: nowIso_(),
  });
  return { ok: true, userId: uid, deviceId: did, machineRole: role };
}

/** Staff line for ledger / reports: displayName · 1号机 */
function formatStaffWithMachine_(createdBy, machineNo) {
  const name = String(createdBy || '').trim();
  const label = formatMachineLabel_(machineNo);
  if (name && label) {
    return name + ' · ' + label;
  }
  return name || label || '';
}

function nextMachineNoForUser_(userId) {
  const uid = String(userId || '').trim();
  const used = {};
  readRecords_(CONFIG.DEVICES_SHEET).forEach(row => {
    if (String(row.userId || '').trim() !== uid) {
      return;
    }
    const n = Number(row.machineNo);
    if (Number.isFinite(n) && n >= 1) {
      used[n] = true;
    }
  });
  let i = 1;
  while (used[i]) {
    i += 1;
  }
  return i;
}

function hasPrimaryDevice_(userId) {
  const uid = String(userId || '').trim();
  return readRecords_(CONFIG.DEVICES_SHEET).some(
    row =>
      String(row.userId || '').trim() === uid &&
      isQuotaOccupyingDeviceRow_(row) &&
      isTruthyFlag_(row.isPrimaryDevice),
  );
}

function isTruthyFlag_(value) {
  const v = String(value || '')
    .trim()
    .toLowerCase();
  return v === 'true' || v === '1' || v === 'yes' || v === 'y';
}

/**
 * Approve device under quota; assign machineNo / owner / primary.
 * @returns {{ok:boolean, record?:object, error?:string}}
 */
function approveDeviceUnderQuota_(user, device, p9Ok) {
  if (isPlaceholderDeviceId_(device && device.id)) {
    return { ok: false, error: '测试/占位设备不能占用登录席位。' };
  }
  const publicUser = user.id ? user : toPublicUser_(user);
  const fullUser = findUserById_(publicUser.id) || user;
  if (!isPlaceholderDeviceId_(device && device.id)) {
    releasePlaceholderDevices_(fullUser.id);
  }
  const adopted = adoptDeviceFingerprint_(fullUser, device, p9Ok);
  if (adopted && String(adopted.deviceStatus || '') === 'approved' && String(adopted.deviceId) === String(device.id)) {
    return { ok: true, record: adopted, reusedInstall: true };
  }
  const approvedBefore = countApprovedDevices_(fullUser.id);
  const allowed = maxDevicesAllowed_(fullUser);
  if (approvedBefore >= allowed) {
    return {
      ok: false,
      error: '已达设备上限（需在商户管理中添加设备配额）。',
    };
  }

  let record = findDevice_(fullUser.id, device.id);
  record = upsertPendingDevice_(fullUser, device, record, p9Ok);
  const companyId = companyIdOfUser_(fullUser);
  const machineNo = Number(record.machineNo) > 0 ? Number(record.machineNo) : nextMachineNoForUser_(fullUser.id);
  // Auto-primary only for the first approved machine on this account.
  // If other approved machines exist without a primary, admin must 换机/setPrimary.
  const makePrimary = approvedBefore === 0;

  updateRecord_(CONFIG.DEVICES_SHEET, record._row, {
    approvalMarker: '',
    deviceStatus: 'approved',
    lastValidatedAt: nowIso_(),
    updatedAt: nowIso_(),
    p9Match: p9Ok === false ? 'false' : 'true',
    installId: (device && device.installId) || record.installId || '',
    ownerUserId: companyId,
    machineNo: machineNo,
    isPrimaryDevice: makePrimary ? 'TRUE' : '',
  });

  record = findDevice_(fullUser.id, device.id);
  if (typeof ensureBillingSeatForDevice_ === 'function') {
    try {
      ensureBillingSeatForDevice_(fullUser, record);
    } catch (e) {}
  }
  return { ok: true, record: record };
}

/**
 * Explicit admin *** approve: ignore quota, raise maxExtraDevices if needed.
 * Phone + Ubuntu / extra POS must be able to login after the marker is set.
 */
function forceApproveDevice_(user, device, p9Ok) {
  if (isPlaceholderDeviceId_(device && device.id)) {
    return { ok: false, error: '测试/占位设备不能占用登录席位。' };
  }
  const publicUser = user.id ? user : toPublicUser_(user);
  const fullUser = findUserById_(publicUser.id) || user;
  releasePlaceholderDevices_(fullUser.id);
  const adopted = adoptDeviceFingerprint_(fullUser, device, p9Ok);
  if (adopted && String(adopted.deviceStatus || '') === 'approved' && String(adopted.deviceId) === String(device.id)) {
    return { ok: true, record: adopted, quotaRaised: false, reusedInstall: true };
  }
  const replacement = findReusableDeviceRow_(fullUser.id, device);
  collapseSiblingInstallRows_(fullUser.id, device && device.installId, device && device.id);
  const approvedBefore = countApprovedDevices_(fullUser.id);
  const allowed = maxDevicesAllowed_(fullUser);
  if (approvedBefore >= allowed && fullUser._row && !replacement) {
    updateRecord_(CONFIG.USERS_SHEET, fullUser._row, {
      maxExtraDevices: approvedBefore,
      updatedAt: nowIso_(),
    });
    fullUser.maxExtraDevices = approvedBefore;
  }

  let record = findDevice_(fullUser.id, device.id);
  record = upsertPendingDevice_(fullUser, device, record, p9Ok);
  const companyId = companyIdOfUser_(fullUser);
  const machineNo = Number(record.machineNo) > 0 ? Number(record.machineNo) : nextMachineNoForUser_(fullUser.id);
  const makePrimary = approvedBefore === 0;

  updateRecord_(CONFIG.DEVICES_SHEET, record._row, {
    approvalMarker: '',
    deviceStatus: 'approved',
    lastValidatedAt: nowIso_(),
    updatedAt: nowIso_(),
    p9Match: p9Ok === false ? 'false' : 'true',
    installId: (device && device.installId) || record.installId || '',
    ownerUserId: companyId,
    machineNo: machineNo,
    isPrimaryDevice: makePrimary ? 'TRUE' : '',
  });

  record = findDevice_(fullUser.id, device.id);
  if (typeof ensureBillingSeatForDevice_ === 'function') {
    try {
      ensureBillingSeatForDevice_(fullUser, record);
    } catch (e) {}
  }
  return { ok: true, record: record, quotaRaised: approvedBefore >= allowed && !replacement };
}

/** Shop POS: 会计 / 销售 / 员工 / 后厨 / 仓库. 会计 = company report + cross-account menu. */
function normalizeJobTitle_(raw) {
  var s = String(raw || '').trim();
  if (!s) return '';
  if (s === '会计' || s === '销售' || s === '员工' || s === '后厨' || s === '仓库') return s;
  var lower = s.toLowerCase();
  if (lower === 'accountant' || s.indexOf('会计') >= 0) return '会计';
  if (lower === 'sales' || lower === 'sale' || lower === 'cashier' || s.indexOf('销售') >= 0 || s.indexOf('收银') >= 0 || s.indexOf('前台') >= 0) {
    return '销售';
  }
  if (lower === 'kitchen' || s.indexOf('后厨') >= 0 || s.indexOf('厨房') >= 0) return '后厨';
  if (lower === 'warehouse' || lower === 'stock' || s.indexOf('仓库') >= 0 || s.indexOf('库房') >= 0) return '仓库';
  if (lower === 'staff' || lower === 'employee' || s.indexOf('员工') >= 0) return '员工';
  return '员工';
}

function roleForJobTitle_(currentRole, jobTitle) {
  var role = String(currentRole || '').trim();
  var lower = role.toLowerCase();
  if (lower === 'super_admin' || lower === 'pos_admin' || lower === 'admin' || lower === 'superadmin' || lower === 'posadmin') {
    return role || 'staff';
  }
  return normalizeJobTitle_(jobTitle) === '会计' ? 'accountant' : 'staff';
}

function isAccountantUser_(user) {
  if (!user) {
    return false;
  }
  const role = String(user.role || '')
    .trim()
    .toLowerCase();
  if (role === 'accountant') {
    return true;
  }
  return normalizeJobTitle_(user.jobTitle) === '会计';
}

function isAdminOrAccountant_(user) {
  if (!user) {
    return false;
  }
  const role = String(user.role || '')
    .trim()
    .toLowerCase();
  if (role === 'admin' || role === 'super_admin' || user.id === 'super-admin') {
    return true;
  }
  return isAccountantUser_(user);
}

function findDeviceRowByHardwareId_(userId, hardwareDeviceId) {
  return findDevice_(userId, hardwareDeviceId);
}

function isPrimaryDeviceRow_(row) {
  return !!(row && isTruthyFlag_(row.isPrimaryDevice) && String(row.deviceStatus || '') === 'approved');
}

/** Earliest approved device by createdAt (join order). */
function listApprovedDevicesByJoinOrder_(userId) {
  const uid = String(userId || '').trim();
  return readRecords_(CONFIG.DEVICES_SHEET)
    .filter(
      row =>
        String(row.userId || '').trim() === uid &&
        String(row.deviceStatus || '') === 'approved',
    )
    .sort((a, b) => {
      const ta = new Date(a.createdAt || a.updatedAt || 0).getTime() || 0;
      const tb = new Date(b.createdAt || b.updatedAt || 0).getTime() || 0;
      if (ta !== tb) {
        return ta - tb;
      }
      return Number(a._row || 0) - Number(b._row || 0);
    });
}

/**
 * @deprecated Do not call — primary must never auto-transfer.
 * Kept as no-op so any stale callers cannot reassign primary by join order.
 */
function ensurePrimaryByJoinOrder_(userId) {
  return null;
}

/**
 * Full-report feature only when multi-account company OR multi-device on this account.
 * Single shop + single device: no special full-report UI (local report is enough).
 */
function companyNeedsFullReportFeature_(user) {
  if (!user || !user.id) {
    return false;
  }
  if (user.id === 'super-admin' || String(user.role || '') === 'super_admin') {
    return true;
  }
  const companyId = companyIdOfUser_(user);
  const members = companyMemberUserIds_(companyId);
  if (members.length > 1) {
    return true;
  }
  // One account, multiple machines
  return countApprovedDevices_(user.id) > 1;
}

function canDownloadFullReport_(user, deviceRow) {
  if (!user) {
    return false;
  }
  if (user.id === 'super-admin' || String(user.role || '') === 'super_admin') {
    return true;
  }
  if (!isAdminOrAccountant_(user) && effectiveJobTitle_(user, deviceRow) !== '会计') {
    return false;
  }
  if (!companyNeedsFullReportFeature_(user)) {
    return false;
  }
  if (!deviceRow || !deviceRow.deviceId) {
    return false;
  }
  // Primary is only changed by admin 换机/setPrimary — never auto-heal here.
  return isPrimaryDeviceRow_(deviceRow);
}

function companyMemberUserIds_(companyId) {
  const cid = String(companyId || '').trim();
  if (!cid) {
    return [];
  }
  const ids = [cid];
  readRecords_(CONFIG.USERS_SHEET).forEach(row => {
    if (row && row.id && String(row.ownerUserId || '').trim() === cid) {
      ids.push(String(row.id));
    }
  });
  return ids;
}

function attachCompanySessionFields_(sessionPayload, user, device) {
  const full = findUserById_(user.id) || user;
  const company = companyUserOf_(full);
  const deviceRow = findDevice_(user.id, device && device.id);
  const machineNo = deviceRow ? Number(deviceRow.machineNo) || 0 : 0;
  const isPrimary = isPrimaryDeviceRow_(deviceRow);
  const needsFull = companyNeedsFullReportFeature_(full);
  return Object.assign({}, sessionPayload, {
    machineNo: machineNo || '',
    machineLabel: formatMachineLabel_(machineNo),
    machineRole: normalizeMachineRole_(deviceRow && deviceRow.machineRole),
    effectiveJobTitle: effectiveJobTitle_(full, deviceRow),
    deviceRank: isPrimary ? '主机' : '次机',
    isPrimaryDevice: isPrimary,
    companyId: companyIdOfUser_(full),
    companyPhone: (company && company.phone) || user.phone || '',
    companyDisplayName: (company && (company.displayName || company.phone)) || user.displayName || '',
    canDownloadFullReport: needsFull && canDownloadFullReport_(full, deviceRow),
    needsFullReportFeature: needsFull,
    jobTitle: String(full.jobTitle || ''),
    ownerUserId: String(full.ownerUserId || ''),
    maxExtraDevices: maxExtraDevicesOf_(full),
    maxExtraStaff: maxExtraStaffOf_(full),
  });
}

function setPrimaryDeviceForUser_(userId, hardwareDeviceId) {
  const uid = String(userId || '').trim();
  const did = String(hardwareDeviceId || '').trim();
  const rows = readRecords_(CONFIG.DEVICES_SHEET).filter(
    row => String(row.userId || '').trim() === uid && String(row.deviceStatus || '') === 'approved',
  );
  let found = false;
  rows.forEach(row => {
    const isTarget = String(row.deviceId || '').trim() === did;
    if (isTarget) {
      found = true;
    }
    updateRecord_(CONFIG.DEVICES_SHEET, row._row, {
      isPrimaryDevice: isTarget ? 'TRUE' : '',
      updatedAt: nowIso_(),
    });
  });
  if (!found) {
    throw new Error('目标设备不存在或未批准。');
  }
  return { ok: true, userId: uid, deviceId: did };
}

/** Hard-delete device row + sessions (+ billing seat if helper exists). */
function hardDeleteDeviceByRow_(deviceRow) {
  if (!deviceRow || !deviceRow._row) {
    return;
  }
  const userId = String(deviceRow.userId || '');
  const deviceId = String(deviceRow.deviceId || '');
  readRecords_(CONFIG.SESSIONS_SHEET).forEach(session => {
    if (
      String(session.userId || '') === userId &&
      String(session.deviceId || '') === deviceId &&
      !session.revokedAt
    ) {
      updateRecord_(CONFIG.SESSIONS_SHEET, session._row, { revokedAt: nowIso_() });
    }
  });
  if (typeof deleteBillingSeat_ === 'function') {
    try {
      deleteBillingSeat_(userId, deviceId);
    } catch (e) {}
  }
  deleteRecordRow_(CONFIG.DEVICES_SHEET, deviceRow._row);
}

function deleteRecordRow_(sheetName, rowNumber) {
  const sheet = getSpreadsheet_().getSheetByName(sheetName);
  if (!sheet || !rowNumber || rowNumber < 2) {
    return;
  }
  sheet.deleteRow(rowNumber);
}

function hardDeleteUserAccount_(userId) {
  const uid = String(userId || '').trim();
  const user = findUserById_(uid);
  if (!user) {
    throw new Error('账号不存在。');
  }
  const staffUnder = readRecords_(CONFIG.USERS_SHEET).filter(
    row => row && row.id && String(row.ownerUserId || '').trim() === uid,
  );
  if (staffUnder.length) {
    throw new Error(
      '该公司主账户下仍有员工，请先删除或换人处理下属后再删主账户：' +
        staffUnder
          .map(s => String(s.phone || s.displayName || s.id))
          .join(', '),
    );
  }
  const devices = readRecords_(CONFIG.DEVICES_SHEET).filter(
    row => String(row.userId || '').trim() === uid,
  );
  // Delete higher row numbers first so indices stay valid.
  devices
    .slice()
    .sort((a, b) => Number(b._row) - Number(a._row))
    .forEach(row => hardDeleteDeviceByRow_(row));

  readRecords_(CONFIG.SESSIONS_SHEET)
    .filter(s => String(s.userId || '') === uid)
    .slice()
    .sort((a, b) => Number(b._row) - Number(a._row))
    .forEach(s => {
      if (!s.revokedAt) {
        updateRecord_(CONFIG.SESSIONS_SHEET, s._row, { revokedAt: nowIso_() });
      }
    });

  if (typeof deleteAllBillingSeatsForUser_ === 'function') {
    try {
      deleteAllBillingSeatsForUser_(uid);
    } catch (e) {}
  }

  deleteRecordRow_(CONFIG.USERS_SHEET, user._row);
  return { ok: true, deletedUserId: uid, devicesRemoved: devices.length };
}

function defaultMerchantOpsFee_() {
  return Math.max(0, Number(getAdminConfig_('MERCHANT_OPS_FEE_DEFAULT', false) || '100000'));
}

/**
 * Company members for admin / 会计 — used by App cross-account menu prefs.
 * Returns id / phone / displayName / jobTitle / selectedGroupIds.
 */
function listCompanyMembers_(payload) {
  const actor = requireSessionUser_(payload.token);
  const full = findUserById_(actor.id) || actor;
  if (!isAdminOrAccountant_(full)) {
    throw new Error('仅管理员或会计可查看公司账号。');
  }
  const cid = companyIdOfUser_(full);
  if (!cid) {
    return { members: [] };
  }
  const memberIds = companyMemberUserIds_(cid);
  const prefRows = readRecords_(CONFIG.USER_MENU_SHEET);
  const selectedByUser = {};
  prefRows.forEach(row => {
    if (!row || !row.userId || !row.groupId) {
      return;
    }
    if (typeof isTrue_ === 'function' ? !isTrue_(row.selected) : !isTruthyFlag_(row.selected)) {
      return;
    }
    const uid = String(row.userId);
    if (!selectedByUser[uid]) {
      selectedByUser[uid] = [];
    }
    selectedByUser[uid].push(String(row.groupId));
  });
  const members = [];
  memberIds.forEach(id => {
    const row = findUserById_(id);
    if (!row || !isUserActive_(row)) {
      return;
    }
    members.push({
      id: row.id,
      phone: row.phone || '',
      displayName: row.displayName || row.phone || row.id,
      jobTitle: String(row.jobTitle || ''),
      ownerUserId: String(row.ownerUserId || ''),
      role: row.role || 'staff',
      selectedGroupIds: selectedByUser[String(row.id)] || [],
    });
  });
  return { members: members };
}


// ===== merged from FxRates.gs =====
/**
 * Lukice POS 4.0 — FX rates via Google Finance formulas on hidden sheet `_FxRates`.
 * App action: getFxRates (admin). Manual overrides live on device (sqflite).
 *
 * rateToLak = how many LAK for 1 unit of foreign (USD≈21000+, never a tiny 0.0000x).
 *
 * Reserved for later merchant allowlist (not enforced in this version):
 *   AdminConfig key `fx_allowed_phones` = comma/space separated phones or userIds.
 */

var FX_RATES_SHEET = '_FxRates';
var FX_TZ = 'Asia/Vientiane';

var FX_GOOGLE_CODES = ['USD', 'CNY', 'THB', 'EUR', 'GBP'];

/** 1 CODE → LAK；若直连无数据则用 1/(LAK→CODE)。 */
function fxLakFormula_(code) {
  var direct = 'GOOGLEFINANCE("CURRENCY:' + code + 'LAK")';
  var inverse = '1/GOOGLEFINANCE("CURRENCY:LAK' + code + '")';
  return '=IFERROR(' + direct + ',IFERROR(' + inverse + ',""))';
}

function ensureFxRatesSheet_() {
  var ss = typeof getSpreadsheet_ === 'function' ? getSpreadsheet_() : SpreadsheetApp.getActiveSpreadsheet();
  var sheet = ss.getSheetByName(FX_RATES_SHEET);
  var created = false;
  if (!sheet) {
    sheet = ss.insertSheet(FX_RATES_SHEET);
    created = true;
  }

  var header = sheet.getRange(1, 1, 1, 5).getValues()[0];
  var needsSeed =
    created ||
    String(header[0] || '') !== 'code' ||
    sheet.getLastRow() < 7;

  if (needsSeed) {
    sheet.clear();
    sheet.getRange(1, 1, 1, 5).setValues([['code', 'pair', 'rateToLak', 'updatedAt', 'note']]);
    sheet.getRange(1, 1, 1, 5).setFontWeight('bold');
  }

  // Always refresh formulas (fixes inverted / blank USDLAK on older sheets).
  var data = [
    ['USD', 'USDLAK', fxLakFormula_('USD'), '', 'Google Finance (direct or 1/LAKUSD)'],
    ['CNY', 'CNYLAK', fxLakFormula_('CNY'), '', 'Google Finance'],
    ['THB', 'THBLAK', fxLakFormula_('THB'), '', 'Google Finance'],
    ['EUR', 'EURLAK', fxLakFormula_('EUR'), '', 'Google Finance'],
    ['GBP', 'GBPLAK', fxLakFormula_('GBP'), '', 'Google Finance'],
    ['USDT', 'USDTLAK', '=IFERROR(C2,"")', '', 'Anchored 1:1 to USD rate (C2)'],
  ];
  sheet.getRange(2, 1, data.length, 5).setValues(data);
  for (var i = 0; i < data.length; i++) {
    var r = 2 + i;
    sheet.getRange(r, 4).setFormula('=IF(C' + r + '="","",TEXT(NOW(),"yyyy-MM-dd HH:mm:ss"))');
  }
  // LAK rates are large integers — avoid sheet formats that show 0.0000x.
  sheet.getRange(2, 3, data.length, 1).setNumberFormat('#,##0.00');

  try {
    sheet.hideSheet();
  } catch (e) {}

  return {
    ok: true,
    sheet: FX_RATES_SHEET,
    seeded: needsSeed,
    formulasRefreshed: true,
    currencies: FX_GOOGLE_CODES.concat(['USDT']),
    allowlistKey: 'fx_allowed_phones',
  };
}

/** Normalize to 1 foreign = N LAK (N should be >> 1 for USD/CNY/…). */
function normalizeRateToLak_(code, n) {
  if (!isFinite(n) || n <= 0) {
    return NaN;
  }
  // Inverted quote (LAK→foreign) looks like 0.00004x — flip it.
  if (n < 1) {
    n = 1 / n;
  }
  // Sanity: LAK pairs are never below ~100 for major FX.
  if (n < 10) {
    return NaN;
  }
  return n;
}

function getFxRates_(payload) {
  if (typeof requireAdminUser_ === 'function') {
    requireAdminUser_(payload && payload.token);
  }
  ensureFxRatesSheet_();
  SpreadsheetApp.flush();
  // Give GOOGLEFINANCE a moment after formula rewrite.
  Utilities.sleep(800);
  SpreadsheetApp.flush();

  var ss = typeof getSpreadsheet_ === 'function' ? getSpreadsheet_() : SpreadsheetApp.getActiveSpreadsheet();
  var sheet = ss.getSheetByName(FX_RATES_SHEET);
  if (!sheet || sheet.getLastRow() < 2) {
    throw new Error('FX sheet missing. Run setupAllOnce / ensureFxRatesSheet_.');
  }

  var last = sheet.getLastRow();
  var numRows = last - 1;
  var values = sheet.getRange(2, 1, numRows, 3).getValues();
  var rates = {};
  var missing = [];
  values.forEach(function (row) {
    var code = String(row[0] || '').trim().toUpperCase();
    if (!code || code === 'LAK') {
      return;
    }
    var raw = row[2];
    var n = typeof raw === 'number' ? raw : parseFloat(String(raw).replace(/,/g, ''));
    n = normalizeRateToLak_(code, n);
    if (!isFinite(n) || n <= 0) {
      missing.push(code);
      return;
    }
    rates[code] = n;
  });

  if (!rates.USDT && rates.USD) {
    rates.USDT = rates.USD;
  }

  return {
    businessDate: Utilities.formatDate(new Date(), FX_TZ, 'yyyy-MM-dd'),
    source: 'google',
    rates: rates,
    missing: missing,
    fetchedAt: Utilities.formatDate(new Date(), FX_TZ, "yyyy-MM-dd'T'HH:mm:ssXXX"),
    base: 'LAK',
  };
}

function ensureFxRatesSheet() {
  var result = ensureFxRatesSheet_();
  try {
    SpreadsheetApp.getUi().alert('FX sheet ready: ' + result.sheet);
  } catch (e) {}
  return result;
}


// ===== merged from P9Update.gs =====
/**
 * 5.0 多平台自动更新（Drive，与 2.0 / 4.0 文件夹隔离）
 *
 * 命名：
 *   lukice_pos-{channel}-5.0-{versionCode}.{ext}
 *   lukice_pos-{channel}-5.0-{versionName}_{versionCode}.{ext}
 *   lukice_pos-{channel}-5.0-latest.{ext}
 *
 * Drive 文件夹：LukicePOS-Releases-5.0
 * channel: p9（v7a）· android（arm64 手机）· api22（SUNMI V1）· linux→zip · win→zip
 */

var P9_UPDATE_APK_PREFIX = 'lukice_pos-p9-5.0';
var ANDROID_UPDATE_APK_PREFIX = 'lukice_pos-android-5.0';
var API22_UPDATE_APK_PREFIX = 'lukice_pos-api22-5.0';
var P9_UPDATE_FOLDER_NAME_DEFAULT = 'LukicePOS-Releases-5.0';
/** 4.0 现网更新夹，5.0 禁止回退到这里 */
var P9_UPDATE_FOLDER_ID_LEGACY_40 = '1gWAQrQ3K_WQZQ0s_2Yh0KB9DwILk5jrU';

/**
 * @return {{channel:string, prefix:string, ext:string, artifactType:string}|null}
 */
function resolveUpdateChannel_(platform) {
  var p = String(platform || 'android').trim().toLowerCase();
  if (p === 'linux' || p === 'ubuntu') {
    return {
      channel: 'linux',
      prefix: 'lukice_pos-linux-5.0',
      ext: 'zip',
      artifactType: 'zip',
    };
  }
  if (p === 'win' || p === 'windows') {
    return {
      channel: 'win',
      prefix: 'lukice_pos-win-5.0',
      ext: 'zip',
      artifactType: 'zip',
    };
  }
  // V1 / api22：ABI 也是 v7a，但包名不同，禁止落到 p9。
  if (p === 'api22' || p === 'v1' || p === 'v1b18' || p === 'sunmi-v1') {
    return {
      channel: 'api22',
      prefix: API22_UPDATE_APK_PREFIX,
      ext: 'apk',
      artifactType: 'apk',
    };
  }
  if (p === 'p9' || p === 'v7a' || p === 'armeabi-v7a' || p === 'android-arm') {
    return {
      channel: 'p9',
      prefix: P9_UPDATE_APK_PREFIX,
      ext: 'apk',
      artifactType: 'apk',
    };
  }
  if (
    p === 'android' ||
    p === '' ||
    p === 'phone' ||
    p === 'arm64' ||
    p === 'arm64-v8a' ||
    p === 'android-arm64' ||
    p === 'android-generic' ||
    p === 'android_other'
  ) {
    return {
      channel: 'android',
      prefix: ANDROID_UPDATE_APK_PREFIX,
      ext: 'apk',
      artifactType: 'apk',
    };
  }
  return null;
}

/**
 * 从公开 URL 拉包进 LukicePOS-Releases-5.0（SA 无 Drive 配额时用）。
 * payload.files = [{ url, name }, ...]
 */
function import50ReleaseFiles_(files) {
  var folderId = ensureP9UpdateFolderId_();
  var folder = DriveApp.getFolderById(folderId);
  try {
    folder.setSharing(DriveApp.Access.ANYONE_WITH_LINK, DriveApp.Permission.VIEW);
  } catch (e) {}
  setAdminConfig_(
    'P9_UPDATE_FOLDER_ID',
    folderId,
    'Drive folder LukicePOS-Releases-5.0 (lukice_pos-{channel}-5.0-*)',
  );
  var list = files || [];
  var saved = [];
  for (var i = 0; i < list.length; i++) {
    var item = list[i] || {};
    var url = String(item.url || '').trim();
    var name = String(item.name || '').trim();
    if (!url || !name) continue;
    saved.push(saveUrlIntoUpdateFolder_(folder, url, name));
  }
  var release = scanP9ReleaseInFolder_(folderId);
  if (release) {
    cacheP9ReleaseToAdminConfig_(release);
  }
  return {
    ok: true,
    folderId: folderId,
    folderUrl: folder.getUrl(),
    saved: saved,
    release: release,
  };
}

/** @deprecated 用 import50ReleaseFiles_ */
function import50ReleasesFromUrls(p9Url, linuxUrl, androidUrl) {
  var files = [];
  if (p9Url) files.push({ url: String(p9Url).trim(), name: 'lukice_pos-p9-5.0-latest.apk' });
  if (androidUrl) files.push({ url: String(androidUrl).trim(), name: 'lukice_pos-android-5.0-latest.apk' });
  if (linuxUrl) files.push({ url: String(linuxUrl), name: 'lukice_pos-linux-5.0-latest.zip' });
  return import50ReleaseFiles_(files);
}

function saveUrlIntoUpdateFolder_(folder, url, fileName) {
  var resp = UrlFetchApp.fetch(url, { muteHttpExceptions: true, followRedirects: true });
  var code = resp.getResponseCode();
  if (code < 200 || code >= 300) {
    throw new Error(fileName + ' fetch HTTP ' + code);
  }
  var blob = resp.getBlob().setName(fileName);
  var existing = folder.getFilesByName(fileName);
  while (existing.hasNext()) {
    existing.next().setTrashed(true);
  }
  var file = folder.createFile(blob);
  try {
    file.setSharing(DriveApp.Access.ANYONE_WITH_LINK, DriveApp.Permission.VIEW);
  } catch (e) {}
  return { fileId: file.getId(), name: file.getName(), size: Number(file.getSize()) || 0 };
}

function setupP9UpdateOnce() {
  var folderId = ensureP9UpdateFolderId_();
  var folder = DriveApp.getFolderById(folderId);
  try {
    folder.setSharing(DriveApp.Access.ANYONE_WITH_LINK, DriveApp.Permission.VIEW);
  } catch (e) {
    // 文件夹共享失败不阻断；单个文件仍会在扫描时尝试设为「知道链接可查看」
  }

  setAdminConfig_(
    'P9_UPDATE_FOLDER_ID',
    folderId,
    'Drive folder LukicePOS-Releases-5.0 (lukice_pos-{channel}-5.0-*)',
  );
  setAdminConfig_('P9_UPDATE_VERSION_NAME', '', 'Cleared when binding 5.0 folder');
  setAdminConfig_('P9_UPDATE_VERSION_CODE', '0', 'Cleared when binding 5.0 folder');
  setAdminConfig_('P9_UPDATE_DRIVE_FILE_ID', '', 'Cleared when binding 5.0 folder');

  removeP9UpdateScanTriggerSilent_();

  var release = scanP9ReleaseInFolder_(folderId);
  if (release) {
    cacheP9ReleaseToAdminConfig_(release);
  }

  var lines = [
    '5.0 多平台更新已就绪（与 4.0 Drive 夹隔离）。App 检查更新时按 platform 扫本文件夹。',
    '文件夹: ' + folder.getUrl(),
    'ID: ' + folderId,
    '',
    '命名（同一文件夹，前缀区分平台）：',
    '  lukice_pos-p9-5.0-{versionCode}.apk        ← P9 / 32 位 v7a',
    '  lukice_pos-android-5.0-{versionCode}.apk   ← 手机 / 64 位 arm64',
    '  lukice_pos-linux-5.0-{versionCode}.zip',
    '  lukice_pos-win-5.0-{versionCode}.zip',
    '',
    '不必再改 AdminConfig 的 VERSION / FILE_ID。',
    'App：设置 → 检查更新（安卓含 P9→android；Ubuntu→linux）。',
  ];
  if (release) {
    lines.push('', '当前 Android: ' + release.fileName + ' → ' + release.versionName + '+' + release.versionCode);
  } else {
    lines.push('', '文件夹里还没有符合命名的 Android APK。');
  }
  alertOrLog_(lines.join('\n'));
  return { ok: true, folderId: folderId, release: release, folderUrl: folder.getUrl() };
}

/** 表格菜单可用 alert；编辑器直接运行则写 Logger（避免 getUi 报错）。 */
function alertOrLog_(message) {
  try {
    SpreadsheetApp.getUi().alert(String(message || ''));
  } catch (e) {
    Logger.log(String(message || ''));
  }
}

function removeP9UpdateScanTrigger() {
  var removed = removeP9UpdateScanTriggerSilent_();
  alertOrLog_('已删除 P9 更新扫描定时器（若有）：' + removed);
  return { ok: true, removed: removed };
}

function removeP9UpdateScanTriggerSilent_() {
  var removed = 0;
  ScriptApp.getProjectTriggers().forEach(function (t) {
    if (t.getHandlerFunction() === 'syncP9UpdateFromDrive') {
      ScriptApp.deleteTrigger(t);
      removed += 1;
    }
  });
  return removed;
}

/** 菜单：扫描文件夹并刷新 AdminConfig 缓存（手动；仅缓存 P9）。 */
function syncP9UpdateFromDrive() {
  var folderId = resolveUpdateFolderId_();
  if (!folderId) {
    var miss = { ok: false, message: '未配置 P9_UPDATE_FOLDER_ID。请先跑 setupP9UpdateOnce()' };
    alertOrLog_(miss.message);
    return miss;
  }
  var release = scanP9ReleaseInFolder_(folderId);
  if (!release) {
    var empty = { ok: true, found: false, message: '文件夹内无匹配 P9 APK' };
    alertOrLog_(empty.message);
    return empty;
  }
  cacheP9ReleaseToAdminConfig_(release);
  var ok = {
    ok: true,
    found: true,
    versionName: release.versionName,
    versionCode: release.versionCode,
    driveFileId: release.driveFileId,
    fileName: release.fileName,
  };
  alertOrLog_('已同步: ' + release.fileName + '\n' + release.versionName + '+' + release.versionCode);
  return ok;
}

/**
 * 供 getAppUpdate_ 调用：按 channel 实时扫描；失败则 null。
 * @param {{channel:string, prefix:string, ext:string, artifactType:string}} channelMeta
 */
function resolveReleaseForUpdate_(channelMeta) {
  var folderId = resolveUpdateFolderId_();
  if (!folderId || !channelMeta) {
    return null;
  }
  try {
    var release = scanReleaseInFolder_(folderId, channelMeta.prefix, channelMeta.ext);
    if (release) {
      release.channel = channelMeta.channel;
      release.artifactType = channelMeta.artifactType;
      if (channelMeta.channel === 'android') {
        try {
          cacheP9ReleaseToAdminConfig_(release);
        } catch (e) {}
      }
    }
    return release;
  } catch (error) {
    Logger.log('resolveReleaseForUpdate_ failed: ' + error);
    return null;
  }
}

/** @deprecated 用 resolveReleaseForUpdate_；保留给旧调用。 */
function resolveP9ReleaseForUpdate_() {
  return resolveReleaseForUpdate_(resolveUpdateChannel_('p9'));
}

function isLegacy40UpdateFolderId_(id) {
  return String(id || '').trim() === P9_UPDATE_FOLDER_ID_LEGACY_40;
}

/** AdminConfig 里的 5.0 更新夹；忽略 4.0 现网夹 ID。 */
function resolveUpdateFolderId_() {
  var existing = String(getAdminConfig_('P9_UPDATE_FOLDER_ID', false) || '').trim();
  if (!existing || isLegacy40UpdateFolderId_(existing)) {
    return '';
  }
  return existing;
}

function ensureP9UpdateFolderId_() {
  var existing = resolveUpdateFolderId_();
  if (existing) {
    try {
      DriveApp.getFolderById(existing);
      return existing;
    } catch (e) {
      // recreate below
    }
  }

  var folders = DriveApp.getFoldersByName(P9_UPDATE_FOLDER_NAME_DEFAULT);
  if (folders.hasNext()) {
    return folders.next().getId();
  }
  return DriveApp.createFolder(P9_UPDATE_FOLDER_NAME_DEFAULT).getId();
}

/** @deprecated 不再安装小时扫描；仅用于清理旧触发器时兼容。 */
function installP9UpdateScanTrigger_() {
  removeP9UpdateScanTriggerSilent_();
}

/**
 * @return {{versionName:string, versionCode:number, driveFileId:string, fileName:string, fileSize:number}|null}
 */
function scanP9ReleaseInFolder_(folderId) {
  return scanReleaseInFolder_(folderId, P9_UPDATE_APK_PREFIX, 'apk');
}

/**
 * 通用：扫文件夹内匹配 prefix + ext 的最大 versionCode。
 * @return {{versionName:string, versionCode:number, driveFileId:string, fileName:string, fileSize:number}|null}
 */
function scanReleaseInFolder_(folderId, prefix, ext) {
  var folder = DriveApp.getFolderById(folderId);
  var files = folder.getFiles();
  var best = null;
  var safeExt = String(ext || 'apk').replace(/^\./, '').toLowerCase();

  while (files.hasNext()) {
    var file = files.next();
    var parsed = parseReleaseFileMeta_(file, prefix, safeExt);
    if (!parsed) {
      continue;
    }
    if (!best || parsed.versionCode > best.versionCode) {
      best = parsed;
    } else if (best && parsed.versionCode === best.versionCode) {
      if (file.getLastUpdated().getTime() > best._updatedMs) {
        best = parsed;
      }
    }
  }

  if (!best) {
    return null;
  }

  try {
    best.file.setSharing(DriveApp.Access.ANYONE_WITH_LINK, DriveApp.Permission.VIEW);
  } catch (e) {}

  return {
    versionName: best.versionName,
    versionCode: best.versionCode,
    driveFileId: best.file.getId(),
    fileName: best.fileName,
    fileSize: Number(best.file.getSize()) || 0,
  };
}

function parseReleaseFileMeta_(file, prefix, ext) {
  var name = String(file.getName() || '');
  var extRe = new RegExp('\\.' + escapeRegExp_(ext) + '$', 'i');
  if (!extRe.test(name)) {
    return null;
  }

  var versionName = '';
  var versionCode = 0;
  var pref = escapeRegExp_(prefix);

  // lukice_pos-…-5.0-5.0.260818_51000001.ext
  // api22 长名：lukice_pos-api22-5.0-5.0.260818-api22_61000004.apk（versionName 带 -api22）
  var m = name.match(
    new RegExp(
      '^' + pref + '-(\\d+\\.\\d+\\.\\d+(?:-api22)?)[_+](\\d+)\\.' + escapeRegExp_(ext) + '$',
      'i',
    ),
  );
  if (m) {
    versionName = m[1];
    versionCode = Number(m[2]);
  }

  // lukice_pos-…-5.0-50000001.ext
  if (!versionCode) {
    m = name.match(new RegExp('^' + pref + '-(\\d+)\\.' + escapeRegExp_(ext) + '$', 'i'));
    if (m) {
      versionCode = Number(m[1]);
      versionName = versionNameFromCode_(versionCode);
    }
  }

  // lukice_pos-…-5.0-latest.ext — 说明里写 5.0.1+50000001
  if (!versionCode && new RegExp('^' + pref + '-latest\\.' + escapeRegExp_(ext) + '$', 'i').test(name)) {
    var fromDesc = parseVersionFromText_(file.getDescription() || '');
    if (fromDesc) {
      versionName = fromDesc.versionName;
      versionCode = fromDesc.versionCode;
    }
  }

  if (!versionCode || !Number.isFinite(versionCode) || versionCode <= 0) {
    return null;
  }

  return {
    file: file,
    fileName: name,
    versionName: versionName || String(versionCode),
    versionCode: versionCode,
    _updatedMs: file.getLastUpdated().getTime(),
  };
}

/** @deprecated 用 parseReleaseFileMeta_ */
function parseP9ApkFileMeta_(file) {
  return parseReleaseFileMeta_(file, P9_UPDATE_APK_PREFIX, 'apk');
}

function parseVersionFromText_(text) {
  var m = String(text || '').match(/(\d+\.\d+\.\d+)\s*\+\s*(\d+)/);
  if (!m) {
    m = String(text || '').match(/(\d+\.\d+\.\d+)[_+](\d+)/);
  }
  if (!m) {
    return null;
  }
  return { versionName: m[1], versionCode: Number(m[2]) };
}

function versionNameFromCode_(code) {
  var s = String(code);
  if (/^5000\d{4}$/.test(s)) {
    return '5.0.' + Number(s.slice(4));
  }
  if (/^5100\d{4}$/.test(s)) {
    return '5.0.' + Number(s.slice(4));
  }
  return String(code);
}

function cacheP9ReleaseToAdminConfig_(release) {
  setAdminConfig_('P9_UPDATE_VERSION_NAME', release.versionName, 'Auto from Drive folder scan');
  setAdminConfig_('P9_UPDATE_VERSION_CODE', String(release.versionCode), 'Auto from Drive folder scan');
  setAdminConfig_('P9_UPDATE_DRIVE_FILE_ID', release.driveFileId, 'Auto from Drive folder scan');
  var notes = String(getAdminConfig_('P9_UPDATE_NOTES', false) || '');
  if (!notes || notes.indexOf('Auto:') === 0) {
    setAdminConfig_(
      'P9_UPDATE_NOTES',
      'Auto: ' + (release.fileName || ''),
      'Release notes (optional; auto-filled if empty)',
    );
  }
}

function escapeRegExp_(s) {
  return String(s).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}


// ===== merged from UnlockDeviceAuth.gs =====
/**
 * 5.0 device unlock — table menu + server admin action.
 * Does not change password. Client should tap 「检查解锁状态」 then sign in.
 */
function unlockDeviceAuthByPhone(phone, deviceId) {
  const target = String(phone || '').trim();
  const wantDevice = String(deviceId || '').trim();
  if (!target && !wantDevice) {
    throw new Error('Missing phone or deviceId');
  }
  ensureDeviceAuthLocksSheet_();
  const rows = readRecords_(CONFIG.DEVICES_SHEET);
  const unlocked = [];
  rows.forEach(row => {
    if (!row || !row.deviceId) {
      return;
    }
    if (wantDevice && String(row.deviceId) !== wantDevice) {
      return;
    }
    if (target && !phonesMatch_(row.lastPhone || row.phone || '', target)) {
      return;
    }
    if (lockStatusOf_(row) !== 'locked' && Number(row.failCount || 0) <= 0 && String(row.deviceStatus || '').toLowerCase() !== 'locked') {
      return;
    }
    const patch = {
      unlockMarker: '',
      unlockRequest: '',
      unlockRequestedAt: '',
      lockStatus: 'open',
      failCount: 0,
      lockedAt: '',
      updatedAt: nowIso_(),
    };
    if (String(row.deviceStatus || '').toLowerCase() === 'locked') {
      patch.deviceStatus = 'approved';
    }
    updateRecord_(CONFIG.DEVICES_SHEET, row._row, patch);
    unlocked.push({
      deviceId: row.deviceId,
      lastPhone: row.lastPhone || row.phone || '',
      model: row.model || '',
      nonP9: row.nonP9 || '',
      wasStatus: lockStatusOf_(row),
    });
  });
  try {
    clearAuthFailures_(target);
    try {
      clearAuthFailures_(normalizePhone_(target));
    } catch (e2) {}
    Object.keys(phoneIdentityKeys_(target)).forEach(function (k) {
      clearAuthFailures_(k);
    });
  } catch (e) {}
  return { phone: target, unlockedCount: unlocked.length, unlocked };
}

/**
 * Selected-device login repair. Empty / no-args = refuse (no network-wide unlock).
 * Payload: { repairs: [{ deviceId, phone, action: unlock|revoke|approve }] }
 */
function repair50LoginOnce(opt) {
  return withScriptLock_(() => {
    rememberSpreadsheetId_(CONFIG.DEFAULT_SPREADSHEET_ID);
    ensureDeviceAuthLocksSheet_();
    var src = opt && opt.payload ? opt.payload : opt;
    var repairs = (src && (src.repairs || src.items)) || [];
    if (!repairs.length) {
      throw new Error('repair50Login requires selected devices; network-wide repair is disabled');
    }
    if (repairs.length > 50) {
      throw new Error('repair50Login max 50 devices');
    }
    var unlocked = [];
    var revoked = [];
    var approved = [];
    var skipped = [];
    repairs.forEach(function (item) {
      var deviceId = String((item && item.deviceId) || '').trim();
      var phone = String((item && item.phone) || '').trim();
      var action = String((item && item.action) || '').trim().toLowerCase();
      if (!deviceId || !action) {
        skipped.push({ deviceId: deviceId, reason: 'missing deviceId or action' });
        return;
      }
      try {
        if (action === 'unlock') {
          unlockDeviceAuthByPhone(phone, deviceId);
          unlocked.push(deviceId);
          return;
        }
        if (action === 'revoke' || action === 'approve') {
          var rows = readRecords_(CONFIG.DEVICES_SHEET).filter(function (row) {
            return row && String(row.deviceId || '') === deviceId;
          });
          if (!rows.length) {
            skipped.push({ deviceId: deviceId, reason: 'device not found' });
            return;
          }
          rows.forEach(function (row) {
            if (String(row.deviceStatus || '').toLowerCase() === 'locked') {
              skipped.push({ deviceId: deviceId, reason: 'admin lock — use unlockDevice' });
              return;
            }
            if (action === 'revoke') {
              updateRecord_(CONFIG.DEVICES_SHEET, row._row, {
                approvalMarker: '',
                deviceStatus: 'revoked',
                updatedAt: nowIso_(),
              });
              revoked.push(deviceId);
              return;
            }
            updateRecord_(CONFIG.DEVICES_SHEET, row._row, {
              approvalMarker: '',
              deviceStatus: 'approved',
              updatedAt: nowIso_(),
            });
            approved.push(deviceId);
          });
          return;
        }
        skipped.push({ deviceId: deviceId, reason: 'unknown action' });
      } catch (err) {
        skipped.push({ deviceId: deviceId, reason: String((err && err.message) || err) });
      }
    });
    return {
      ok: true,
      unlockedCount: unlocked.length,
      revokedCount: revoked.length,
      approvedCount: approved.length,
      unlocked: unlocked,
      revoked: revoked,
      approved: approved,
      skipped: skipped,
      quotaRaised: 0,
      seatsCreated: 0,
      seatsExtended: 0,
      grantDays: 0,
      note: 'selected devices only; no quota/seat change',
    };
  });
}

/** 5.0：表格解锁已停用，请用管理端「解锁登录」。unlockDeviceAuthByPhone 仍给 Server50。 */
function unlockDeviceAuthPrompt() {
  if (typeof alertUseAdminApp_ === 'function') {
    alertUseAdminApp_('解锁设备');
  }
  return { cancelled: true, useAdmin: true };
}

/** Lightweight bind for Web App doGet / first Allow. Does not seed the whole workbook. */
function bindLukicePos50() {
  rememberSpreadsheetId_(CONFIG.DEFAULT_SPREADSHEET_ID);
  getServerSharedSecret_();
  const ss = SpreadsheetApp.openById(CONFIG.DEFAULT_SPREADSHEET_ID);
  return { spreadsheetId: ss.getId(), spreadsheetUrl: ss.getUrl() };
}

/** Editor / table menu: bind + full setupLukicePos (tabs, admins, menu). */
function setupLukicePos50() {
  const linked = bindLukicePos50();
  if (typeof setupLukicePos === 'function') {
    setupLukicePos();
  }
  return linked;
}


// ===== merged from MenuImages.gs (trigger cleanup only) =====
function removeProductImageSyncTrigger() {
  removeProductImageSyncTrigger_();
}

function removeProductImageSyncTrigger_() {
  ScriptApp.getProjectTriggers().forEach(function (trigger) {
    var fn = trigger.getHandlerFunction();
    if (fn === 'syncProductImagesFromDriveSilent_' || fn === 'syncProductImagesFromDrive') {
      ScriptApp.deleteTrigger(trigger);
    }
  });
}

function ensureProductImageAdminConfig_() {}
