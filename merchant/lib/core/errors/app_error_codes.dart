/// Lukice POS user-facing error codes (5 digits). UI shows only the code;
/// meanings live here and on Settings → Error codes.
class AppErrorCode {
  final String code;
  final String meaning;
  final String category;

  const AppErrorCode(this.code, this.meaning, {required this.category});
}

abstract final class AppErrors {
  // —— General ——
  static const unknown = AppErrorCode('00001', 'Unknown error', category: 'General');
  static const printerNotFound = AppErrorCode('00002', 'Printer not found', category: 'Printer');
  static const notSignedIn = AppErrorCode('00003', 'Please sign in', category: 'General');
  static const apiNotConfigured = AppErrorCode('00004', 'Server URL is not configured', category: 'General');
  static const networkOrServer = AppErrorCode('00005', 'Network or server request failed', category: 'General');
  static const unsupportedAction = AppErrorCode('00006', 'Unsupported action', category: 'General');

  // —— Auth / device ——
  static const badPhoneOrPassword = AppErrorCode('00101', 'Wrong phone or password', category: 'Sign-in');
  static const accountMissingOrDisabled = AppErrorCode('00102', 'Account missing or disabled', category: 'Sign-in');
  static const deviceRequestMissing = AppErrorCode('00103', 'Device request not found. Sign in again', category: 'Sign-in');
  static const userDisabled = AppErrorCode('00104', 'User is disabled', category: 'Sign-in');
  static const sessionExpired = AppErrorCode('00105', 'Session expired. Sign in again', category: 'Sign-in');
  static const deviceMismatch = AppErrorCode('00106', 'Device mismatch', category: 'Sign-in');
  static const userMissingOrDisabled = AppErrorCode('00107', 'User missing or disabled', category: 'Sign-in');
  static const deviceRevoked = AppErrorCode('00108', 'Device authorization revoked', category: 'Sign-in');
  static const passwordTooShort = AppErrorCode('00109', 'Password must be at least 6 characters', category: 'Sign-in');
  static const currentPasswordWrong = AppErrorCode('00110', 'Current password is incorrect', category: 'Sign-in');
  static const accountUnavailable = AppErrorCode('00111', 'Account unavailable', category: 'Sign-in');
  static const noPendingRegistration = AppErrorCode('00112', 'No pending device registration', category: 'Sign-in');
  static const deviceInfoChanged = AppErrorCode('00113', 'Device info changed. Request binding again', category: 'Sign-in');
  static const adminSessionExpired = AppErrorCode('00114', 'Admin session expired', category: 'Sign-in');
  static const adminUnavailable = AppErrorCode('00115', 'Admin account unavailable', category: 'Sign-in');
  static const phoneFormatInvalid = AppErrorCode('00116', 'Invalid phone or account format', category: 'Sign-in');
  /// Legacy code; same rule as 00109 (password ≥ 6).
  static const passwordMin4 = AppErrorCode('00117', 'Password must be at least 6 characters', category: 'Sign-in');
  static const roleInvalid = AppErrorCode('00118', 'Role must be staff or admin', category: 'Users');
  static const superAdminNotReady = AppErrorCode('00119', 'Super admin is not initialized', category: 'Sign-in');
  static const offlineDaysInvalid = AppErrorCode('00120', 'Invalid offline auth days setting', category: 'Sign-in');
  static const loginTemporarilyLocked = AppErrorCode(
    '00121',
    'Too many sign-in attempts. Try again in about 15 minutes',
    category: 'Sign-in',
  );
  static const tooManyRequests = AppErrorCode(
    '00122',
    'Too many requests. Try again later',
    category: 'Sign-in',
  );
  static const deviceAuthLocked = AppErrorCode(
    '00123',
    'Device locked on Google (often wrong password on a new device). After unlock request, set _DeviceAuthLocks.unlockMarker to ***. Unlock clears the lock only; it does not change the password',
    category: 'Sign-in',
  );
  static const localCredentialsMismatch = AppErrorCode(
    '00124',
    'Does not match credentials saved on this device (local check only; not a Google device lock). Use the original account/password, or clear app data and sign in as a new device',
    category: 'Sign-in',
  );
  static const deviceUnlockRequested = AppErrorCode(
    '00125',
    'Unlock requested. Admin: set _DeviceAuthLocks.unlockMarker to ***, then tap Check unlock status',
    category: 'Sign-in',
  );
  static const deviceStillLocked = AppErrorCode(
    '00126',
    'Device still locked. Confirm unlockMarker is ***',
    category: 'Sign-in',
  );
  static const nonP9DeviceLocked = AppErrorCode(
    '00127',
    'Non-allowlist device locked after too many failed sign-ins. Request unlock; Sign-in stays hidden until then',
    category: 'Sign-in',
  );

