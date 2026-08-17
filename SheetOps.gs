/**
 * SheetOps.gs — 表格菜单 / 显隐 / 备份。不是商户 API，不是管理写桥。
 */

function alertUseAdminApp_(title) {
  try {
    SpreadsheetApp.getUi().alert(
      title || '请使用管理端',
      '5.0 开户 / 充值 / 解锁 / 商户操作请用管理端，不再使用表格菜单。',
      SpreadsheetApp.getUi().ButtonSet.OK,
    );
  } catch (e) {}
}

function onOpen() {
  const ui = SpreadsheetApp.getUi();
  const advanced = ui
    .createMenu('高级')
    .addItem('整理表页（显隐）', 'organizeSheetsForDailyUse')
    .addItem('删除退役表页', 'retireLegacySheetsForV4')
    .addItem('清空测试业务数据（保留菜单/用户）', 'clearTestBusinessData')
    .addItem('配置 5.0 更新文件夹', 'setupP9UpdateOnce');
  if (typeof backupLukiceSpreadsheet === 'function') {
    advanced.addItem('立即完整备份', 'backupLukiceSpreadsheet');
  }
  if (typeof showBackupSettings === 'function') {
    advanced.addItem('查看备份地址', 'showBackupSettings');
  }
  if (typeof cleanupLegacyTriggers === 'function') {
    advanced.addItem('清理遗留定时器', 'cleanupLegacyTriggers');
  }

  ui.createMenu('Lukice POS')
    .addItem('初始化 5.0（授权/建表）', 'setupLukicePos50')
    .addItem('仅绑定 5.0 表', 'bindLukicePos50')
    .addSubMenu(advanced)
    .addToUi();
}


// ===== merged from SheetUX.gs =====
/**
 * Sheet UX — 5.0 visible tabs only.
 *
 * Visible: Users/Devices/Menu/Ledger.
 * Hidden: sessions, _UserMenu, AdminConfig, _FxRates, _PosAudit.
 * Deleted on setup: legacy ledgers / locks / billing tabs（已并入 Ledger 或 Devices）.
 */

var SHEET_UX_VISIBLE_EDIT = [
  'Users',
  'Devices',
  'Menu',
  'Ledger',
];

var SHEET_UX_VISIBLE_VIEW = [];

var SHEET_UX_HIDDEN_SYSTEM = [
  'AdminConfig',
  '_Sessions',
  '_UserMenu',
  '_FxRates',
  '_PosAudit',
];

var SHEET_UX_RETIRE = [
  'VipUsers',
  'RechargeLog',
  '_WhatsAppTargets',
  '_UserMenuPreferences',
  '_UserMenuStats',
  'PosReports',
  'PosSettlementExpenses',
  'SalesLedger',
  'ExpenseLedger',
  'SettlementObligation',
  'SettlementBatch',
  'SettlementLine',
  'FxExchangeLedger',
  'MerchantBilling',
  '_DeviceAuthLocks',
  'DailySummary',
  'PaymentSummary',
  'StaffSummary',
  'UsersDevices',
  'MerchantOpsLog',
  'Finance',
  'DailyReport',
  'MonthlyReport',
  '_FinanceMeta',
  'AuditLog',
];

