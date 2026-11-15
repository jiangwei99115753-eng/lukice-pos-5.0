/**
 * Server50.gs — 5.0 管理写桥（唯一管理写入口）。
 *
 * 流向：管理端 → Server /ops/* → 本文件 serverSecret → 写 Sheet。
 * 商户 App 不得调用这些 action。桥只写表，不算日报、不发 WA、不灌 MenuSeed。
 *
 * The standalone Node server (server/) is the only caller of these actions.
 * Every server action carries a shared secret (`serverSecret`) that must match
 * the `SERVER_SHARED_SECRET` script property. The management app never calls
 * Apps Script directly — it goes through the server, which forwards here.
 */

var SERVER_SECRET_PROP = 'SERVER_SHARED_SECRET';

function getServerSharedSecret_() {
  return String(PropertiesService.getScriptProperties().getProperty(SERVER_SECRET_PROP) || '');
}

/**
 * 5.0 test mode: a super admin may operate on any device with everything
 * recorded as test data. A ledger row is flagged isTest only when the acting
 * user is the super admin AND the client requested test mode (payload.testMode
 * or sale/expense/exchange.isTest). Production users can never write test rows.
 */
function isSuperAdminUser_(user) {
  if (!user) {
    return false;
  }
  var role = String(user.role || '').trim().toLowerCase();
  return role === 'super_admin' || user.id === 'super-admin';
}

function isTestUpload_(actor, payload) {
  if (!isSuperAdminUser_(actor)) {
    return false;
  }
  if (!payload) {
    return false;
  }
  var truthy = function (v) {
    return typeof isTrue_ === 'function' ? isTrue_(v) : (v === true || v === 'TRUE' || v === 'true' || v === 1 || v === '1');
  };
  if (truthy(payload.testMode)) {
    return true;
  }
  var entry = payload.sale || payload.expense || payload.exchange;
  if (entry && truthy(entry.isTest)) {
    return true;
  }
  return false;
}