  // —— Billing / subscription ——
  static const subscriptionExpired = AppErrorCode(
    '01001',
    'Subscription expired. Please contact admin WhatsApp',
    category: 'Billing',
  );
  static const billingOperatorRequired = AppErrorCode(
    '01003',
    'This account cannot manage billing',
    category: 'Billing',
  );
  static const rechargeAmountInvalid = AppErrorCode(
    '01004',
    'Invalid recharge amount',
    category: 'Billing',
  );
  static const billingClockTamper = AppErrorCode(
    '01005',
    'Device clock invalid. Set the correct date/time, then sign in online',
    category: 'Billing',
  );

  // —— Printer ——
  static const noPrinterSelected = AppErrorCode('00201', 'No printer selected', category: 'Printer');
  static const builtInCheckFailed = AppErrorCode('00202', 'Could not check built-in printer', category: 'Printer');
  static const builtInPrintFailed = AppErrorCode('00203', 'Built-in print failed', category: 'Printer');
  static const builtInJobRejected = AppErrorCode('00204', 'Built-in printer did not accept the job', category: 'Printer');
  static const builtInUnsupported = AppErrorCode('00205', 'This device does not support built-in printing', category: 'Printer');
  static const bluetoothPermission = AppErrorCode('00206', 'Bluetooth permission is required to search for printers', category: 'Printer');
  static const networkPrintFailed = AppErrorCode('00207', 'Network print failed', category: 'Printer');
  static const printerConnectFailed = AppErrorCode('00208', 'Printer connection failed', category: 'Printer');
  static const printerScanFailed = AppErrorCode('00209', 'Printer scan failed', category: 'Printer');
  static const printerTestFailed = AppErrorCode('00210', 'Test print failed', category: 'Printer');
  static const printerUnavailable = AppErrorCode('00211', 'Default printer unavailable. Choose one in Settings', category: 'Printer');
  static const refundPrintFailed = AppErrorCode('00212', 'Refund saved but print failed', category: 'Printer');

  // —— Sales / POS ——
  static const amountLessThanTotal = AppErrorCode('00301', 'Amount received cannot be less than the total due', category: 'Sales');
  static const refundReasonRequired = AppErrorCode('00302', 'Enter a refund reason', category: 'Sales');
  static const originalSaleMissing = AppErrorCode('00303', 'Original sale not found', category: 'Sales');
  static const saleDataMissing = AppErrorCode('00304', 'Sale data missing', category: 'Sales');
  static const saleUserDeviceMismatch = AppErrorCode('00305', 'Sale does not match current user or device', category: 'Sales');
  static const refundOriginalMissing = AppErrorCode('00306', 'Server cannot find the original sale; refund upload deferred', category: 'Sales');
  static const refundAlreadyExists = AppErrorCode('00307', 'A refund already exists for this order', category: 'Sales');
  static const saleNoItems = AppErrorCode('00308', 'Sale has no line items', category: 'Sales');
  static const saleItemsTotalInvalid = AppErrorCode('00309', 'Line items total is incorrect', category: 'Sales');
  static const discountTypeInvalid = AppErrorCode('00310', 'Invalid discount type', category: 'Sales');
  static const percentDiscountOver100 = AppErrorCode('00311', 'Percent discount cannot exceed 100%', category: 'Sales');
  static const vipDiscountMismatch = AppErrorCode('00312', 'VIP discount percent does not match server', category: 'Sales');
  static const payableGreaterThanSubtotal = AppErrorCode('00313', 'Payable cannot exceed subtotal', category: 'Sales');
  static const saleAmountCheckFailed = AppErrorCode('00314', 'Order amount validation failed', category: 'Sales');
  static const saleValidationFailed = AppErrorCode('00315', 'Sale validation failed', category: 'Sales');
  static const dailyUploadLimit = AppErrorCode('00316', 'Daily upload limit reached; will retry later', category: 'Sync');