function organizeSheetsForDailyUse_() {
  var ss = typeof getSpreadsheet_ === 'function' ? getSpreadsheet_() : SpreadsheetApp.getActiveSpreadsheet();
  var shown = [];
  var hidden = [];
  var missing = [];

  function showName(name) {
    var sheet = ss.getSheetByName(name);
    if (!sheet) {
      missing.push(name);
      return;
    }
    try {
      sheet.showSheet();
      if (sheet.getLastRow() >= 1 && sheet.getLastColumn() >= 1) {
        sheet.setFrozenRows(1);
      }
      shown.push(name);
    } catch (e) {}
  }

  function hideName(name) {
    var sheet = ss.getSheetByName(name);
    if (!sheet) return;
    try {
      sheet.hideSheet();
      hidden.push(name);
    } catch (e) {}
  }

  SHEET_UX_VISIBLE_EDIT.forEach(showName);
  SHEET_UX_VISIBLE_VIEW.forEach(showName);
  SHEET_UX_HIDDEN_SYSTEM.forEach(hideName);

  var keep = {};
  SHEET_UX_VISIBLE_EDIT.concat(SHEET_UX_VISIBLE_VIEW).concat(SHEET_UX_HIDDEN_SYSTEM).forEach(function (n) {
    keep[n] = true;
  });
  ss.getSheets().forEach(function (sheet) {
    var name = sheet.getName();
    if (keep[name]) return;
    try {
      sheet.hideSheet();
      hidden.push(name);
    } catch (e) {}
  });

  var order = SHEET_UX_VISIBLE_EDIT.concat(SHEET_UX_VISIBLE_VIEW);
  for (var i = 0; i < order.length; i++) {
    var sh = ss.getSheetByName(order[i]);
    if (sh) {
      try {
        ss.setActiveSheet(sh);
        ss.moveActiveSheet(i + 1);
      } catch (e) {}
    }
  }

  return { ok: true, shown: shown, hidden: hidden, missing: missing };
}

function organizeSheetsForDailyUse() {
  var result = organizeSheetsForDailyUse_();
  SpreadsheetApp.getUi().alert(
    '已整理表页\n\n可见: ' +
      result.shown.join(', ') +
      '\n隐藏: ' +
      (result.hidden.length ? result.hidden.join(', ') : '(无)'),
  );
  return result;
}

function showAllSystemSheets() {
  var ss = typeof getSpreadsheet_ === 'function' ? getSpreadsheet_() : SpreadsheetApp.getActiveSpreadsheet();
  var names = [];
  ss.getSheets().forEach(function (sheet) {
    try {
      sheet.showSheet();
      names.push(sheet.getName());
    } catch (e) {}
  });
  SpreadsheetApp.getUi().alert('已显示全部表页（' + names.length + '）：\n' + names.join(', '));
  return { ok: true, sheets: names };
}

function retireLegacySheetsForV4_() {
  var ss = typeof getSpreadsheet_ === 'function' ? getSpreadsheet_() : SpreadsheetApp.getActiveSpreadsheet();
  if (typeof migrateLegacyLedgersIntoLedger_ === 'function') {
    try {
      migrateLegacyLedgersIntoLedger_(ss);
    } catch (e) {}
  }
  if (typeof migrateDeviceLocksIntoDevices_ === 'function') {
    try {
      migrateDeviceLocksIntoDevices_(ss);
    } catch (e) {}
  }
  if (typeof migrateMerchantBillingIntoDevices_ === 'function') {
    try {
      migrateMerchantBillingIntoDevices_(ss);
    } catch (e) {}
  }
  var removed = [];
  SHEET_UX_RETIRE.forEach(function (name) {
    var sh = ss.getSheetByName(name);
    if (!sh) return;
    try {
      ss.deleteSheet(sh);
      removed.push(name);
    } catch (e) {
      try {
        sh.hideSheet();
      } catch (e2) {}
    }
  });
  return { ok: true, removed: removed };
}

function retireLegacySheetsForV4() {
  var result = retireLegacySheetsForV4_();
  SpreadsheetApp.getUi().alert(
    '已删除退役表页: ' + (result.removed.length ? result.removed.join(', ') : '(无)'),
  );
  return result;
}

function onOpenReportsMenu() {}