/** Constant-time-ish string compare to reduce timing leaks. */
function secretsEqual_(a, b) {
  a = String(a || '');
  b = String(b || '');
  if (a.length !== b.length) {
    return false;
  }
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

function verifyServerSecret_(payload) {
  var expected = getServerSharedSecret_();
  if (!expected) {
    throw new Error('Server bridge not configured: set SERVER_SHARED_SECRET script property.');
  }
  if (!secretsEqual_(payload && payload.serverSecret, expected)) {
    throw new Error('Invalid server secret.');
  }
}

/**
 * Verify admin/accountant/super credentials for server-side login.
 * Returns { userId, role, isSuper, displayName } — never password material.
 */
function adminVerify_(payload) {
  var phone = normalizePhone_(payload.phone);
  var password = requireString_(payload.password, 'Missing password.');

  // Built-in test super admin (zero-config) path.
  if (CONFIG.ENABLE_BUILT_IN_TEST_SUPER_ADMIN && phone === CONFIG.DEFAULT_SUPER_ADMIN_PHONE) {
    if (password === CONFIG.DEFAULT_SUPER_ADMIN_PASSWORD) {
      var builtIn = getBuiltInSuperAdminPublicUser_();
      return { userId: builtIn.id, role: 'super_admin', isSuper: true, displayName: builtIn.displayName };
    }
    throw new Error('Invalid credentials.');
  }

  // Configured super admin (AdminConfig only, not in Users).
  var superAdmin = getSuperAdmin_();
  if (superAdmin && phone === superAdmin.phone) {
    if (!verifyPassword_(password, superAdmin.salt, superAdmin.passwordHash)) {
      throw new Error('Invalid credentials.');
    }
    var su = getSuperAdminPublicUser_();
    return { userId: su.id, role: 'super_admin', isSuper: true, displayName: su.displayName };
  }

  var user = findUserByPhone_(phone);
  if (!isUserActive_(user)) {
    throw new Error('Invalid credentials.');
  }
  if (!verifyPassword_(password, user.passwordSalt, user.passwordHash)) {
    throw new Error('Invalid credentials.');
  }
  var pub = toPublicUser_(user);
  if (!isAdminOrAccountant_(pub)) {
    throw new Error('Only admin / accountant may sign in to management.');
  }
  return {
    userId: pub.id,
    role: pub.role || 'staff',
    isSuper: pub.role === 'super_admin' || pub.id === 'super-admin',
    displayName: pub.displayName || pub.phone,
  };
}

/** Mint a short-lived internal session for a verified actor id. */
function mintServerSession_(actorId) {
  var user;
  if (actorId === 'super-admin') {
    user = CONFIG.ENABLE_BUILT_IN_TEST_SUPER_ADMIN
      ? getBuiltInSuperAdminPublicUser_()
      : getSuperAdminPublicUser_();
  } else {
    var row = findUserById_(actorId);
    user = toPublicUser_(row);
  }
  if (!user) {
    throw new Error('Server actor not found: ' + actorId);
  }
  var device = { id: 'server-bridge' };
  var session = createSession_(user, device);
  return session.token;
}

/**
 * Allow-list of admin actions the server may proxy. Maps to existing
 * user-token actions in routeAction_. The server has already role-gated;
 * Apps Script re-checks role inside each target function.
 */
var SERVER_PROXY_ACTIONS = {
  updateQuota: 'updateUserStatus',
  suspendUser: 'updateUserStatus',
  resumeUser: 'updateUserStatus',
  updateMenuPreferences: 'saveMenuPreferences',
  settlementConfirm: 'uploadSettlement',
  settlementBatch: 'uploadSettlement',
  listUsers: 'listUsers',
  listDevices: 'listDevices',
};

function routeServerAction_(payload) {
  verifyServerSecret_(payload);

  if (payload.action === 'adminVerify') {
    return adminVerify_(payload);
  }
  if (payload.action === 'ping') {
    return { pong: true, ts: nowIso_() };
  }
  if (payload.action === 'unlockDevice') {
    var phone = '';
    var deviceId = '';
    if (payload.phone) {
      phone = String(payload.phone);
    } else if (payload.payload && payload.payload.phone) {
      phone = String(payload.payload.phone);
    }
    if (payload.deviceId) {
      deviceId = String(payload.deviceId);
    } else if (payload.payload && payload.payload.deviceId) {
      deviceId = String(payload.payload.deviceId);
    }
    return unlockDeviceAuthByPhone(phone, deviceId);
  }
  if (payload.action === 'repair50Login') {
    if (typeof repair50LoginOnce !== 'function') {
      throw new Error('repair50LoginOnce missing');
    }
    return repair50LoginOnce(payload.payload || payload);
  }
  if (payload.action === 'approveDevice') {
    return serverApproveDevices_(payload);
  }
  if (payload.action === 'revokeDevice') {
    return serverRevokeDevices_(payload);
  }
  if (payload.action === 'lockDevice') {
    return serverLockDevices_(payload);
  }
  if (payload.action === 'setQuota') {
    return serverSetQuota_(payload);
  }
  if (payload.action === 'setUserStatus') {
    return serverSetUserStatus_(payload);
  }
  if (payload.action === 'rechargeMerchant') {
    return serverRecharge_(payload);
  }
  if (payload.action === 'createMerchant') {
    return serverCreateMerchant_(payload);
  }
  if (payload.action === 'addStaff') {
    return serverAddStaff_(payload);
  }
  if (payload.action === 'replaceStaff') {
    return serverReplaceStaff_(payload);
  }
  if (payload.action === 'setMenuPrefixes') {
    return serverSetMenuPrefixes_(payload);
  }
  if (payload.action === 'setWhatsappTo') {
    return serverSetWhatsappTo_(payload);
  }
  if (payload.action === 'deleteMerchant') {
    return serverDeleteMerchant_(payload);
  }
  if (payload.action === 'setPrimaryDevice') {
    return serverSetPrimaryDevice_(payload);
  }
  if (payload.action === 'setDeviceMachineRole') {
    return serverSetDeviceMachineRole_(payload);
  }
  if (payload.action === 'unbindDevice') {
    return serverUnbindDevice_(payload);
  }
  if (payload.action === 'createVip' || payload.action === 'updateVip' || payload.action === 'disableVip' || payload.action === 'deleteVip') {
    throw new Error('01006');
  }
  if (payload.action === 'replaceMenu') {
    return serverReplaceMenu_(payload);
  }
  if (payload.action === 'replacePosReports' || payload.action === 'replacePosSettlementExpenses') {
    return { ok: true, skipped: true, reason: 'summary sheets retired; admin reads PG' };
  }
  if (payload.action === 'purgeLedgerRows') {
    return serverPurgeLedgerRows_(payload);
  }
  if (payload.action === 'setPassword') {
    return serverSetPassword_(payload);
  }
  if (payload.action === 'disableDeviceSoft') {
    return serverDisableDeviceSoft_(payload);
  }
  if (payload.action === 'enableDeviceSoft') {
    return serverEnableDeviceSoft_(payload);
  }
  if (payload.action === 'adminSettle') {
    return serverAdminSettle_(payload);
  }
  if (payload.action === 'syncProductImages') {
    return serverSyncProductImages_(payload);
  }
  if (payload.action === 'setWaReportSettings') {
    return serverSetWaReportSettings_(payload);
  }
  if (payload.action === 'setWaTargetFlags') {
    return serverSetWaTargetFlags_(payload);
  }
  if (payload.action === 'updateMerchant') {
    return serverUpdateMerchant_(payload);
  }
  if (payload.action === 'getAdminConfig') {
    return serverGetAdminConfig_(payload);
  }
  if (payload.action === 'setAdminConfig') {
    return serverSetAdminConfig_(payload);
  }
  if (payload.action === 'adjustBilling') {
    return serverAdjustBilling_(payload);
  }
  if (payload.action === 'sendWaReport') {
    return serverSendWaReport_(payload);
  }
  if (payload.action === 'import50Releases') {
    if (payload.files && payload.files.length) {
      if (typeof import50ReleaseFiles_ !== 'function') {
        throw new Error('import50ReleaseFiles_ missing');
      }
      return import50ReleaseFiles_(payload.files);
    }
    if (typeof import50ReleasesFromUrls !== 'function') {
      throw new Error('import50ReleasesFromUrls missing');
    }
    return import50ReleasesFromUrls(payload.p9Url || '', payload.linuxUrl || '', payload.androidUrl || '');
  }

  var mapped = SERVER_PROXY_ACTIONS[payload.action];
  if (!mapped) {
    throw new Error('Unknown server action: ' + payload.action);
  }

  var actorId = payload.actor && payload.actor.id ? String(payload.actor.id) : '';
  if (!actorId) {
    throw new Error('Server action missing actor.id');
  }

  var token = mintServerSession_(actorId);
  try {
    var proxied = {};
    var keys = Object.keys(payload);
    for (var i = 0; i < keys.length; i++) {
      proxied[keys[i]] = payload[keys[i]];
    }
    proxied.action = mapped;
    proxied.token = token;
    delete proxied.serverSecret;

    return routeAction_(proxied);
  } finally {
    try {
      signOut_({ token: token });
    } catch (cleanupErr) {
      // best-effort session cleanup
    }
  }
}

function serverPickPhone_(payload) {
  if (payload && payload.phone) {
    return String(payload.phone);
  }
  if (payload && payload.payload && payload.payload.phone) {
    return String(payload.payload.phone);
  }
  return '';
}

function serverPickDeviceId_(payload) {
  if (payload && payload.deviceId) {
    return String(payload.deviceId);
  }
  if (payload && payload.deviceRecordId) {
    return String(payload.deviceRecordId);
  }
  if (payload && payload.payload) {
    return String(payload.payload.deviceId || payload.payload.deviceRecordId || '');
  }
  return '';
}

function tryNormalizePhone_(value) {
  try {
    return typeof normalizePhone_ === 'function' ? normalizePhone_(value) : String(value || '').trim();
  } catch (e) {
    return '';
  }
}

function serverFindDevices_(phone, deviceId) {
  var did = String(deviceId || '').trim();
  var wantPhone = String(phone || '').trim();
  var wantNorm = wantPhone ? tryNormalizePhone_(wantPhone) : '';
  return readRecords_(CONFIG.DEVICES_SHEET).filter(function (row) {
    if (!row || !row.deviceId) {
      return false;
    }
    if (did && String(row.deviceId) !== did && String(row.id) !== did) {
      return false;
    }
    // Hardware id already matched: phone is only a hint. Never throw 00116 here.
    if (did) {
      return true;
    }
    if (wantPhone && typeof phonesMatch_ === 'function' && phonesMatch_(row.phone, wantPhone)) {
      return true;
    }
    if (wantNorm) {
      var user = findUserByPhone_(wantNorm);
      if (user && String(row.userId || '') === String(user.id)) {
        return true;
      }
    }
    return false;
  });
}

function serverApproveDevices_(payload) {
  var phone = serverPickPhone_(payload);
  var deviceId = serverPickDeviceId_(payload);
  if (!deviceId) {
    throw new Error('approveDevice requires deviceId; empty=all pending is disabled');
  }
  if (!phone && !deviceId) {
    throw new Error('Missing phone or deviceId');
  }
  var rows = serverFindDevices_(phone, deviceId);
  var approved = [];
  var errors = [];
  rows.forEach(function (row) {
    if (String(row.deviceStatus || '') === 'approved') {
      return;
    }
    var user = findUserById_(row.userId) || (phone ? findUserByPhone_(phone) : null);
    var profile = {
      id: row.deviceId,
      installId: row.installId || '',
      platform: row.platform || '',
      manufacturer: row.manufacturer || '',
      model: row.model || '',
      operatingSystem: row.operatingSystem || '',
      appVersion: row.appVersion || '',
    };
    if (typeof forceApproveDevice_ === 'function' && user) {
      var result = forceApproveDevice_(user, profile, true);
      if (result && result.ok === false) {
        errors.push(String(result.error || 'approve failed'));
        return;
      }
      approved.push(row.deviceId);
      return;
    }
    if (typeof approveDeviceUnderQuota_ === 'function' && user) {
      var quotaResult = approveDeviceUnderQuota_(user, profile, true);
      if (quotaResult && quotaResult.ok === false) {
        errors.push(String(quotaResult.error || 'quota'));
        return;
      }
      approved.push(row.deviceId);
      return;
    }
    updateRecord_(CONFIG.DEVICES_SHEET, row._row, {
      approvalMarker: '',
      deviceStatus: 'approved',
      updatedAt: nowIso_(),
    });
    approved.push(row.deviceId);
  });
  return { ok: true, approvedCount: approved.length, approved: approved, errors: errors };
}

function serverRevokeDevices_(payload) {
  var phone = serverPickPhone_(payload);
  var deviceId = serverPickDeviceId_(payload);
  if (!deviceId) {
    throw new Error('revokeDevice requires deviceId; empty=all machines is disabled');
  }
  if (!phone && !deviceId) {
    throw new Error('Missing phone or deviceId');
  }
  var rows = serverFindDevices_(phone, deviceId);
  var revoked = [];
  rows.forEach(function (row) {
    updateRecord_(CONFIG.DEVICES_SHEET, row._row, {
      approvalMarker: '',
      deviceStatus: 'revoked',
      updatedAt: nowIso_(),
    });
    revoked.push(row.deviceId);
  });
  return { ok: true, revokedCount: revoked.length, revoked: revoked };
}

function serverLockDevices_(payload) {
  var phone = serverPickPhone_(payload);
  var deviceId = serverPickDeviceId_(payload);
  if (!deviceId) {
    throw new Error('lockDevice requires deviceId; empty=all machines is disabled');
  }
  if (!phone && !deviceId) {
    throw new Error('Missing phone or deviceId');
  }
  var rows = serverFindDevices_(phone, deviceId);
  var locked = [];
  rows.forEach(function (row) {
    updateRecord_(CONFIG.DEVICES_SHEET, row._row, {
      approvalMarker: '',
      deviceStatus: 'locked',
      updatedAt: nowIso_(),
    });
    if (typeof lockDeviceAuthNow_ === 'function') {
      lockDeviceAuthNow_(
        {
          id: row.deviceId,
          installId: '',
          platform: row.platform || '',
          manufacturer: row.manufacturer || '',
          model: row.model || '',
          operatingSystem: row.operatingSystem || '',
          appVersion: row.appVersion || '',
        },
        row.phone || phone || '',
        false,
      );
    }
    locked.push(row.deviceId);
  });
  return { ok: true, lockedCount: locked.length, locked: locked };
}

function serverSetQuota_(payload) {
  var phone = serverPickPhone_(payload);
  if (!phone) {
    throw new Error('Missing phone');
  }
  var user = findUserByPhone_(phone);
  if (!user || !user._row) {
    throw new Error('User not found');
  }
  var patch = { updatedAt: nowIso_() };
  if (payload.maxExtraDevices != null && payload.maxExtraDevices !== '') {
    patch.maxExtraDevices = Math.max(0, Math.floor(Number(payload.maxExtraDevices)));
  }
  if (payload.maxExtraStaff != null && payload.maxExtraStaff !== '') {
    patch.maxExtraStaff = Math.max(0, Math.floor(Number(payload.maxExtraStaff)));
  }
  updateRecord_(CONFIG.USERS_SHEET, user._row, patch);
  var fresh = findUserById_(user.id) || user;
  return {
    ok: true,
    userId: fresh.id,
    phone: fresh.phone,
    maxExtraDevices: Number(fresh.maxExtraDevices || 0),
    maxExtraStaff: Number(fresh.maxExtraStaff || 0),
    maxDevicesAllowed: 1 + Number(fresh.maxExtraDevices || 0),
  };
}

function serverSetUserStatus_(payload) {
  var phone = serverPickPhone_(payload);
  var status = String(payload.status || '').trim().toLowerCase();
  if (!phone) {
    throw new Error('Missing phone');
  }
  if (status !== 'active' && status !== 'disabled') {
    throw new Error('status must be active or disabled');
  }
  var user = findUserByPhone_(phone);
  if (!user || !user._row) {
    throw new Error('User not found');
  }
  if (user.id === 'super-admin' || String(user.role || '') === 'super_admin') {
    throw new Error('Cannot change super admin status');
  }
  updateRecord_(CONFIG.USERS_SHEET, user._row, {
    userStatus: status,
    updatedAt: nowIso_(),
  });
  return { ok: true, userId: user.id, phone: user.phone, status: status };
}

function serverRecharge_(payload) {
  var phone = serverPickPhone_(payload);
  if (!phone) {
    throw new Error('Missing phone');
  }
  if (typeof ensureBillingSheets_ === 'function') {
    ensureBillingSheets_();
  }
  var user = findUserByPhone_(phone);
  if (!user) {
    throw new Error('User not found');
  }
  if (typeof resolveRechargePlan_ !== 'function' || typeof applyMerchantRecharge_ !== 'function') {
    throw new Error('Billing recharge helpers missing');
  }
  var hasExplicit =
    (Number(payload.months) > 0) ||
    (Number(payload.amount) > 0) ||
    (Number(payload.days) > 0) ||
    (Number(payload.daysAdded) > 0);
  var plan = resolveRechargePlan_({
    package: payload.plan || payload.package || (hasExplicit ? 'custom' : 'month'),
    amount: payload.amount,
    months: payload.months,
    daysAdded: payload.days || payload.daysAdded,
  });
  var targets = [];
  if (payload.targets && payload.targets.length) {
    targets = payload.targets;
  } else if (payload.deviceIds && payload.deviceIds.length) {
    for (var i = 0; i < payload.deviceIds.length; i++) {
      targets.push({ deviceId: String(payload.deviceIds[i] || '').trim() });
    }
  } else {
    targets.push({ deviceId: serverPickDeviceId_(payload) || '' });
  }
  var results = [];
  for (var t = 0; t < targets.length; t++) {
    var did = String((targets[t] && targets[t].deviceId) || '').trim();
    var targetUser = user;
    if (did) {
      var deviceRow =
        typeof findRecord_ === 'function'
          ? findRecord_(CONFIG.DEVICES_SHEET, function (row) {
              return String(row.deviceId || '') === did;
            })
          : null;
      if (deviceRow && deviceRow.userId && typeof findUserById_ === 'function') {
        var byId = findUserById_(deviceRow.userId);
        if (byId) targetUser = byId;
      }
    }
    if (!targetUser) {
      throw new Error('User not found');
    }
    results.push(applyMerchantRecharge_(targetUser, plan, { phone: 'server', userId: 'server' }, 'admin-ops', did));
  }
  var first = results[0] || {};
  return {
    ok: true,
    count: results.length,
    results: results,
    rechargeId: first.rechargeId,
    amount: plan.amount,
    months: plan.months,
    daysAdded: plan.daysAdded,
    userId: first.userId,
    phone: first.phone,
    displayName: first.displayName,
    expiresAtBefore: first.expiresAtBefore,
    expiresAtAfter: first.expiresAtAfter,
    deviceId: first.deviceId,
    machineNo: first.machineNo,
    machineLabel: first.machineLabel,
    billing: first.billing,
  };
}

function serverSetPassword_(payload) {
  var phone = serverPickPhone_(payload);
  var password = String(payload.password || '');
  if (!phone) {
    throw new Error('Missing phone');
  }
  if (password.length < 6 && !String(payload.passwordHash || '').trim()) {
    throw new Error('Password must be at least 6 characters');
  }
  var user = findUserByPhone_(phone);
  if (!user || !user._row) {
    throw new Error('User not found');
  }
  var salt = String(payload.passwordSalt || '').trim() || randomSecret_();
  var hash = String(payload.passwordHash || '').trim() || hashPassword_(password, salt);
  updateRecord_(CONFIG.USERS_SHEET, user._row, {
    passwordSalt: salt,
    passwordHash: hash,
    updatedAt: nowIso_(),
  });
  return { ok: true, userId: user.id, phone: user.phone, passwordSalt: salt, passwordHash: hash };
}

function serverDisableDeviceSoft_(payload) {
  if (typeof merchantOpDisableDevice_ !== 'function') {
    throw new Error('merchantOpDisableDevice_ missing');
  }
  var user = serverResolveUserByPhone_(payload);
  var deviceId = serverPickDeviceId_(payload);
  if (!deviceId) {
    throw new Error('Missing deviceId');
  }
  return Object.assign(
    { ok: true },
    merchantOpDisableDevice_({ userId: user.id, deviceId: deviceId }, 0, serverAdminOperator_()),
  );
}

function serverEnableDeviceSoft_(payload) {
  if (typeof merchantOpEnableDevice_ !== 'function') {
    throw new Error('merchantOpEnableDevice_ missing');
  }
  var user = serverResolveUserByPhone_(payload);
  var deviceId = serverPickDeviceId_(payload);
  if (!deviceId) {
    throw new Error('Missing deviceId');
  }
  return Object.assign(
    { ok: true },
    merchantOpEnableDevice_({ userId: user.id, deviceId: deviceId }, 0, serverAdminOperator_()),
  );
}

function serverAdminOperator_() {
  return { phone: 'server', userId: 'server' };
}

function serverCreateMerchant_(payload) {
  if (typeof merchantOpAddMerchant_ !== 'function') {
    throw new Error('merchantOpAddMerchant_ missing');
  }
  var phone = serverPickPhone_(payload);
  if (!phone) {
    throw new Error('Missing phone');
  }
  var password = String(payload.password || '');
  var displayName = String(payload.displayName || '').trim();
  if (!password || !displayName) {
    throw new Error('Missing password or displayName');
  }
  var result = merchantOpAddMerchant_(
    {
      id: payload.id,
      phone: phone,
      password: password,
      passwordSalt: payload.passwordSalt,
      passwordHash: payload.passwordHash,
      displayName: displayName,
      role: 'admin',
      allowedMenuPrefixes: payload.prefixes || payload.allowedMenuPrefixes || '',
      posMode: payload.posMode || 'retail',
      trialDays: payload.trialDays,
    },
    0,
    serverAdminOperator_(),
  );
  var waTo = String(payload.whatsappTo || phone).trim() || phone;
  return Object.assign({ ok: true, whatsappTo: waTo, password: password, userId: result.userId || result.id }, result);
}

function serverAddStaff_(payload) {
  if (typeof merchantOpAddStaff_ !== 'function') {
    throw new Error('merchantOpAddStaff_ missing');
  }
  var ownerPhone = String(payload.ownerPhone || '').trim();
  if (!ownerPhone) {
    throw new Error('Missing ownerPhone');
  }
  var owner = findUserByPhone_(ownerPhone);
  if (!owner) {
    throw new Error('Owner not found');
  }
  var ownerId = String(owner.ownerUserId || '').trim() || owner.id;
  return Object.assign(
    { ok: true },
    merchantOpAddStaff_(
      {
        id: payload.id,
        ownerUserId: ownerId,
        phone: payload.phone,
        password: payload.password || 'Aa123456',
        passwordSalt: payload.passwordSalt,
        passwordHash: payload.passwordHash,
        displayName: payload.displayName,
        jobTitle:
          typeof normalizeJobTitle_ === 'function'
            ? normalizeJobTitle_(payload.jobTitle || '销售') || '销售'
            : payload.jobTitle || '销售',
      },
      0,
      serverAdminOperator_(),
    ),
  );
}

function serverReplaceStaff_(payload) {
  if (typeof merchantOpReplaceStaff_ !== 'function') {
    throw new Error('merchantOpReplaceStaff_ missing');
  }
  var oldPhone = String(payload.oldPhone || '').trim();
  if (!oldPhone) {
    throw new Error('Missing oldPhone');
  }
  var staff = findUserByPhone_(oldPhone);
  if (!staff) {
    throw new Error('Staff not found');
  }
  return Object.assign(
    { ok: true },
    merchantOpReplaceStaff_(
      {
        userId: staff.id,
        newPhone: payload.newPhone || payload.phone,
        displayName: payload.displayName,
        password: payload.password,
        passwordSalt: payload.passwordSalt,
        passwordHash: payload.passwordHash,
        jobTitle: payload.jobTitle,
      },
      0,
      serverAdminOperator_(),
    ),
  );
}

function serverSetMenuPrefixes_(payload) {
  var phone = serverPickPhone_(payload);
  if (!phone) {
    throw new Error('Missing phone');
  }
  var user = findUserByPhone_(phone);
  if (!user || !user._row) {
    throw new Error('User not found');
  }
  var raw = String(payload.prefixes != null ? payload.prefixes : payload.allowedMenuPrefixes || '').trim();
  var upper = raw.toUpperCase();
  var prefixes;
  if (raw === '*' || upper === 'ALL' || raw === '__all__') {
    prefixes = '';
  } else if (raw) {
    prefixes = typeof resolveAllowedMenuPrefixes_ === 'function' ? resolveAllowedMenuPrefixes_(phone, raw) : raw;
  } else if (typeof resolveAllowedMenuPrefixes_ === 'function') {
    prefixes = resolveAllowedMenuPrefixes_(phone, '');
  } else {
    prefixes = 'd';
  }
  updateRecord_(CONFIG.USERS_SHEET, user._row, {
    allowedMenuPrefixes: prefixes,
    updatedAt: nowIso_(),
  });
  return { ok: true, userId: user.id, phone: user.phone, allowedMenuPrefixes: prefixes };
}

function serverSetWhatsappTo_(payload) {
  var phone = serverPickPhone_(payload);
  if (!phone) {
    throw new Error('Missing phone');
  }
  var user = findUserByPhone_(phone);
  if (!user) {
    throw new Error('User not found');
  }
  var waTo = String(payload.whatsappTo || '').trim() || String(user.phone || phone);
  return { ok: true, userId: user.id, phone: user.phone, whatsappTo: waTo, skipped: true, reason: 'wa_targets live in PG' };
}

function serverDeleteMerchant_(payload) {
  if (typeof merchantOpDeleteAccount_ !== 'function') {
    throw new Error('merchantOpDeleteAccount_ missing');
  }
  var phone = serverPickPhone_(payload);
  if (!phone) {
    throw new Error('Missing phone');
  }
  var user = findUserByPhone_(phone);
  if (!user) {
    throw new Error('User not found');
  }
  if (user.id === 'super-admin' || String(user.role || '') === 'super_admin') {
    throw new Error('Cannot delete super admin');
  }
  var staffDeleted = 0;
  if (!String(user.ownerUserId || '').trim()) {
    var staff = readRecords_(CONFIG.USERS_SHEET).filter(function (row) {
      return row && String(row.ownerUserId || '') === String(user.id);
    });
    staff.forEach(function (row) {
      try {
        merchantOpDeleteAccount_({ userId: row.id }, 0, serverAdminOperator_());
        staffDeleted += 1;
      } catch (e) {}
    });
  }
  var out = merchantOpDeleteAccount_({ userId: user.id }, 0, serverAdminOperator_());
  return Object.assign({ ok: true, staffDeleted: staffDeleted }, out);
}

function serverResolveUserByPhone_(payload) {
  var phone = serverPickPhone_(payload);
  if (!phone) {
    throw new Error('Missing phone');
  }
  var user = findUserByPhone_(phone);
  if (!user) {
    throw new Error('User not found');
  }
  return user;
}

function serverSetPrimaryDevice_(payload) {
  if (typeof merchantOpSetPrimary_ !== 'function') {
    throw new Error('merchantOpSetPrimary_ missing');
  }
  var user = serverResolveUserByPhone_(payload);
  var deviceId = serverPickDeviceId_(payload);
  if (!deviceId) {
    throw new Error('Missing deviceId');
  }
  return Object.assign(
    { ok: true },
    merchantOpSetPrimary_({ userId: user.id, deviceId: deviceId }, 0, serverAdminOperator_()),
  );
}

function serverSetDeviceMachineRole_(payload) {
  var user = serverResolveUserByPhone_(payload);
  var deviceId = serverPickDeviceId_(payload);
  if (!deviceId) {
    throw new Error('Missing deviceId');
  }
  if (typeof setDeviceMachineRoleForUser_ !== 'function') {
    throw new Error('setDeviceMachineRoleForUser_ missing');
  }
  return Object.assign(
    { ok: true },
    setDeviceMachineRoleForUser_(user.id, deviceId, payload.machineRole != null ? payload.machineRole : payload.role),
  );
}

function serverUnbindDevice_(payload) {
  if (typeof merchantOpUnbindDevice_ !== 'function') {
    throw new Error('merchantOpUnbindDevice_ missing');
  }
  var user = serverResolveUserByPhone_(payload);
  var deviceId = serverPickDeviceId_(payload);
  if (!deviceId) {
    throw new Error('Missing deviceId');
  }
  return Object.assign(
    { ok: true },
    merchantOpUnbindDevice_({ userId: user.id, deviceId: deviceId }, 0, serverAdminOperator_()),
  );
}


var POS_REPORTS_HEADERS_ = [
  'period',
  'dateKey',
  'ownerUserId',
  'phone',
  'displayName',
  'salesCount',
  'salesTotal',
  'refundCount',
  'refundTotal',
  'expenseCount',
  'expenseTotal',
  'net',
  'cash',
  'transfer',
];

var POS_SETTLEMENT_EXPENSES_HEADERS_ = [
  'kind',
  'dateKey',
  'ownerUserId',
  'phone',
  'displayName',
  'supplierName',
  'category',
  'type',
  'amount',
  'status',
  'refId',
  'note',
];

/** PG SoT → overwrite view-only summary tab (日报月报 / 结算支出). */
function serverReplaceSummarySheet_(payload, sheetName, headers) {
  var rows = payload && payload.rows ? payload.rows : [];
  var name = String((payload && payload.sheet) || sheetName || '').trim() || sheetName;
  if (!headers || !headers.length) {
    throw new Error('summary headers missing');
  }
  return withScriptLock_(function () {
    var spreadsheet = getSpreadsheet_();
    var sheet = spreadsheet.getSheetByName(name);
    if (!sheet) {
      sheet = spreadsheet.insertSheet(name);
    }
    var values = [headers.slice()];
    for (var i = 0; i < rows.length; i++) {
      var r = rows[i] || {};
      var line = [];
      for (var h = 0; h < headers.length; h++) {
        var key = headers[h];
        var v = r[key];
        line.push(v == null ? '' : v);
      }
      values.push(line);
    }
    sheet.clear();
    sheet.getRange(1, 1, values.length, headers.length).setValues(values);
    sheet.setFrozenRows(1);
    try {
      sheet.setTabColor('#1B5E20');
    } catch (e) {}
    return { ok: true, sheet: name, written: rows.length };
  });
}

/** Delete ingested 流水 rows by id. PG keeps the data. */
function serverPurgeLedgerRows_(payload) {
  return withScriptLock_(function () {
    var ids = [].concat(
      (payload && payload.ledgerIds) || [],
      (payload && payload.salesIds) || [],
      (payload && payload.expenseIds) || [],
      (payload && payload.settlementIds) || [],
      (payload && payload.fxIds) || [],
    );
    var ledger = serverDeleteRowsByIds_(CONFIG.LEDGER_SHEET, ids);
    return { ok: true, sales: ledger, expenses: 0, fx: 0, ledger: ledger };
  });
}

function serverDeleteRowsByIds_(sheetName, ids) {
  if (!ids || !ids.length) return 0;
  var want = {};
  var i;
  for (i = 0; i < ids.length; i++) {
    var id = String(ids[i] || '').trim();
    if (id) want[id] = true;
  }
  var records = readRecords_(sheetName);
  var rowNums = [];
  records.forEach(function (row) {
    if (want[String(row.id || '')]) rowNums.push(row._row);
  });
  rowNums.sort(function (a, b) {
    return b - a;
  });
  var sheet = getSpreadsheet_().getSheetByName(sheetName);
  if (!sheet) return 0;
  for (i = 0; i < rowNums.length; i++) {
    sheet.deleteRow(rowNums[i]);
  }
  return rowNums.length;
}

/** Merge PG payload row into an existing Menu record (overlay by code). */
function mergeMenuPayloadIntoRecord_(existing, incoming, now) {
  var inc = incoming || {};
  var ex = existing || {};
  var active = inc.active;
  var deleted = inc.deleted;
  return {
    group: String(inc.group || ex.group || ''),
    category: String(inc.category || ex.category || ''),
    name: String(inc.name || ex.name || ''),
    price: inc.price != null && inc.price !== '' ? inc.price : ex.price != null ? ex.price : '',
    code: String(inc.code || ex.code || ''),
    note: inc.note != null ? String(inc.note) : String(ex.note || ''),
    imageUrl: String(inc.imageUrl || inc.image_url || ex.imageUrl || ''),
    sortOrder: inc.sortOrder != null ? inc.sortOrder : inc.sort_order != null ? inc.sort_order : ex.sortOrder != null ? ex.sortOrder : 0,
    active: active === false || active === 'FALSE' || active === 'false' ? 'FALSE' : active === true || active === 'TRUE' || active === 'true' ? 'TRUE' : String(ex.active || 'TRUE'),
    deleted: deleted === true || deleted === 'TRUE' || deleted === 'true' ? 'TRUE' : deleted === false || deleted === 'FALSE' || deleted === 'false' ? 'FALSE' : String(ex.deleted || 'FALSE'),
    groupCode: String(inc.groupCode || inc.group_code || ex.groupCode || ''),
    categoryCode: String(inc.categoryCode || inc.category_code || ex.categoryCode || ''),
    version: inc.version != null && inc.version !== '' ? inc.version : ex.version != null ? ex.version : '',
    updatedAt: String(inc.updatedAt || inc.updated_at || now),
    requiresSettlement: String(inc.requiresSettlement || inc.requires_settlement || ex.requiresSettlement || ''),
    supplierName: String(inc.supplierName || inc.supplier_name || ex.supplierName || ''),
    supplierCost: inc.supplierCost != null ? inc.supplierCost : inc.supplier_cost != null ? inc.supplier_cost : ex.supplierCost != null ? ex.supplierCost : '',
  };
}

/** Flat Menu record → Sheet row array (MENU_HEADERS order). */
function menuRecordToSheetRow_(rec, now) {
  var r = rec || {};
  var active = r.active;
  var deleted = r.deleted;
  return [
    String(r.group || ''),
    String(r.category || ''),
    String(r.name || ''),
    r.price == null || r.price === '' ? '' : r.price,
    String(r.code || ''),
    String(r.note || ''),
    String(r.imageUrl || r.image_url || ''),
    r.sortOrder != null ? r.sortOrder : r.sort_order != null ? r.sort_order : 0,
    active === false || active === 'FALSE' || active === 'false' ? 'FALSE' : 'TRUE',
    deleted === true || deleted === 'TRUE' || deleted === 'true' ? 'TRUE' : 'FALSE',
    String(r.groupCode || r.group_code || ''),
    String(r.categoryCode || r.category_code || ''),
    r.version != null && r.version !== '' ? r.version : '',
    String(r.updatedAt || r.updated_at || now),
    String(r.requiresSettlement || r.requires_settlement || ''),
    String(r.supplierName || r.supplier_name || ''),
    r.supplierCost != null ? r.supplierCost : r.supplier_cost != null ? r.supplier_cost : '',
  ];
}

/**
 * PG SoT → **叠加**写入 5.0 Menu（按 code upsert；Sheet 独有行保留；非全量清空）。
 * Admin / Server 仍通过 action=replaceMenu 调用（语义为 merge overlay）。
 */
function serverReplaceMenu_(payload) {
  var rows = payload && payload.rows ? payload.rows : [];
  if (!rows || !rows.length) {
    throw new Error('Menu rows empty');
  }
  if (typeof MENU_HEADERS === 'undefined' || !MENU_HEADERS || !MENU_HEADERS.length) {
    throw new Error('MENU_HEADERS missing');
  }
  return withScriptLock_(function () {
    var spreadsheet = getSpreadsheet_();
    var sheet = spreadsheet.getSheetByName(CONFIG.MENU_SHEET);
    if (!sheet) {
      sheet = spreadsheet.insertSheet(CONFIG.MENU_SHEET);
    }
    var now = nowIso_();
    var existingRows = readRecords_(CONFIG.MENU_SHEET).filter(function (row) {
      return String(row.name || '').trim();
    });
    var byCode = {};
    existingRows.forEach(function (row) {
      var code = String(row.code || '').trim().toLowerCase();
      if (code) {
        byCode[code] = row;
      }
    });
    for (var i = 0; i < rows.length; i++) {
      var inc = rows[i] || {};
      var code = String(inc.code || '').trim().toLowerCase();
      if (!code) {
        continue;
      }
      byCode[code] = mergeMenuPayloadIntoRecord_(byCode[code], inc, now);
    }
    var mergedList = Object.keys(byCode).map(function (key) {
      return byCode[key];
    });
    mergedList.sort(function (a, b) {
      var ga = String(a.groupCode || '').localeCompare(String(b.groupCode || ''));
      if (ga !== 0) {
        return ga;
      }
      var ca = String(a.categoryCode || '').localeCompare(String(b.categoryCode || ''));
      if (ca !== 0) {
        return ca;
      }
      var sa = (Number(a.sortOrder) || 0) - (Number(b.sortOrder) || 0);
      if (sa !== 0) {
        return sa;
      }
      return String(a.code || '').localeCompare(String(b.code || ''));
    });
    var values = [MENU_HEADERS.slice()];
    for (var j = 0; j < mergedList.length; j++) {
      values.push(menuRecordToSheetRow_(mergedList[j], now));
    }
    sheet.clear();
    sheet.getRange(1, 1, values.length, MENU_HEADERS.length).setValues(values);
    sheet.setFrozenRows(1);
    if (typeof normalizeMenuSheet_ === 'function') {
      normalizeMenuSheet_({ bumpVersion: true, writeBack: true });
    }
    var current = Number(getAdminConfig_('MENU_VERSION', false) || '1');
    setAdminConfig_('MENU_VERSION', String(current + 1), 'Menu 表最后修改版本');
    return {
      ok: true,
      mode: 'overlay',
      pushed: rows.length,
      merged: mergedList.length,
      written: rows.length,
      menuVersion: getAdminConfig_('MENU_VERSION', false) || '',
    };
  });
}

function serverAdminSettle_(payload) {
  return withScriptLock_(function () {
    if (typeof LEDGER_HEADERS !== 'undefined') {
      ensureSheet_(getSpreadsheet_(), CONFIG.LEDGER_SHEET, LEDGER_HEADERS);
    } else if (typeof ensureLedgerSheet_ === 'function') {
      ensureLedgerSheet_();
    }
    var ids = payload.obligationIds || payload.ids || [];
    if (!ids.length && payload.obligationId) {
      ids = [payload.obligationId];
    }
    if (!Array.isArray(ids) || !ids.length) {
      throw new Error('Missing obligationIds');
    }
    var paymentMethod = typeof requireChoice_ === 'function'
      ? requireChoice_(payload.paymentMethod || 'Cash', ['Cash', 'Card', 'Transfer'], '付款方式无效。')
      : String(payload.paymentMethod || 'Cash');
    var settleDate = String(payload.settleDate || nowIso_().substring(0, 10));
    if (Number.isNaN(new Date(settleDate).getTime())) {
      throw new Error('结算业务日无效。');
    }
    var note = String(payload.note || 'admin-settle');
    var uploadedAt = nowIso_();
    var createdAt = typeof toBusinessDateTime_ === 'function' ? toBusinessDateTime_(uploadedAt) : uploadedAt;
    var obligations = [];
    for (var i = 0; i < ids.length; i++) {
      var oid = String(ids[i] || '').trim();
      if (!oid) continue;
      var ob =
        typeof findObligation_ === 'function'
          ? findObligation_(function (row) {
              return row.id === oid;
            })
          : findRecord_(CONFIG.LEDGER_SHEET, function (row) {
              return row.id === oid && String(row.kind || '') === 'settlement_obligation';
            });
      if (!ob) {
        throw new Error('结算义务不存在：' + oid);
      }
      if (String(ob.status || '') === 'settled') {
        throw new Error('义务已结清：' + oid);
      }
      obligations.push(ob);
    }
    if (!obligations.length) {
      throw new Error('没有可结算义务');
    }
    var userId = String(obligations[0].userId || '');
    var deviceId = String(obligations[0].deviceId || '') || 'admin-settle';
    for (var u = 1; u < obligations.length; u++) {
      if (String(obligations[u].userId || '') !== userId) {
        throw new Error('一次代结只能同一商户');
      }
    }
    var supplierName = String(payload.supplierName || '').trim();
    var normalized = [];
    var totalAmount = 0;
    obligations.forEach(function (obligation) {
      var qty = Number(obligation.qty) || 0;
      var already = Number(obligation.settledQty) || 0;
      var remain = Math.max(0, qty - already);
      var settleQty =
        payload.settleQty != null && String(payload.settleQty) !== ''
          ? Number(payload.settleQty)
          : remain;
      if (!(settleQty > 0)) {
        throw new Error('结算数量必须大于 0：' + obligation.id);
      }
      if (already + settleQty > qty + 1e-9) {
        throw new Error('结算数量超过未结数量：' + (obligation.productName || obligation.id));
      }
      var unit =
        payload.settleUnitPrice != null && String(payload.settleUnitPrice) !== ''
          ? Number(payload.settleUnitPrice)
          : Number(obligation.defaultCost) || 0;
      if (!(unit >= 0)) {
        throw new Error('结算单价无效。');
      }
      var amount = typeof money_ === 'function' ? money_(settleQty * unit) : Math.round(settleQty * unit * 100) / 100;
      if (!supplierName) {
        supplierName = String(obligation.supplierName || '').trim();
      }
      normalized.push({
        lineId: Utilities.getUuid(),
        obligation: obligation,
        settleQty: settleQty,
        unit: unit,
        amount: amount,
      });
      totalAmount = typeof money_ === 'function' ? money_(totalAmount + amount) : Math.round((totalAmount + amount) * 100) / 100;
    });
    if (totalAmount <= 0) {
      throw new Error('结算合计必须大于 0。');
    }
    var batchId = Utilities.getUuid();
    var expenseId = batchId;
    var settleDay = settleDate.substring(0, 10);
    var writeRow =
      typeof appendLedger_ === 'function'
        ? function (kind, rec) {
            appendLedger_(kind, rec);
          }
        : function (kind, rec) {
            rec.kind = kind;
            appendRecord_(CONFIG.LEDGER_SHEET, rec);
          };
    writeRow('settlement', {
      id: batchId,
      deviceId: deviceId,
      userId: userId,
      date: settleDay,
      type: 'supplier_settlement',
      category: supplierName || 'Settlement',
      amount: totalAmount,
      paymentMethod: paymentMethod,
      note: note || 'Settlement ' + batchId,
      createdBy: 'admin-server',
      createdAt: createdAt,
      uploadedAt: createdAt,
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
      recipient: supplierName || 'admin-server',
    });
    normalized.forEach(function (n) {
      writeRow('settlement_line', {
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
        uploadedAt: createdAt,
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
        updatedAt: createdAt,
      });
    });
    return {
      ok: true,
      batchId: batchId,
      expenseId: expenseId,
      totalAmount: totalAmount,
      settled: normalized.length,
      userId: userId,
      deviceId: deviceId,
    };
  });
}

function serverSyncProductImages_(payload) {
  throw new Error('01006');
}

function serverSetWaReportSettings_(payload) {
  if (payload.hour != null && String(payload.hour) !== '') {
    var h = Number(payload.hour);
    if (!Number.isFinite(h) || h < 0 || h > 23) {
      throw new Error('hour must be 0-23');
    }
    setAdminConfig_('WA_REPORT_HOUR', String(Math.floor(h)), 'Daily WA report hour 0-23');
  }
  if (payload.enabled != null && payload.enabled !== '') {
    var on =
      payload.enabled === true ||
      payload.enabled === 'TRUE' ||
      payload.enabled === 'true' ||
      payload.enabled === 1 ||
      payload.enabled === '1';
    setAdminConfig_('WA_REPORT_ENABLED', on ? 'TRUE' : 'FALSE', 'Daily WA report scheduler');
  }
  if (payload.timeZone) {
    setAdminConfig_('WA_REPORT_TZ', String(payload.timeZone), 'Daily WA report timezone');
  }
  return {
    ok: true,
    hour: getAdminConfig_('WA_REPORT_HOUR', false) || '',
    enabled: getAdminConfig_('WA_REPORT_ENABLED', false) || '',
    timeZone: getAdminConfig_('WA_REPORT_TZ', false) || '',
  };
}

function serverSetWaTargetFlags_(payload) {
  var shopKey = String(payload.shopKey || payload.userId || '').trim();
  var phone = serverPickPhone_(payload);
  if (!shopKey && phone) {
    var user = findUserByPhone_(phone);
    if (user) shopKey = user.id;
  }
  if (!shopKey) {
    throw new Error('Missing shopKey');
  }
  return { ok: true, shopKey: shopKey, skipped: true, reason: 'wa_targets live in PG' };
}

var ADMIN_CONFIG_ALLOWED_KEYS_ = {
  BILLING_UNIT_AMOUNT: 1,
  BILLING_UNIT_DAYS: 1,
  BILLING_MONTH_MONTHS: 1,
  BILLING_MONTH_AMOUNT: 1,
  BILLING_YEAR_AMOUNT: 1,
  BILLING_YEAR_MONTHS: 1,
  BILLING_GRACE_DAYS: 1,
  BILLING_TRIAL_DAYS: 1,
  BILLING_LEGACY_GRANT_DAYS: 1,
  BILLING_EXEMPT_PHONES: 1,
  BILLING_OPERATOR_PHONES: 1,
};

function serverUpdateMerchant_(payload) {
  var phone = serverPickPhone_(payload);
  if (!phone) {
    throw new Error('Missing phone');
  }
  var user = findUserByPhone_(phone);
  if (!user || !user._row) {
    throw new Error('User not found');
  }
  var patch = { updatedAt: nowIso_() };
  if (payload.displayName != null && String(payload.displayName).trim()) {
    patch.displayName = String(payload.displayName).trim();
  }
  if (payload.posMode != null && String(payload.posMode).trim()) {
    patch.posMode =
      typeof normalizePosMode_ === 'function'
        ? normalizePosMode_(payload.posMode)
        : String(payload.posMode).trim().toLowerCase();
  }
  if (payload.jobTitle != null && String(payload.jobTitle).trim()) {
    patch.jobTitle =
      typeof normalizeJobTitle_ === 'function' ? normalizeJobTitle_(payload.jobTitle) || '员工' : String(payload.jobTitle).trim();
    if (typeof roleForJobTitle_ === 'function') {
      var nextRole = roleForJobTitle_(user.role, patch.jobTitle);
      if (String(nextRole || '') !== String(user.role || '')) {
        patch.role = nextRole;
      }
    }
  }
  updateRecord_(CONFIG.USERS_SHEET, user._row, patch);
  return {
    ok: true,
    userId: user.id,
    phone: user.phone,
    displayName: patch.displayName || user.displayName,
    posMode: patch.posMode || user.posMode,
    jobTitle: patch.jobTitle != null ? patch.jobTitle : user.jobTitle,
    role: patch.role || user.role,
  };
}

function serverGetAdminConfig_(payload) {
  var keys = payload.keys && payload.keys.length ? payload.keys : Object.keys(ADMIN_CONFIG_ALLOWED_KEYS_);
  var out = {};
  for (var i = 0; i < keys.length; i++) {
    var key = String(keys[i] || '');
    if (!ADMIN_CONFIG_ALLOWED_KEYS_[key]) continue;
    out[key] = getAdminConfig_(key, false) || '';
  }
  return { ok: true, config: out };
}

function serverSetAdminConfig_(payload) {
  var entries = payload.entries || payload.config || {};
  var written = [];
  var keys = Object.keys(entries);
  for (var i = 0; i < keys.length; i++) {
    var key = String(keys[i] || '');
    if (!ADMIN_CONFIG_ALLOWED_KEYS_[key]) continue;
    setAdminConfig_(key, String(entries[key] == null ? '' : entries[key]), key);
    written.push(key);
  }
  return serverGetAdminConfig_({ keys: written.length ? written : Object.keys(ADMIN_CONFIG_ALLOWED_KEYS_) });
}

function parseExpiresAtForGas_(raw) {
  var s = String(raw || '').trim();
  if (!s) return '';
  if (/^\d{4}-\d{2}-\d{2}$/.test(s)) s = s + 'T23:59:59+07:00';
  var d = new Date(s);
  if (isNaN(d.getTime())) throw new Error('到期日无效，请用 YYYY-MM-DD');
  return d.toISOString();
}

function serverAdjustBilling_(payload) {
  if (typeof ensureBillingSheets_ === 'function') {
    ensureBillingSheets_();
  }
  var user = serverResolveUserByPhone_(payload);
  var deviceId = serverPickDeviceId_(payload) || '';
  var record =
    deviceId && typeof findBillingSeat_ === 'function'
      ? findBillingSeat_(user.id, deviceId)
      : typeof findBillingSeat_ === 'function'
        ? findBillingSeat_(user.id, '')
        : null;
  if (!record) {
    if (deviceId) {
      throw new Error('该设备没有计费席位。');
    }
    var accountAfter;
    var accountDays = 0;
    if (payload.expiresAt && String(payload.expiresAt).trim()) {
      accountAfter = parseExpiresAtForGas_(payload.expiresAt);
    } else {
      accountDays = Number(payload.days != null ? payload.days : payload.daysAdded);
      if (!Number.isFinite(accountDays) || accountDays === 0) {
        throw new Error('days or expiresAt required');
      }
      accountAfter = new Date(Date.now() + accountDays * 24 * 60 * 60 * 1000).toISOString();
    }
    if (typeof applyAccountSeatOnly_ !== 'function') {
      throw new Error('计费席位不存在。');
    }
    return applyAccountSeatOnly_(user, {
      expiresAtAfter: accountAfter,
      daysAdded: accountDays,
      amount: 0,
      operator: { phone: 'server', userId: 'server' },
      note: String(payload.note || 'admin-adjust'),
      opType: 'adjust',
    });
  }
  var before = record.expiresAt ? String(record.expiresAt) : '';
  var afterIso;
  var daysAdded = 0;
  if (payload.expiresAt && String(payload.expiresAt).trim()) {
    afterIso = parseExpiresAtForGas_(payload.expiresAt);
    if (before) {
      daysAdded = Math.round((new Date(afterIso).getTime() - new Date(before).getTime()) / 86400000);
    }
  } else {
    daysAdded = Number(payload.days != null ? payload.days : payload.daysAdded);
    if (!Number.isFinite(daysAdded) || daysAdded === 0) {
      throw new Error('days or expiresAt required');
    }
    var beforeMs = before ? new Date(before).getTime() : 0;
    var baseMs = beforeMs > Date.now() ? beforeMs : Date.now();
    afterIso = new Date(baseMs + daysAdded * 24 * 60 * 60 * 1000).toISOString();
  }
  var now = nowIso_();
  updateRecord_(BILLING_MERCHANT_SHEET, record._row, {
    planStatus: typeof computePlanStatusFromExpiry_ === 'function' ? computePlanStatusFromExpiry_(afterIso) : 'active',
    expiresAt: afterIso,
    updatedAt: now,
  });
  var logId = Utilities.getUuid();
  if (typeof appendRechargeLogSafe_ === 'function') {
    appendRechargeLogSafe_({
      id: logId,
      userId: user.id,
      phone: user.phone || '',
      displayName: user.displayName || user.phone || '',
      amount: 0,
      daysAdded: daysAdded,
      expiresAtBefore: before,
      expiresAtAfter: afterIso,
      operatorPhone: 'server',
      operatorUserId: 'server',
      note: String(payload.note || 'admin-adjust'),
      createdAt: now,
      deviceId: deviceId,
      machineNo: record.machineNo || '',
      opsFeeAmount: 0,
      opType: 'adjust',
    });
  }
  return {
    ok: true,
    rechargeId: logId,
    userId: user.id,
    phone: user.phone,
    deviceId: deviceId,
    daysAdded: daysAdded,
    expiresAtBefore: before,
    expiresAtAfter: afterIso,
  };
}

/** @deprecated 5.0: 日报/月报由 Server /wa/send-report。 */
function serverSendWaReport_(payload) {
  throw new Error('01006');
}


// ===== merged from MerchantOps.gs =====
/**
 * Merchant management ops (Server50 / 管理端调用 merchantOp* 直接函数).
 * POS action=merchantOps 已拒绝（01006）。不再写 MerchantOpsLog；审计在 PG audit_log。
 */

var MERCHANT_OPS_LOG_SHEET = 'MerchantOpsLog';
var MERCHANT_OPS_LOG_HEADERS = [
  'id',
  'opType',
  'targetUserId',
  'targetPhone',
  'targetDeviceId',
  'opsFeeAmount',
  'subscriptionAmount',
  'detailJson',
  'operatorPhone',
  'operatorUserId',
  'createdAt',
];

function ensureMerchantOpsLogSheet_() {
  // 5.0: do not create MerchantOpsLog. Admin audit is PG audit_log.
  return null;
}

function logMerchantOp_(entry) {
  // 5.0: do not write MerchantOpsLog. Admin audit is PG audit_log.
  return Utilities.getUuid();
}

function resolveOpsFeeAmount_(payload) {
  if (payload && payload.opsFeeAmount != null && payload.opsFeeAmount !== '') {
    const n = Number(payload.opsFeeAmount);
    if (!Number.isFinite(n) || n < 0) {
      throw new Error('操作费金额无效。');
    }
    return n;
  }
  return defaultMerchantOpsFee_();
}

/**
 * POS action=merchantOps — 5.0 拒绝。管理端走 Server50 → merchantOp*。
 */
function merchantOps_(payload) {
  requireString_(payload && payload.token, '缺少登录会话。');
  requireSessionUser_(payload.token);
  throw new Error('01006');
}

function merchantOpAddMerchant_(payload, opsFeeAmount, operator) {
  const phone = normalizePhone_(payload.phone);
  const password = requireString_(payload.password, '请输入密码。');
  const displayName = requireString_(payload.displayName, '请输入商户名称。');
  if (String(password).length < 6) {
    throw new Error('00109');
  }
  if (findUserByPhone_(phone)) {
    throw new Error('手机号已存在：' + phone);
  }
  let role = String(payload.role || 'admin').trim().toLowerCase();
  if (role !== 'admin' && role !== 'staff') {
    role = 'admin';
  }
  if (typeof resolveRoleForNewUser_ === 'function') {
    role = resolveRoleForNewUser_(phone, role);
  }
  const created = writeStaffUserRow_({
    id: payload.id,
    phone: phone,
    password: password,
    passwordSalt: payload.passwordSalt,
    passwordHash: payload.passwordHash,
    displayName: displayName,
    role: role,
    allowedMenuPrefixes: payload.allowedMenuPrefixes,
    posMode: payload.posMode || 'retail',
  });
  const user = findUserById_(created.id);
  if (typeof onMerchantUserCreatedForBilling_ === 'function' && user) {
    try {
      onMerchantUserCreatedForBilling_(user, {
        trialDays: payload.trialDays != null ? payload.trialDays : undefined,
      });
    } catch (e) {}
  }
  const logId = logMerchantOp_({
    opType: 'addMerchant',
    targetUserId: created.id,
    targetPhone: phone,
    opsFeeAmount: opsFeeAmount,
    detailJson: JSON.stringify({ displayName: displayName, role: role }),
    operatorPhone: operator.phone,
    operatorUserId: operator.userId,
  });
  return {
    logId: logId,
    userId: created.id,
    phone: phone,
    displayName: displayName,
    role: role,
    passwordSalt: created.passwordSalt,
    passwordHash: created.passwordHash,
  };
}

function merchantOpAddDeviceQuota_(payload, opsFeeAmount, operator) {
  const userId = requireString_(payload.userId || payload.targetUserId, '缺少商户。');
  const user = findUserById_(userId);
  if (!user || !isUserActive_(user)) {
    throw new Error('00102');
  }
  const qty = Math.max(1, Math.floor(Number(payload.quantity || payload.qty || 1)));
  const next = maxExtraDevicesOf_(user) + qty;
  updateRecord_(CONFIG.USERS_SHEET, user._row, {
    maxExtraDevices: next,
    updatedAt: nowIso_(),
  });
  const logId = logMerchantOp_({
    opType: 'addDeviceQuota',
    targetUserId: user.id,
    targetPhone: user.phone,
    opsFeeAmount: opsFeeAmount,
    detailJson: JSON.stringify({ quantity: qty, maxExtraDevices: next }),
    operatorPhone: operator.phone,
    operatorUserId: operator.userId,
  });
  return {
    logId: logId,
    userId: user.id,
    phone: user.phone,
    quantity: qty,
    maxExtraDevices: next,
    maxDevicesAllowed: 1 + next,
  };
}

function merchantOpAddStaff_(payload, opsFeeAmount, operator) {
  const ownerId = requireString_(payload.ownerUserId || payload.companyUserId, '请选择总公司。');
  const owner = findUserById_(ownerId);
  if (!owner || !isUserActive_(owner)) {
    throw new Error('总公司账号无效。');
  }
  if (String(owner.ownerUserId || '').trim()) {
    throw new Error('请选择主账户（总公司），不能选下属员工。');
  }
  const phone = normalizePhone_(payload.phone);
  if (findUserByPhone_(phone)) {
    throw new Error('手机号已存在：' + phone);
  }
  const qty = Math.max(1, Math.floor(Number(payload.quantity || 1)));
  const nextStaffQuota = Math.max(maxExtraStaffOf_(owner), countStaffUnderOwner_(owner.id) + qty);
  updateRecord_(CONFIG.USERS_SHEET, owner._row, {
    maxExtraStaff: nextStaffQuota,
    updatedAt: nowIso_(),
  });
  if (countStaffUnderOwner_(owner.id) >= maxExtraStaffOf_(findUserById_(owner.id))) {
    // after bump, room for at least one
  }
  const jobTitle =
    typeof normalizeJobTitle_ === 'function'
      ? normalizeJobTitle_(payload.jobTitle || '销售') || '销售'
      : String(payload.jobTitle || '销售').trim() || '销售';
  const displayName = String(payload.displayName || '').trim() || jobTitle + '-' + phone;
  const password = String(payload.password || 'Aa123456');
  const created = writeStaffUserRow_({
    id: payload.id,
    phone: phone,
    password: password,
    passwordSalt: payload.passwordSalt,
    passwordHash: payload.passwordHash,
    displayName: displayName,
    role: typeof roleForJobTitle_ === 'function' ? roleForJobTitle_('staff', jobTitle) : 'staff',
    allowedMenuPrefixes: owner.allowedMenuPrefixes || '',
    posMode: owner.posMode || 'retail',
  });
  const createdUser = findUserById_(created.id);
  if (createdUser && createdUser._row) {
    updateRecord_(CONFIG.USERS_SHEET, createdUser._row, {
      ownerUserId: owner.id,
      jobTitle: jobTitle,
      updatedAt: nowIso_(),
    });
  }
  const staffUser = findUserById_(created.id);
  if (typeof onMerchantUserCreatedForBilling_ === 'function' && staffUser) {
    try {
      onMerchantUserCreatedForBilling_(staffUser, {
        trialDays: payload.trialDays != null ? payload.trialDays : undefined,
      });
    } catch (e) {}
  }
  const logId = logMerchantOp_({
    opType: 'addStaff',
    targetUserId: created.id,
    targetPhone: phone,
    opsFeeAmount: opsFeeAmount,
    detailJson: JSON.stringify({
      ownerUserId: owner.id,
      jobTitle: jobTitle,
      maxExtraStaff: nextStaffQuota,
      note: 'quantity raises staff quota; one phone creates one user',
    }),
    operatorPhone: operator.phone,
    operatorUserId: operator.userId,
  });
  return {
    logId: logId,
    ownerUserId: owner.id,
    staffUserId: created.id,
    userId: created.id,
    phone: phone,
    displayName: displayName,
    jobTitle: jobTitle,
    maxExtraStaff: nextStaffQuota,
  };
}

function merchantOpSetPrimary_(payload, opsFeeAmount, operator) {
  const userId = requireString_(payload.userId || payload.targetUserId, '缺少账号。');
  const deviceId = requireString_(payload.deviceId, '缺少设备。');
  const out = setPrimaryDeviceForUser_(userId, deviceId);
  const user = findUserById_(userId);
  const logId = logMerchantOp_({
    opType: 'setPrimary',
    targetUserId: userId,
    targetPhone: user && user.phone,
    targetDeviceId: deviceId,
    opsFeeAmount: opsFeeAmount,
    operatorPhone: operator.phone,
    operatorUserId: operator.userId,
  });
  return Object.assign({ logId: logId }, out);
}

function merchantOpUnbindDevice_(payload, opsFeeAmount, operator) {
  const userId = requireString_(payload.userId || payload.targetUserId, '缺少账号。');
  const deviceId = requireString_(payload.deviceId, '缺少设备。');
  const row = findDevice_(userId, deviceId);
  if (!row) {
    throw new Error('设备不存在。');
  }
  const approvedCount = countApprovedDevices_(userId);
  if (isPrimaryDeviceRow_(row) && approvedCount > 1) {
    throw new Error(
      '主设备下仍有其他已绑定设备，不允许解绑或删除主设备。请先停用，或先将主设备改到其它机后再解绑。',
    );
  }
  const user = findUserById_(userId);
  hardDeleteDeviceByRow_(row);
  // Do not auto-transfer primary; admin must 换机/setPrimary if primary was removed as sole device.
  const logId = logMerchantOp_({
    opType: 'unbindDevice',
    targetUserId: userId,
    targetPhone: user && user.phone,
    targetDeviceId: deviceId,
    opsFeeAmount: opsFeeAmount,
    operatorPhone: operator.phone,
    operatorUserId: operator.userId,
  });
  return { logId: logId, userId: userId, deviceId: deviceId, deleted: true };
}

/** Soft-disable a device (keep Devices row); preferred when primary has sibling machines. */
function merchantOpDisableDevice_(payload, opsFeeAmount, operator) {
  const userId = requireString_(payload.userId || payload.targetUserId, '缺少账号。');
  const deviceId = requireString_(payload.deviceId, '缺少设备。');
  const row = findDevice_(userId, deviceId);
  if (!row) {
    throw new Error('设备不存在。');
  }
  const wasPrimary = isPrimaryDeviceRow_(row);
  updateRecord_(CONFIG.DEVICES_SHEET, row._row, {
    deviceStatus: 'disabled',
    isPrimaryDevice: '',
    updatedAt: nowIso_(),
  });
  readRecords_(CONFIG.SESSIONS_SHEET)
    .filter(
      s =>
        String(s.userId || '') === userId &&
        String(s.deviceId || '') === deviceId &&
        !s.revokedAt,
    )
    .forEach(s => updateRecord_(CONFIG.SESSIONS_SHEET, s._row, { revokedAt: nowIso_() }));
  // Primary cleared but NOT auto-moved — admin must use 换机/setPrimary.
  const user = findUserById_(userId);
  const logId = logMerchantOp_({
    opType: 'disableDevice',
    targetUserId: userId,
    targetPhone: user && user.phone,
    targetDeviceId: deviceId,
    opsFeeAmount: opsFeeAmount,
    detailJson: JSON.stringify({ wasPrimary: wasPrimary, primaryAutoTransfer: false }),
    operatorPhone: operator.phone,
    operatorUserId: operator.userId,
  });
  return {
    logId: logId,
    userId: userId,
    deviceId: deviceId,
    deviceStatus: 'disabled',
    wasPrimary: wasPrimary,
    note: wasPrimary ? '主设备已停用，请管理员换机指定新主设备。' : '',
  };
}

/** Re-enable a soft-disabled device (counts toward quota again). */
function merchantOpEnableDevice_(payload, opsFeeAmount, operator) {
  const userId = requireString_(payload.userId || payload.targetUserId, '缺少账号。');
  const deviceId = requireString_(payload.deviceId, '缺少设备。');
  const row = findDevice_(userId, deviceId);
  if (!row) {
    throw new Error('设备不存在。');
  }
  if (String(row.deviceStatus || '') !== 'disabled') {
    throw new Error('仅可启用已停用的设备。');
  }
  const user = findUserById_(userId);
  if (!user || !isUserActive_(user)) {
    throw new Error('00102');
  }
  const approved = countApprovedDevices_(userId);
  const allowed = maxDevicesAllowed_(user);
  if (approved >= allowed) {
    throw new Error('已达设备上限，请先添加设备配额或解绑其它机后再启用。');
  }
  updateRecord_(CONFIG.DEVICES_SHEET, row._row, {
    deviceStatus: 'approved',
    updatedAt: nowIso_(),
  });
  // Do not auto-assign primary on enable; admin 换机 if needed.
  const logId = logMerchantOp_({
    opType: 'enableDevice',
    targetUserId: userId,
    targetPhone: user.phone,
    targetDeviceId: deviceId,
    opsFeeAmount: opsFeeAmount,
    operatorPhone: operator.phone,
    operatorUserId: operator.userId,
  });
  return { logId: logId, userId: userId, deviceId: deviceId, deviceStatus: 'approved' };
}

function merchantOpDeleteAccount_(payload, opsFeeAmount, operator) {
  const userId = requireString_(payload.userId || payload.targetUserId, '缺少账号。');
  const user = findUserById_(userId);
  if (!user) {
    throw new Error('账号不存在。');
  }
  const phone = user.phone;
  const out = hardDeleteUserAccount_(userId);
  const logId = logMerchantOp_({
    opType: 'deleteAccount',
    targetUserId: userId,
    targetPhone: phone,
    opsFeeAmount: opsFeeAmount,
    detailJson: JSON.stringify(out),
    operatorPhone: operator.phone,
    operatorUserId: operator.userId,
  });
  return Object.assign({ logId: logId }, out);
}

function merchantOpSetUserStatus_(payload, status, opsFeeAmount, operator) {
  const userId = requireString_(payload.userId || payload.targetUserId, '缺少账号。');
  const user = findUserById_(userId);
  if (!user) {
    throw new Error('账号不存在。');
  }
  updateRecord_(CONFIG.USERS_SHEET, user._row, {
    userStatus: status,
    updatedAt: nowIso_(),
  });
  if (status === 'disabled') {
    readRecords_(CONFIG.SESSIONS_SHEET)
      .filter(s => String(s.userId || '') === userId && !s.revokedAt)
      .forEach(s => updateRecord_(CONFIG.SESSIONS_SHEET, s._row, { revokedAt: nowIso_() }));
  }
  const opType = status === 'active' ? 'enableAccount' : 'disableAccount';
  const logId = logMerchantOp_({
    opType: opType,
    targetUserId: userId,
    targetPhone: user.phone,
    opsFeeAmount: opsFeeAmount,
    operatorPhone: operator.phone,
    operatorUserId: operator.userId,
  });
  return { logId: logId, userId: userId, userStatus: status };
}

function merchantOpReplaceStaff_(payload, opsFeeAmount, operator) {
  const userId = requireString_(payload.userId || payload.targetUserId, '缺少账号。');
  const user = findUserById_(userId);
  if (!user) {
    throw new Error('账号不存在。');
  }
  const newPhone = normalizePhone_(payload.phone || payload.newPhone);
  if (findUserByPhone_(newPhone) && normalizePhone_(user.phone) !== newPhone) {
    throw new Error('新手机号已被占用。');
  }
  const displayName = String(payload.displayName || user.displayName || newPhone).trim();
  const patch = {
    phone: newPhone,
    displayName: displayName,
    updatedAt: nowIso_(),
  };
  if (payload.jobTitle) {
    patch.jobTitle =
      typeof normalizeJobTitle_ === 'function' ? normalizeJobTitle_(payload.jobTitle) || '员工' : String(payload.jobTitle).trim();
    if (typeof roleForJobTitle_ === 'function') {
      var nextStaffRole = roleForJobTitle_(user.role, patch.jobTitle);
      if (String(nextStaffRole || '') !== String(user.role || '')) {
        patch.role = nextStaffRole;
      }
    }
  }
  updateRecord_(CONFIG.USERS_SHEET, user._row, patch);
  if (payload.password || payload.resetPassword || payload.passwordHash) {
    const plain = payload.password ? String(payload.password) : 'Aa123456';
    const salt = String(payload.passwordSalt || '').trim() || randomSecret_();
    const hash = String(payload.passwordHash || '').trim() || hashPassword_(plain, salt);
    updateRecord_(CONFIG.USERS_SHEET, user._row, {
      passwordSalt: salt,
      passwordHash: hash,
      updatedAt: nowIso_(),
    });
    patch.passwordSalt = salt;
    patch.passwordHash = hash;
  }
  const devices = readRecords_(CONFIG.DEVICES_SHEET)
    .filter(r => String(r.userId || '') === userId)
    .sort((a, b) => Number(b._row) - Number(a._row));
  devices.forEach(d => hardDeleteDeviceByRow_(d));

  const logId = logMerchantOp_({
    opType: 'replaceStaff',
    targetUserId: userId,
    targetPhone: newPhone,
    opsFeeAmount: opsFeeAmount,
    detailJson: JSON.stringify({
      oldPhone: user.phone,
      devicesCleared: devices.length,
      jobTitle: patch.jobTitle || user.jobTitle || '',
    }),
    operatorPhone: operator.phone,
    operatorUserId: operator.userId,
  });
  return {
    logId: logId,
    userId: userId,
    phone: newPhone,
    displayName: displayName,
    jobTitle: patch.jobTitle || user.jobTitle || '',
    devicesCleared: devices.length,
    passwordSalt: patch.passwordSalt || '',
    passwordHash: patch.passwordHash || '',
  };
}

function merchantOpLookup_(payload) {
  const q = String(payload.query || payload.phone || payload.name || '').trim();
  if (!q) {
    throw new Error('请输入电话或名称。');
  }
  const users = readRecords_(CONFIG.USERS_SHEET);
  let hit =
    users.find(u => String(u.phone || '') === normalizePhoneSafe_(q)) ||
    users.find(u => String(u.displayName || '').indexOf(q) >= 0);
  if (!hit) {
    return { found: false, query: q };
  }
  const company = companyUserOf_(hit);
  const members = companyMemberUserIds_(company.id).map(id => {
    const u = findUserById_(id);
    if (!u) {
      return null;
    }
    const devices = readRecords_(CONFIG.DEVICES_SHEET)
      .filter(d => String(d.userId || '') === id)
      .map(d => ({
        deviceId: d.deviceId,
        machineNo: d.machineNo,
        machineLabel: formatMachineLabel_(d.machineNo),
        isPrimaryDevice: isTruthyFlag_(d.isPrimaryDevice),
        deviceStatus: d.deviceStatus,
        model: d.model,
      }));
    return {
      userId: u.id,
      phone: u.phone,
      displayName: u.displayName,
      role: u.role,
      jobTitle: u.jobTitle || '',
      ownerUserId: u.ownerUserId || '',
      userStatus: u.userStatus || 'active',
      maxExtraDevices: maxExtraDevicesOf_(u),
      maxExtraStaff: maxExtraStaffOf_(u),
      devices: devices,
    };
  }).filter(Boolean);
  return {
    found: true,
    companyId: company.id,
    companyPhone: company.phone,
    companyDisplayName: company.displayName,
    members: members,
  };
}

function normalizePhoneSafe_(value) {
  try {
    return normalizePhone_(value);
  } catch (e) {
    return String(value || '').trim();
  }
}

function merchantOpListSeats_(payload) {
  const seats = [];
  const labels = {};
  readRecords_(CONFIG.USERS_SHEET).forEach(function (u) {
    if (u && u.id) labels[String(u.id)] = u.displayName || u.phone || '';
  });
  readRecords_(CONFIG.DEVICES_SHEET).forEach(row => {
    if (!row || !row.userId || !String(row.deviceId || '').trim()) {
      return;
    }
    seats.push({
      userId: row.userId,
      phone: row.phone,
      displayName: labels[String(row.userId)] || row.phone || '',
      deviceId: row.deviceId || '',
      machineNo: row.machineNo || '',
      machineLabel: row.machineLabel || formatMachineLabel_(row.machineNo),
      planStatus: row.planStatus,
      expiresAt: row.expiresAt,
    });
  });
  seats.sort((a, b) => String(a.displayName).localeCompare(String(b.displayName)));
  return {
    seats: seats,
    unitAmount: Number(getAdminConfig_('BILLING_UNIT_AMOUNT', false) || '100000'),
    unitDays: Number(getAdminConfig_('BILLING_UNIT_DAYS', false) || '30'),
    opsFeeDefault: defaultMerchantOpsFee_(),
  };
}



// ===== merged from WhatsAppSend.gs =====
/**
 * 5.0：_WhatsAppTargets 镜像（Server50 写桥）。
 * 不发报、不拼文、不定时、不写现网桥。日报走 Server wa_report_settings。
 */

var WA_TARGETS_SHEET = '_WhatsAppTargets';
var WA_PROP_LEGACY_TO = 'WHATSAPP_TO';
var WA_PROP_TARGETS_BOOTSTRAPPED = 'WHATSAPP_TARGETS_BOOTSTRAPPED';

var WA_TARGET_HEADERS = [
  'shopKey',
  'displayName',
  'mainSpreadsheetId',
  'whatsappTo',
  'enabled',
  'sendDaily',
  'sendMonthly',
  'reportScope',
  'machineNo',
];

function ensureWhatsAppTargetsSheet_() {
  var ss = typeof getSpreadsheet_ === 'function' ? getSpreadsheet_() : SpreadsheetApp.getActiveSpreadsheet();
  var sh = ss.getSheetByName(WA_TARGETS_SHEET);
  if (!sh) {
    sh = ss.insertSheet(WA_TARGETS_SHEET);
  }
  var header = sh.getRange(1, 1, 1, WA_TARGET_HEADERS.length).getValues()[0];
  var needHeader = WA_TARGET_HEADERS.some(function (h, i) {
    return String(header[i] || '').trim() !== h;
  });
  if (needHeader || sh.getLastRow() < 1) {
    sh.getRange(1, 1, 1, WA_TARGET_HEADERS.length).setValues([WA_TARGET_HEADERS]);
    sh.setFrozenRows(1);
    sh.getRange(1, 1, 1, WA_TARGET_HEADERS.length).setFontWeight('bold');
  }
  try {
    sh.hideSheet();
  } catch (e) {}
  return sh;
}

function ensureWhatsAppTargetsReady_() {
  return ensureWhatsAppTargetsSheet_();
}

function listWhatsAppTargets_() {
  var sh = ensureWhatsAppTargetsSheet_();
  var values = sh.getDataRange().getValues();
  var out = [];
  for (var r = 1; r < values.length; r++) {
    var row = values[r];
    var shopKey = String(row[0] || '').trim();
    if (!shopKey) continue;
    out.push({
      shopKey: shopKey,
      displayName: String(row[1] || shopKey).trim(),
      mainSpreadsheetId: String(row[2] || '').trim(),
      whatsappTo: waNormalizeWhatsAppTo_(row[3]),
      enabled: waBoolean_(row[4]),
      sendDaily: waBoolean_(row[5]),
      sendMonthly: waBoolean_(row[6]),
      reportScope: String(row[7] || '').trim().toLowerCase(),
      machineNo: row[8] != null && String(row[8]).trim() !== '' ? Number(row[8]) : '',
    });
  }
  return out;
}

function waBoolean_(value) {
  var s = String(value == null ? '' : value).trim().toUpperCase();
  return s === 'TRUE' || s === '1' || s === 'YES';
}

function waNormalizeWhatsAppPhone_(value) {
  return waNormalizeWhatsAppTo_(value);
}

function waNormalizeWhatsAppTo_(value) {
  var raw = String(value == null ? '' : value).trim();
  if (!raw) return '';
  if (/@g\.us$/i.test(raw) || /@s\.whatsapp\.net$/i.test(raw)) return raw;
  if (/@g\.us/i.test(raw)) {
    var groupDigits = raw.replace(/\D/g, '');
    return groupDigits ? groupDigits + '@g.us' : '';
  }
  var phone = raw.replace(/\D/g, '');
  if (!phone) return '';
  if (phone.indexOf('856') === 0) return phone;
  if (phone.indexOf('020') === 0) return '856' + phone.substring(1);
  if (phone.indexOf('20') === 0 && phone.length >= 10) return '856' + phone;
  if (phone.length === 8) return '85620' + phone;
  return phone;
}

function migrateLegacyWhatsAppTo_() {
  var legacy = String(PropertiesService.getScriptProperties().getProperty(WA_PROP_LEGACY_TO) || '').trim();
  if (!legacy) return;
  var sh = ensureWhatsAppTargetsSheet_();
  var values = sh.getDataRange().getValues();
  for (var r = 1; r < values.length; r++) {
    if (String(values[r][0] || '') === 'default') {
      if (!String(values[r][3] || '').trim()) {
        sh.getRange(r + 1, 4).setValue(legacy);
      }
      return;
    }
  }
  var bookId = '';
  try {
    bookId = (typeof getSpreadsheet_ === 'function' ? getSpreadsheet_() : SpreadsheetApp.getActiveSpreadsheet()).getId();
  } catch (e) {}
  sh.appendRow(['default', 'Default shop', bookId, legacy, 'TRUE', 'TRUE', 'TRUE']);
}

/** Sync _WhatsAppTargets from THIS book Users only. Never open 4.0 / 2.0. */
function syncWhatsAppTargetsFromMain_() {
  var ss = typeof getSpreadsheet_ === 'function' ? getSpreadsheet_() : SpreadsheetApp.getActiveSpreadsheet();
  var bookId = ss.getId();
  var sh = ensureWhatsAppTargetsSheet_();
  var usersSheet = ss.getSheetByName('Users');
  if (!usersSheet || usersSheet.getLastRow() < 2) {
    return { source: 0, added: 0, updated: 0, total: Math.max(0, sh.getLastRow() - 1) };
  }
  var values = usersSheet.getDataRange().getValues();
  var headers = (values[0] || []).map(function (h) { return String(h || '').trim(); });
  var iId = headers.indexOf('id');
  var iPhone = headers.indexOf('phone');
  var iName = headers.indexOf('displayName');
  var iStatus = headers.indexOf('userStatus');
  var existing = {};
  if (sh.getLastRow() >= 2) {
    var keys = sh.getRange(2, 1, sh.getLastRow() - 1, 1).getValues();
    for (var k = 0; k < keys.length; k++) {
      var key = String(keys[k][0] || '').trim();
      if (key) existing[key] = k + 2;
    }
  }
  var added = 0;
  for (var r = 1; r < values.length; r++) {
    var id = iId >= 0 ? String(values[r][iId] || '').trim() : '';
    var phone = waNormalizeWhatsAppTo_(iPhone >= 0 ? values[r][iPhone] : '');
    var status = iStatus >= 0 ? String(values[r][iStatus] || '').trim().toLowerCase() : 'active';
    if (!id || !phone || (status && status !== 'active')) continue;
    if (existing[id]) continue;
    var name = iName >= 0 ? String(values[r][iName] || '').trim() : phone;
    sh.appendRow([id, name || phone, bookId, phone, 'FALSE', 'TRUE', 'TRUE', '', '']);
    added += 1;
    existing[id] = sh.getLastRow();
  }
  PropertiesService.getScriptProperties().setProperty(WA_PROP_TARGETS_BOOTSTRAPPED, 'true');
  return { source: values.length - 1, added: added, updated: 0, total: Math.max(0, sh.getLastRow() - 1) };
}

function upsertWhatsAppTargetForMerchant_(opts) {
  return { ok: true, skipped: true, reason: 'wa_targets live in PG', shopKey: String((opts && opts.shopKey) || '') };
}

function upsertWhatsAppTargetForMerchantLegacy_(opts) {
  var sh = ensureWhatsAppTargetsSheet_();
  var shopKey = String((opts && opts.shopKey) || '').trim();
  if (!shopKey) throw new Error('WhatsApp target missing shopKey');
  var displayName = String((opts && opts.displayName) || '').trim() || shopKey;
  var whatsappTo = waNormalizeWhatsAppTo_((opts && opts.whatsappTo) || '');
  var enabled = opts && (opts.enabled === true || opts.enabled === 'TRUE' || opts.enabled === 'true');
  var bookId = '';
  try {
    bookId = (typeof getSpreadsheet_ === 'function' ? getSpreadsheet_() : SpreadsheetApp.getActiveSpreadsheet()).getId();
  } catch (e) {}

  var last = sh.getLastRow();
  if (last >= 2) {
    var keys = sh.getRange(2, 1, last - 1, 1).getValues();
    for (var i = 0; i < keys.length; i++) {
      if (String(keys[i][0] || '').trim() === shopKey) {
        var row = i + 2;
        sh.getRange(row, 2).setValue(displayName);
        if (bookId) sh.getRange(row, 3).setValue(bookId);
        if (whatsappTo) sh.getRange(row, 4).setValue(whatsappTo);
        sh.getRange(row, 5).setValue(enabled ? 'TRUE' : 'FALSE');
        sh.getRange(row, 6).setValue('TRUE');
        sh.getRange(row, 7).setValue('TRUE');
        return { ok: true, updated: true, shopKey: shopKey, enabled: enabled };
      }
    }
  }
  sh.appendRow([
    shopKey,
    displayName,
    bookId,
    whatsappTo,
    enabled ? 'TRUE' : 'FALSE',
    'TRUE',
    'TRUE',
  ]);
  return { ok: true, added: true, shopKey: shopKey, enabled: enabled };
}

function removeWhatsAppTriggers_() {
  ScriptApp.getProjectTriggers()
    .filter(function (t) {
      var fn = t.getHandlerFunction();
      return (
        fn === 'jobDailyWhatsAppMidnight' ||
        fn === 'jobMonthlyWhatsAppMidnight' ||
        fn === 'jobDailyWhatsAppNoon' ||
        fn === 'jobMonthlyWhatsAppNoon' ||
        fn === 'onOpenWhatsAppMenu' ||
        fn === 'triggerServerTodayDailyReport' ||
        fn === 'sendDailyWhatsAppNow'
      );
    })
    .forEach(function (t) {
      ScriptApp.deleteTrigger(t);
    });
}

function removeWhatsAppTriggers() {
  removeWhatsAppTriggers_();
}

function onOpenWhatsAppMenu() {}

function setupWhatsAppSend() {
  removeWhatsAppTriggers_();
  return { ok: true, note: '5.0: wa_targets in PG; reports via Server' };
}

function triggerServerTodayDailyReport() {
  throw new Error('01006');
}

function triggerServerCurrentMonthReport() {
  throw new Error('01006');
}

function sendDailyWhatsAppNow() {
  throw new Error('01006');
}

function sendMonthlyWhatsAppNow() {
  throw new Error('01006');
}


// ===== merged from AddMerchant.gs (Users write only) =====
const ADD_MERCHANT_PASSWORD_COLUMN = 'password';

function syncUsersPlainPasswords() {
  return withScriptLock_(() => {
    ensureUsersPasswordColumn_();
    const sheet = getSpreadsheet_().getSheetByName(CONFIG.USERS_SHEET);
    if (!sheet || sheet.getLastRow() < 2) {
      SpreadsheetApp.getUi().alert('Users 表为空。');
      return { ok: true, synced: 0 };
    }

    const records = readRecords_(CONFIG.USERS_SHEET);
    let synced = 0;
    const errors = [];

    records.forEach(row => {
      const plain = String(row[ADD_MERCHANT_PASSWORD_COLUMN] || '').trim();
      if (!plain) {
        return;
      }

      try {
        if (plain.length < 6) {
          throw new Error(`第 ${row._row} 行密码至少 6 位`);
        }
        const phone = normalizePhone_(row.phone);
        const displayName = String(row.displayName || '').trim() || phone;
        const salt = randomSecret_();
        const now = nowIso_();
        const patch = {
          phone,
          displayName,
          passwordSalt: salt,
          passwordHash: hashPassword_(plain, salt),
          updatedAt: now,
          [ADD_MERCHANT_PASSWORD_COLUMN]: '',
        };

        if (!row.id) {
          patch.id = Utilities.getUuid();
        }
        if (!row.role) {
          patch.role = 'staff';
        }
        if (!row.userStatus) {
          patch.userStatus = 'active';
        }
        if (!row.createdAt) {
          patch.createdAt = now;
        }
        // 未填前缀则按号码套默认：特权号全部，其他 d；已填则保留
        if (
          row.allowedMenuPrefixes === undefined ||
          row.allowedMenuPrefixes === null ||
          String(row.allowedMenuPrefixes).trim() === ''
        ) {
          patch.allowedMenuPrefixes = resolveAllowedMenuPrefixes_(phone, '');
        }

        const other = findUserByPhone_(phone);
        if (other && other._row !== row._row) {
          throw new Error(`手机号重复：${phone}`);
        }

        updateRecord_(CONFIG.USERS_SHEET, row._row, patch);
        synced += 1;
        if (patch.id && typeof onMerchantUserCreatedForBilling_ === 'function') {
          try {
            onMerchantUserCreatedForBilling_({
              id: patch.id || row.id,
              phone,
              displayName,
              role: patch.role || row.role || 'staff',
            });
          } catch (billingError) {
            // ignore until Billing.gs is present
          }
        }
      } catch (error) {
        errors.push(String(error.message || error));
      }
    });

    const ui = SpreadsheetApp.getUi();
    if (errors.length) {
      ui.alert(`已同步 ${synced} 行；失败：\n${errors.join('\n')}`);
    } else if (synced === 0) {
      ui.alert('没有需要同步的行（请在 password 列填写明文密码）。');
    } else {
      ui.alert(`已同步 ${synced} 个账号（password 列已清空）。`);
    }

    return { ok: errors.length === 0, synced, errors };
  });
}

function writeStaffUserRow_(opts) {
  ensureUsersPasswordColumn_();
  const phone = opts.phone;
  const displayName = String(opts.displayName || '').trim() || phone;
  const salt = String(opts.passwordSalt || '').trim() || randomSecret_();
  const now = nowIso_();
  const id = String(opts.id || '').trim() || Utilities.getUuid();
  const passwordHash = String(opts.passwordHash || '').trim() || hashPassword_(opts.password, salt);
  appendRecord_(CONFIG.USERS_SHEET, {
    id,
    phone,
    displayName,
    role: opts.role || 'staff',
    passwordSalt: salt,
    passwordHash: passwordHash,
    userStatus: 'active',
    allowedMenuPrefixes: resolveAllowedMenuPrefixes_(phone, opts.allowedMenuPrefixes),
    posMode: typeof normalizePosMode_ === 'function'
      ? normalizePosMode_(opts.posMode)
      : String(opts.posMode || 'retail').trim().toLowerCase() === 'restaurant'
        ? 'restaurant'
        : 'retail',
    createdAt: now,
    updatedAt: now,
    maxExtraDevices: opts.maxExtraDevices != null ? Number(opts.maxExtraDevices) || 1 : 1,
    [ADD_MERCHANT_PASSWORD_COLUMN]: '',
  });
  return { id, phone, displayName, passwordSalt: salt, passwordHash: passwordHash };
}

/** 确保 Users 表有暂存明文用的 password 列（同步后清空） */
function ensureUsersPasswordColumn_() {
  const spreadsheet = getSpreadsheet_();
  const sheet = ensureSheet_(spreadsheet, CONFIG.USERS_SHEET, USERS_HEADERS);
  const headers = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
  if (!headers.includes(ADD_MERCHANT_PASSWORD_COLUMN)) {
    sheet.getRange(1, sheet.getLastColumn() + 1).setValue(ADD_MERCHANT_PASSWORD_COLUMN);
  }
}