  // —— Menu ——
  static const menuSelectionBadFormat = AppErrorCode('00401', 'Invalid menu group selection format', category: 'Menu');
  static const menuSelectionForbidden = AppErrorCode('00402', 'Selection includes forbidden or missing menu groups', category: 'Menu');
  static const menuLegacyFormat = AppErrorCode('00403', 'Menu sheet is legacy format; re-import required', category: 'Menu');
  static const menuGroupLettersExhausted = AppErrorCode('00404', 'Menu group letters exhausted', category: 'Menu');
  static const productCodeInvalid = AppErrorCode('00405', 'Invalid product code', category: 'Menu');
  static const menuSelectionUploadFailed = AppErrorCode('00406', 'Menu selection saved locally but upload failed', category: 'Menu');
  static const localMenuMissing = AppErrorCode('00407', 'Local menu missing. Sync the menu first', category: 'Menu');
  static const customPriceInvalid = AppErrorCode('00408', 'Custom price must be a valid number ≥ 0', category: 'Menu');
  static const productNotFound = AppErrorCode('00409', 'Product not found. Sync the menu first', category: 'Menu');
  static const menuScriptBusy = AppErrorCode(
    '00410',
    'Menu sync busy (another update running). Retry in a few seconds',
    category: 'Menu',
  );

  // —— Sync / report ——
  static const syncFailed = AppErrorCode('00501', 'Sync failed', category: 'Sync');
  static const reportFailed = AppErrorCode('00502', 'Report failed to load', category: 'Reports');

  // —— VIP ——
  static const vipCodeRequired = AppErrorCode('00601', 'Enter a VIP number', category: 'VIP');
  static const vipDiscountInvalid = AppErrorCode('00602', 'Invalid VIP discount percentage', category: 'VIP');
  static const vipDisabled = AppErrorCode('00603', 'VIP account is disabled', category: 'VIP');
  static const vipNotFound = AppErrorCode('00604', 'VIP not found', category: 'VIP');
  static const vipStatusInvalid = AppErrorCode('00605', 'Invalid VIP status', category: 'VIP');
  static const vipDiscountOver100 = AppErrorCode('00606', 'VIP discount cannot exceed 100%', category: 'VIP');

  // —— Expense ——
  static const expenseTypeRequired = AppErrorCode('00701', 'Enter an expense type', category: 'Expenses');
  static const expenseAmountInvalid = AppErrorCode('00702', 'Expense amount must be greater than 0', category: 'Expenses');
  static const expenseDataMissing = AppErrorCode('00703', 'Expense data missing', category: 'Expenses');
  static const expenseUserDeviceMismatch = AppErrorCode('00704', 'Expense does not match current user or device', category: 'Expenses');
  static const expenseDateInvalid = AppErrorCode('00705', 'Invalid expense date', category: 'Expenses');

  // —— Users / devices ——
  static const phoneAlreadyExists = AppErrorCode('00801', 'Phone number already exists', category: 'Users');
  static const userStatusInvalid = AppErrorCode('00802', 'Invalid user status', category: 'Users');
  static const cannotDisableSelfOrSuper = AppErrorCode('00803', 'Cannot disable current account or super admin', category: 'Users');
  static const userNotFound = AppErrorCode('00804', 'User not found', category: 'Users');
  static const onlySuperAdminCanEditAdmin = AppErrorCode('00805', 'Only super admin can change admin status', category: 'Users');
  static const noManagePermission = AppErrorCode('00806', 'No management permission', category: 'Users');
  static const deviceNotFound = AppErrorCode('00807', 'Device not found', category: 'Users');
  static const deviceInfoMissing = AppErrorCode('00808', 'Device info missing', category: 'Users');