// ===== merged from Backup.gs =====
/**
 * Lukice POS：主表完整备份到另一份表格（本文件自包含，不依赖 Code.gs / AddMerchant.gs）。
 *
 * 「完整」= 所有工作表（Users / Devices / Menu / Ledger /
 * VipUsers / AdminConfig / _Sessions 等）一并复制到副本。
 * 说明：备份的是表格数据；Apps Script 源码不在表格文件里。
 *
 * 3.0 用法：把本文件与 Code.gs 放在同一 Apps Script 项目，运行 setupLukicePos()。
 * setup 会自动创建并绑定「主表名 Backup」、安装每日 02:00 备份（setup 内不做全量拷贝，
 * 避免 25+ 张表导致 6 分钟超时）；需要立刻备份时用菜单「立即完整备份」。
 *
 * 脚本属性：
 * - BACKUP_SPREADSHEET_ID：固定备份副本的表格 ID
 * - BACKUP_FOLDER_ID：（可选）日期快照文件夹
 * - SPREADSHEET_ID：（可选）主表 ID；无则用当前打开的表格
 */

var BACKUP_PROP_TARGET_ID = 'BACKUP_SPREADSHEET_ID';
var BACKUP_PROP_FOLDER_ID = 'BACKUP_FOLDER_ID';
var BACKUP_PROP_SOURCE_ID = 'SPREADSHEET_ID';

/** 表格打开时：备份入口已并入「Lukice POS → 高级」，不再单独挂顶栏菜单。 */
function onOpenBackupMenu() {
  // Intentionally empty when AddMerchant.onOpen builds the advanced submenu.
  // Kept so old installBackupOnOpenTrigger still resolves without duplicating UI.
}

/**
 * 安装「打开表格时显示备份菜单」触发器 — 已废弃。
 * 备份入口在 Lukice POS → 高级；本函数只删除残留 onOpenBackupMenu 触发器。
 */
function installBackupOnOpenTrigger() {
  ScriptApp.getProjectTriggers()
    .filter(function (t) {
      return t.getHandlerFunction() === 'onOpenBackupMenu';
    })
    .forEach(function (t) {
      ScriptApp.deleteTrigger(t);
    });
  backupAlert_('备份菜单已并入「Lukice POS → 高级」。无需单独 onOpen 触发器；刷新表格即可。');
}

function setBackupSpreadsheetId() {
  var ui = SpreadsheetApp.getUi();
  var current = PropertiesService.getScriptProperties().getProperty(BACKUP_PROP_TARGET_ID) || '';
  var result = ui.prompt(
    '设置备份表格',
    '请输入备份副本的 Spreadsheet ID' + (current ? '\n当前：' + current : ''),
    ui.ButtonSet.OK_CANCEL,
  );
  if (result.getSelectedButton() !== ui.Button.OK) {
    return;
  }
  var id = String(result.getResponseText() || '').trim();
  if (!id) {
    ui.alert('ID 不能为空。');
    return;
  }
  try {
    var ss = SpreadsheetApp.openById(id);
    PropertiesService.getScriptProperties().setProperty(BACKUP_PROP_TARGET_ID, id);
    ui.alert('已绑定备份表格：\n' + ss.getName() + '\n' + ss.getUrl());
  } catch (error) {
    ui.alert('无法打开该表格，请确认 ID 正确且本账号有编辑权限。\n' + error);
  }
}

function createBackupSpreadsheet(opts) {
  opts = opts || {};
  var source = getBackupSourceSpreadsheet_();
  var tz = Session.getScriptTimeZone() || 'Asia/Vientiane';
  var stamp = Utilities.formatDate(new Date(), tz, 'yyyy-MM-dd');
  var name = source.getName() + ' Backup';
  var created = SpreadsheetApp.create(name);
  PropertiesService.getScriptProperties().setProperty(BACKUP_PROP_TARGET_ID, created.getId());

  try {
    var sourceFile = DriveApp.getFileById(source.getId());
    var parents = sourceFile.getParents();
    if (parents.hasNext()) {
      DriveApp.getFileById(created.getId()).moveTo(parents.next());
    }
  } catch (e) {
    // ignore
  }

  Logger.log('已创建备份表格：%s\nID=%s', created.getUrl(), created.getId());
  if (!opts.quiet) {
    backupAlert_('已创建备份表格并绑定：\n' + created.getName() + '\n' + created.getUrl());
  }
  return {
    spreadsheetId: created.getId(),
    spreadsheetUrl: created.getUrl(),
    createdAt: stamp,
  };
}