  // —— App update ——
  static const updateMissingDownloadUrl = AppErrorCode('00901', 'Update download URL missing', category: 'Updates');
  static const updateDownloadHttpFailed = AppErrorCode('00902', 'Update download failed', category: 'Updates');
  static const updateDownloadHtml = AppErrorCode('00903', 'Update download returned a web page, not a package', category: 'Updates');
  static const updateApkTooSmall = AppErrorCode('00904', 'Download too small to be a valid package', category: 'Updates');
  static const updateShaMismatch = AppErrorCode('00905', 'Package checksum mismatch', category: 'Updates');
  static const updateDownloadTimeout = AppErrorCode('00906', 'Update download timed out', category: 'Updates');
  static const updateAndroidOnly = AppErrorCode('00907', 'Automatic install is not supported on this platform yet', category: 'Updates');
  static const updateInstallPermission = AppErrorCode('00908', 'Allow installing unknown apps', category: 'Updates');
  static const updateInstallFailed = AppErrorCode('00909', 'Could not start the installer', category: 'Updates');
  static const updatePluginMissing = AppErrorCode('00910', 'This build cannot install updates', category: 'Updates');
  static const updateCheckFailed = AppErrorCode('00911', 'Update check failed', category: 'Updates');
  static const operationFailed = AppErrorCode('00912', 'Operation failed', category: 'General');
  static const invalidInput = AppErrorCode('00913', 'Invalid input', category: 'General');
  static const updateLinuxInstallFailed = AppErrorCode('00914', 'Could not install the Linux update', category: 'Updates');

  static final List<AppErrorCode> all = List.unmodifiable([
    unknown,
    printerNotFound,
    notSignedIn,
    apiNotConfigured,
    networkOrServer,
    unsupportedAction,
    badPhoneOrPassword,
    accountMissingOrDisabled,
    deviceRequestMissing,
    userDisabled,
    sessionExpired,
    deviceMismatch,
    userMissingOrDisabled,
    deviceRevoked,
    passwordTooShort,
    currentPasswordWrong,
    accountUnavailable,
    noPendingRegistration,
    deviceInfoChanged,
    adminSessionExpired,
    adminUnavailable,
    phoneFormatInvalid,
    passwordMin4,
    roleInvalid,
    superAdminNotReady,
    offlineDaysInvalid,
    loginTemporarilyLocked,
    tooManyRequests,
    deviceAuthLocked,
    localCredentialsMismatch,
    deviceUnlockRequested,
    deviceStillLocked,
    nonP9DeviceLocked,
    subscriptionExpired,
    billingOperatorRequired,
    rechargeAmountInvalid,
    billingClockTamper,
    noPrinterSelected,
    builtInCheckFailed,
    builtInPrintFailed,
    builtInJobRejected,
    builtInUnsupported,
    bluetoothPermission,
    networkPrintFailed,
    printerConnectFailed,
    printerScanFailed,
    printerTestFailed,
    printerUnavailable,
    refundPrintFailed,
    amountLessThanTotal,
    refundReasonRequired,
    originalSaleMissing,
    saleDataMissing,
    saleUserDeviceMismatch,
    refundOriginalMissing,
    refundAlreadyExists,
    saleNoItems,
    saleItemsTotalInvalid,
    discountTypeInvalid,
    percentDiscountOver100,
    vipDiscountMismatch,
    payableGreaterThanSubtotal,
    saleAmountCheckFailed,
    saleValidationFailed,
    dailyUploadLimit,
    menuSelectionBadFormat,
    menuSelectionForbidden,
    menuLegacyFormat,
    menuGroupLettersExhausted,
    productCodeInvalid,
    menuSelectionUploadFailed,
    localMenuMissing,
    customPriceInvalid,
    productNotFound,
    menuScriptBusy,
    syncFailed,
    reportFailed,
    vipCodeRequired,
    vipDiscountInvalid,
    vipDisabled,
    vipNotFound,
    vipStatusInvalid,
    vipDiscountOver100,
    expenseTypeRequired,
    expenseAmountInvalid,
    expenseDataMissing,
    expenseUserDeviceMismatch,
    expenseDateInvalid,
    phoneAlreadyExists,
    userStatusInvalid,
    cannotDisableSelfOrSuper,
    userNotFound,
    onlySuperAdminCanEditAdmin,
    noManagePermission,
    deviceNotFound,
    deviceInfoMissing,
    updateMissingDownloadUrl,
    updateDownloadHttpFailed,
    updateDownloadHtml,
    updateApkTooSmall,
    updateShaMismatch,
    updateDownloadTimeout,
    updateAndroidOnly,
    updateInstallPermission,
    updateInstallFailed,
    updatePluginMissing,
    updateCheckFailed,
    operationFailed,
    invalidInput,
    updateLinuxInstallFailed,
  ]);

  static final Map<String, AppErrorCode> _byCode = {
    for (final e in all) e.code: e,
  };

  static final Map<String, String> _legacyToCode = {
    // Apps Script (Chinese)
    '不支持的操作。': unsupportedAction.code,
    '手机号或密码错误。': badPhoneOrPassword.code,
    '账号不存在或已停用。': accountMissingOrDisabled.code,
    '找不到此设备申请，请重新登录。': deviceRequestMissing.code,
    '用户已停用。': userDisabled.code,
    '登录已过期，请重新登录。': sessionExpired.code,
    '登录设备不匹配。': deviceMismatch.code,
    '用户不存在或已停用。': userMissingOrDisabled.code,
    '设备授权已撤销。': deviceRevoked.code,
    '新密码至少需要 6 位。': passwordTooShort.code,
    '当前密码不正确。': currentPasswordWrong.code,
    '账号不可用。': accountUnavailable.code,
    '该手机号已经存在。': phoneAlreadyExists.code,
    '用户状态无效。': userStatusInvalid.code,
    '不能停用当前账号或超级管理员。': cannotDisableSelfOrSuper.code,
    '用户不存在。': userNotFound.code,
    '只有超级管理员可以修改管理员状态。': onlySuperAdminCanEditAdmin.code,
    '菜单大类选择格式不正确。': menuSelectionBadFormat.code,
    '选择中包含无权限、不存在或已停用的菜单大类。': menuSelectionForbidden.code,
    '缺少销售数据。': saleDataMissing.code,
    '销售记录与当前用户或设备不匹配。': saleUserDeviceMismatch.code,
    '服务器找不到原销售记录，暂时不能上传退款。': refundOriginalMissing.code,
    '原订单已经存在退款记录。': refundAlreadyExists.code,
    '销售记录没有产品明细。': saleNoItems.code,
    '产品明细合计不正确。': saleItemsTotalInvalid.code,
    '折扣方式无效。': discountTypeInvalid.code,
    '百分比折扣不能超过 100%。': percentDiscountOver100.code,
    'VIP 折扣百分比与服务器记录不一致。': vipDiscountMismatch.code,
    '最终应付金额不能大于小计。': payableGreaterThanSubtotal.code,
    '订单金额校验失败。': saleAmountCheckFailed.code,
    '缺少支出数据。': expenseDataMissing.code,
    '支出记录与当前用户或设备不匹配。': expenseUserDeviceMismatch.code,
    '支出日期格式无效。': expenseDateInvalid.code,
    '菜单大类字母已用尽（最多 26 个）。': menuGroupLettersExhausted.code,
    '产品编号无效。': productCodeInvalid.code,
    '管理员登录已过期。': adminSessionExpired.code,
    '管理员账号不可用。': adminUnavailable.code,
    '密码至少 4 位。': passwordTooShort.code,
    '密码至少需要 6 位。': passwordTooShort.code,
    '密码至少 6 位。': passwordTooShort.code,
    'role 只能是 staff 或 admin。': roleInvalid.code,
    '超级管理员尚未初始化。': superAdminNotReady.code,
    'VIP 账号已停用。': vipDisabled.code,
    'VIP 折扣百分比不能超过 100%。': vipDiscountOver100.code,
    'VIP 不存在。': vipNotFound.code,
    'VIP 状态无效。': vipStatusInvalid.code,
    '没有管理权限。': noManagePermission.code,
    '设备不存在。': deviceNotFound.code,
    '缺少设备信息。': deviceInfoMissing.code,
    '手机号或账号格式不正确。': phoneFormatInvalid.code,
    // Client English
    'Please sign in.': notSignedIn.code,
    'Google Apps Script URL is not configured.': apiNotConfigured.code,
    'No printer selected.': noPrinterSelected.code,
    'Could not check built-in printer.': builtInCheckFailed.code,
    'Built-in print failed.': builtInPrintFailed.code,
    'Built-in printer did not accept the job.': builtInJobRejected.code,
    'This device does not support built-in printing.': builtInUnsupported.code,
    'Bluetooth permission is required to search for printers.': bluetoothPermission.code,
    'Enter a VIP number.': vipCodeRequired.code,
    'VIP number is required.': vipCodeRequired.code,
    'Invalid VIP discount percentage.': vipDiscountInvalid.code,
    'VIP account is disabled.': vipDisabled.code,
    'Enter an expense type.': expenseTypeRequired.code,
    'Expense amount must be greater than 0.': expenseAmountInvalid.code,
    'Amount received cannot be less than the total due.': amountLessThanTotal.code,
    'Enter a refund reason.': refundReasonRequired.code,
    'Original sale not found.': originalSaleMissing.code,
    'Local menu missing. Sync the menu first.': localMenuMissing.code,
    'Custom price must be a valid number ≥ 0.': customPriceInvalid.code,
    'Product not found. Sync the menu first.': productNotFound.code,
    'No pending device registration.': noPendingRegistration.code,
    'Device info changed. Sign in again and request binding.': deviceInfoChanged.code,
    'Device info changed. Request binding again.': deviceInfoChanged.code,
    'New password must be at least 6 characters.': passwordTooShort.code,
    '连接失败。': printerConnectFailed.code,
    '打印失败。': printerTestFailed.code,
    'Update failed': operationFailed.code,
    'Approval failed': operationFailed.code,
    'Default printer is unavailable. Choose one in Settings.': printerUnavailable.code,
    'Enter a valid discount percentage.': invalidInput.code,
    '检查失败': updateCheckFailed.code,
  };