/**
 * 把主表完整覆盖到已绑定的备份副本（所有工作表）。
 */
function backupLukiceSpreadsheet() {
  return withBackupLock_(function () {
    var source = getBackupSourceSpreadsheet_();
    var targetId = PropertiesService.getScriptProperties().getProperty(BACKUP_PROP_TARGET_ID);
    if (!targetId) {
      throw new Error('尚未设置备份表格。请先运行「创建备份副本」或「设置备份表格 ID」。');
    }
    if (targetId === source.getId()) {
      throw new Error('备份表格不能与主表是同一份。');
    }

    var target = SpreadsheetApp.openById(targetId);
    var tz = Session.getScriptTimeZone() || 'Asia/Vientiane';
    var stampedAt = Utilities.formatDate(new Date(), tz, 'yyyy-MM-dd HH:mm:ss');
    var sourceSheets = source.getSheets();
    var copied = [];

    sourceSheets.forEach(function (sheet, index) {
      var temp = sheet.copyTo(target);
      temp.setName('__bak_' + index + '_' + Utilities.getUuid().slice(0, 8));
      copied.push({ sheet: temp, finalName: sheet.getName() });
    });

    target.getSheets().forEach(function (sheet) {
      if (String(sheet.getName()).indexOf('__bak_') === 0) {
        return;
      }
      target.deleteSheet(sheet);
    });

    copied.forEach(function (entry) {
      var finalName = entry.finalName;
      var existing = target.getSheetByName(finalName);
      if (existing && existing.getSheetId() !== entry.sheet.getSheetId()) {
        // Leftover sheet with the same name — rename aside then delete.
        existing.setName('__old_' + Utilities.getUuid().slice(0, 8));
        target.deleteSheet(existing);
      }
      entry.sheet.setName(finalName);
    });

    var meta = target.getSheetByName('_BackupMeta');
    if (!meta) {
      meta = target.insertSheet('_BackupMeta');
    } else {
      meta.clear();
    }
    meta.getRange(1, 1, 3, 2).setValues([
      ['key', 'value'],
      ['lastBackupAt', stampedAt],
      ['sourceSpreadsheetId', source.getId()],
    ]);
    meta.setFrozenRows(1);

    var result = {
      ok: true,
      backedUpAt: stampedAt,
      sourceSpreadsheetId: source.getId(),
      sourceSpreadsheetUrl: source.getUrl(),
      backupSpreadsheetId: target.getId(),
      backupSpreadsheetUrl: target.getUrl(),
      sheetCount: sourceSheets.length,
      sheetNames: sourceSheets.map(function (s) {
        return s.getName();
      }),
    };
    Logger.log(JSON.stringify(result, null, 2));
    backupAlert_(
      '备份完成\n时间：' +
        stampedAt +
        '\n工作表数：' +
        sourceSheets.length +
        '\n副本：' +
        target.getUrl(),
    );
    return result;
  });
}

/** 另存带日期的完整快照（不覆盖固定副本） */
function backupLukiceSpreadsheetDatedCopy() {
  var source = getBackupSourceSpreadsheet_();
  var tz = Session.getScriptTimeZone() || 'Asia/Vientiane';
  var stamp = Utilities.formatDate(new Date(), tz, 'yyyy-MM-dd_HH-mm');
  var copyName = source.getName() + ' Backup ' + stamp;
  var sourceFile = DriveApp.getFileById(source.getId());
  var folder = null;
  var folderId = PropertiesService.getScriptProperties().getProperty(BACKUP_PROP_FOLDER_ID);
  if (folderId) {
    try {
      folder = DriveApp.getFolderById(folderId);
    } catch (e) {
      folder = null;
    }
  }
  if (!folder) {
    var parents = sourceFile.getParents();
    folder = parents.hasNext() ? parents.next() : DriveApp.getRootFolder();
  }

  var copy = sourceFile.makeCopy(copyName, folder);
  var result = {
    ok: true,
    copyId: copy.getId(),
    copyUrl: copy.getUrl(),
    copyName: copy.getName(),
    folderId: folder.getId(),
  };
  Logger.log(JSON.stringify(result, null, 2));
  backupAlert_('已创建日期快照：\n' + copy.getName() + '\n' + copy.getUrl());
  return result;
}

function setBackupFolderId() {
  var ui = SpreadsheetApp.getUi();
  var current = PropertiesService.getScriptProperties().getProperty(BACKUP_PROP_FOLDER_ID) || '';
  var result = ui.prompt(
    '设置备份文件夹',
    '请输入 Drive 文件夹 ID（可选；留空则与主表同目录）' + (current ? '\n当前：' + current : ''),
    ui.ButtonSet.OK_CANCEL,
  );
  if (result.getSelectedButton() !== ui.Button.OK) {
    return;
  }
  var id = String(result.getResponseText() || '').trim();
  var props = PropertiesService.getScriptProperties();
  if (!id) {
    props.deleteProperty(BACKUP_PROP_FOLDER_ID);
    ui.alert('已清除备份文件夹设置，快照将放在主表同目录。');
    return;
  }
  try {
    var folder = DriveApp.getFolderById(id);
    props.setProperty(BACKUP_PROP_FOLDER_ID, id);
    ui.alert('已设置备份文件夹：\n' + folder.getName());
  } catch (error) {
    ui.alert('无法打开该文件夹：\n' + error);
  }
}

function setupDailyBackupTrigger() {
  ScriptApp.getProjectTriggers()
    .filter(function (t) {
      return t.getHandlerFunction() === 'backupLukiceSpreadsheet';
    })
    .forEach(function (t) {
      ScriptApp.deleteTrigger(t);
    });

  ScriptApp.newTrigger('backupLukiceSpreadsheet').timeBased().everyDays(1).atHour(2).create();

  if (!PropertiesService.getScriptProperties().getProperty(BACKUP_PROP_TARGET_ID)) {
    createBackupSpreadsheet();
  }

  Logger.log('已安装每日备份触发器：backupLukiceSpreadsheet @ 02:00');
  backupAlert_('已安装每日自动备份（约凌晨 2 点覆盖副本）。');
}

/**
 * 3.0 零配置备份：由 setupLukicePos() 调用。
 * 幂等：已有备份表则沿用；已有每日 trigger 则不重复创建。
 * 默认不在 setup 里跑全量备份（25+ 表会超时）；opts.runNow=true 才立即拷贝。
 */
function ensureAutomaticBackup(opts) {
  opts = opts || {};
  var runNow = opts.runNow === true;
  var props = PropertiesService.getScriptProperties();
  var targetId = String(props.getProperty(BACKUP_PROP_TARGET_ID) || '').trim();
  var created = null;
  var warnings = [];
  var targetUrl = '';

  function recreateTarget_(reason) {
    props.deleteProperty(BACKUP_PROP_TARGET_ID);
    created = createBackupSpreadsheet({ quiet: true });
    targetId = created.spreadsheetId;
    warnings.push(String(reason || 'recreated backup target'));
    return targetId;
  }

  if (!targetId) {
    created = createBackupSpreadsheet({ quiet: true });
    targetId = created.spreadsheetId;
  } else {
    try {
      targetUrl = SpreadsheetApp.openById(targetId).getUrl();
    } catch (error) {
      recreateTarget_('old backup unreachable: ' + error);
    }
  }

  if (!targetUrl && targetId) {
    try {
      targetUrl = SpreadsheetApp.openById(targetId).getUrl();
    } catch (e) {
      targetUrl = '';
    }
  }

  var hasDailyTrigger = ScriptApp.getProjectTriggers().some(function (trigger) {
    return trigger.getHandlerFunction() === 'backupLukiceSpreadsheet';
  });
  if (!hasDailyTrigger) {
    ScriptApp.newTrigger('backupLukiceSpreadsheet').timeBased().everyDays(1).atHour(2).create();
  }

  if (!runNow) {
    return {
      ok: true,
      created: !!created,
      targetId: targetId,
      targetUrl: targetUrl,
      dailyTrigger: true,
      firstBackup: null,
      deferred: true,
      warnings: warnings,
      message:
        '备份表已绑定；全量拷贝改由每日 02:00 或菜单「立即完整备份」执行（避免 setup 超时）。',
    };
  }

  var backup = null;
  try {
    backup = backupLukiceSpreadsheet();
  } catch (firstError) {
    try {
      recreateTarget_('first backup failed: ' + firstError);
      backup = backupLukiceSpreadsheet();
    } catch (secondError) {
      return {
        ok: false,
        created: !!created,
        targetId: targetId,
        dailyTrigger: true,
        warnings: warnings,
        error: String(secondError),
        message:
          '自动备份暂不可用（setup 可继续）。可稍后菜单「立即完整备份」。\n' +
          secondError,
      };
    }
  }

  return {
    ok: true,
    created: !!created,
    targetId: targetId,
    targetUrl: backup.backupSpreadsheetUrl,
    dailyTrigger: true,
    firstBackup: backup,
    warnings: warnings,
  };
}