  static bool isCode(String? value) {
    if (value == null) return false;
    return RegExp(r'^\d{5}$').hasMatch(value.trim());
  }

  /// Cloud token invalid / expired (validateSession 00105 or upload 00114).
  static bool isSessionExpiredCode(Object? error) {
    final code = normalize(error);
    return code == sessionExpired.code || code == adminSessionExpired.code;
  }

  static String codeOf(AppErrorCode error) => error.code;

  static String? meaningOf(String code) => _byCode[normalize(code)]?.meaning;

  static AppErrorCode? byCode(String code) => _byCode[normalize(code)];

  /// User-facing failure text: `Warning 00002`.
  static String warningOf(AppErrorCode error) => 'Warning ${error.code}';

  static String warningFrom(Object? error) => 'Warning ${normalize(error)}';

  /// Normalize any failure string / exception into a 5-digit code only.
  static String normalize(Object? error) {
    if (error == null) return unknown.code;
    if (error is AppErrorCode) return error.code;

    var raw = error is String ? error.trim() : error.toString().trim();
    if (raw.startsWith('Bad state: ')) {
      raw = raw.substring('Bad state: '.length).trim();
    }
    if (raw.startsWith('Exception: ')) {
      raw = raw.substring('Exception: '.length).trim();
    }
    final warningMatch = RegExp(r'^(?:Warning|WARNING)\s+(\d{5})$', caseSensitive: false).firstMatch(raw);
    if (warningMatch != null) {
      return warningMatch.group(1)!;
    }
    if (isCode(raw)) return raw;

    final exact = _legacyToCode[raw];
    if (exact != null) return exact;

    if (raw.contains('网络打印失败') || raw.contains('Network print failed')) {
      return networkPrintFailed.code;
    }
    if (        raw.contains('ThermalPrinter') ||
        raw.contains('IThermalPrinter') ||
        raw.contains('Built-in print') ||
        raw.contains('built-in print')) {
      return builtInPrintFailed.code;
    }
    if (raw.startsWith('Selection saved locally but not uploaded')) {
      return menuSelectionUploadFailed.code;
    }
    if (raw.contains('Menu 表仍是旧版') || raw.contains('旧版 GROUP')) {
      return menuLegacyFormat.code;
    }
    if (raw.contains('00410') ||
        raw.contains('ໝົດເວລາ') ||
        (raw.toLowerCase().contains('lock') && raw.toLowerCase().contains('timeout'))) {
      return menuScriptBusy.code;
    }
    if (raw.contains('OFFLINE_AUTH_DAYS')) return offlineDaysInvalid.code;
    if (raw.contains('TimeoutException') ||
        raw.contains('SocketException') ||
        raw.contains('HandshakeException') ||
        raw.contains('ClientException') ||
        raw.contains('Server request failed') ||
        raw.contains('Invalid server') ||
        raw.contains('Cannot reach the server')) {
      return networkOrServer.code;
    }

    return unknown.code;
  }
}