function removeDailyBackupTrigger() {
  ScriptApp.getProjectTriggers()
    .filter(function (t) {
      return t.getHandlerFunction() === 'backupLukiceSpreadsheet';
    })
    .forEach(function (t) {
      ScriptApp.deleteTrigger(t);
    });
  Logger.log('已删除 backupLukiceSpreadsheet 触发器');
  backupAlert_('已删除每日自动备份触发器。');
}

function showBackupSettings() {
  var props = PropertiesService.getScriptProperties();
  var targetId = props.getProperty(BACKUP_PROP_TARGET_ID) || '';
  var folderId = props.getProperty(BACKUP_PROP_FOLDER_ID) || '';
  var sourceId = props.getProperty(BACKUP_PROP_SOURCE_ID) || '';
  var targetUrl = '';
  if (targetId) {
    try {
      targetUrl = SpreadsheetApp.openById(targetId).getUrl();
    } catch (e) {
      targetUrl = '(无法打开，请检查 ID/权限)';
    }
  }
  var text = [
    '主表 SPREADSHEET_ID: ' + (sourceId || '(未设置，将用当前打开的表格)'),
    'BACKUP_SPREADSHEET_ID: ' + (targetId || '(未设置)'),
    '备份表格: ' + (targetUrl || '-'),
    'BACKUP_FOLDER_ID: ' + (folderId || '(未设置，日期快照与主表同目录)'),
  ].join('\n');
  Logger.log(text);
  backupAlert_(text);
  return { sourceId: sourceId, targetId: targetId, targetUrl: targetUrl, folderId: folderId };
}

// ——— 本文件自用辅助（不调用 Code.gs）———

function getBackupSourceSpreadsheet_() {
  var properties = PropertiesService.getScriptProperties();
  var savedId = properties.getProperty(BACKUP_PROP_SOURCE_ID);
  if (savedId) {
    try {
      return SpreadsheetApp.openById(savedId);
    } catch (error) {
      // fall through
    }
  }

  var active = SpreadsheetApp.getActiveSpreadsheet();
  if (active) {
    properties.setProperty(BACKUP_PROP_SOURCE_ID, active.getId());
    return active;
  }

  throw new Error('找不到主表。请从 Lukice POS 表格打开本脚本，或设置脚本属性 SPREADSHEET_ID。');
}

function withBackupLock_(callback) {
  var lock = LockService.getScriptLock();
  lock.waitLock(30000);
  try {
    return callback();
  } finally {
    lock.releaseLock();
  }
}

function backupAlert_(message) {
  try {
    SpreadsheetApp.getUi().alert(message);
  } catch (e) {
    // 编辑器运行时可能没有 UI
  }
}
