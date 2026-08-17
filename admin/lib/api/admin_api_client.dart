import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Thrown for non-2xx responses or transport errors from the 5.0 server.
class AdminApiException implements Exception {
  AdminApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'AdminApiException($statusCode): $message';
}

/// Identity returned by the server on login. Independent from merchant POS.
class AdminIdentity {
  AdminIdentity({
    required this.userId,
    required this.phone,
    required this.displayName,
    required this.role,
    required this.isSuper,
    required this.permissions,
    required this.testMode,
  });

  factory AdminIdentity.fromJson(Map<String, dynamic> json) {
    return AdminIdentity(
      userId: json['userId'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      role: json['role'] as String? ?? 'admin',
      isSuper: json['isSuper'] as bool? ?? false,
      permissions: (json['permissions'] as List?)?.whereType<String>().toList() ?? const [],
      testMode: json['testMode'] as bool? ?? false,
    );
  }

  final String userId;
  final String phone;
  final String displayName;
  final String role;
  final bool isSuper;
  final List<String> permissions;
  final bool testMode;
}

class WaStatusInfo {
  WaStatusInfo({
    required this.enabled,
    required this.gatewayConfigured,
    required this.waReady,
    required this.hasQr,
    required this.bridgeOk,
    required this.senderLabel,
    required this.senderPhone,
    this.senderSource = 'super',
    this.lastError,
    this.reportScheduler,
    this.reportTimeZone,
    this.remindDaily = false,
    this.remindMonthly = false,
    this.operatorWaLinked = false,
    this.canLinkOwnWa = false,
    this.shareLiveBridge = false,
  });

  factory WaStatusInfo.fromJson(Map<String, dynamic> json) {
    final sender = (json['sender'] as Map?)?.cast<String, dynamic>() ?? const {};
    return WaStatusInfo(
      enabled: json['sendEnabled'] == true || json['enabled'] == true,
      gatewayConfigured: json['gatewayConfigured'] == true,
      waReady: json['waReady'] == true,
      hasQr: json['hasQr'] == true,
      bridgeOk: json['bridgeOk'] != false,
      senderLabel: '${sender['label'] ?? '超管'}',
      senderPhone: '${sender['phone'] ?? ''}',
      senderSource: '${sender['source'] ?? 'super'}',
      lastError: json['lastError'] == null ? null : '${json['lastError']}',
      reportScheduler: json['reportScheduler'] as bool?,
      reportTimeZone: json['reportTimeZone'] == null ? null : '${json['reportTimeZone']}',
      remindDaily: json['sendDaily'] == true || json['send_daily'] == true,
      remindMonthly: json['sendMonthly'] == true || json['send_monthly'] == true,
      operatorWaLinked: json['operatorWaLinked'] == true,
      canLinkOwnWa: json['canLinkOwnWa'] == true,
      shareLiveBridge: json['shareLiveBridge'] == true || json['usesLive40Bridge'] == true,
    );
  }

  final bool enabled;
  final bool gatewayConfigured;
  final bool waReady;
  final bool hasQr;
  final bool bridgeOk;
  final String senderLabel;
  final String senderPhone;
  final String senderSource;
  final String? lastError;
  final bool? reportScheduler;
  final String? reportTimeZone;
  final bool remindDaily;
  final bool remindMonthly;
  final bool operatorWaLinked;
  final bool canLinkOwnWa;
  final bool shareLiveBridge;

  bool get senderIsOperator => senderSource == 'operator';
}

class OpsAlert {
  OpsAlert({required this.severity, required this.code, required this.message});

  factory OpsAlert.fromJson(Map<String, dynamic> json) {
    return OpsAlert(
      severity: '${json['severity'] ?? 'warning'}',
      code: '${json['code'] ?? ''}',
      message: '${json['message'] ?? ''}',
    );
  }

  final String severity;
  final String code;
  final String message;

  bool get isError => severity == 'error';
}

class SheetHealthInfo {
  SheetHealthInfo({
    required this.status,
    required this.message,
    this.latencyMs,
    this.lastOkAt,
    this.lastError,
    this.staleSeconds,
    this.gasPing,
    this.sources = const [],
  });

  factory SheetHealthInfo.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return SheetHealthInfo(status: 'unknown', message: '无 Sheet 状态');
    }
    final sources = json['sources'];
    return SheetHealthInfo(
      status: '${json['status'] ?? 'unknown'}',
      message: '${json['message'] ?? ''}',
      latencyMs: json['latencyMs'] is num ? (json['latencyMs'] as num).toInt() : null,
      lastOkAt: json['lastOkAt'] == null ? null : '${json['lastOkAt']}',
      lastError: json['lastError'] == null ? null : '${json['lastError']}',
      staleSeconds: json['staleSeconds'] is num ? (json['staleSeconds'] as num).toInt() : null,
      gasPing: json['gasPing'] is bool ? json['gasPing'] as bool : null,
      sources: sources is List
          ? sources.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList(growable: false)
          : const [],
    );
  }

  final String status;
  final String message;
  final int? latencyMs;
  final String? lastOkAt;
  final String? lastError;
  final int? staleSeconds;
  final bool? gasPing;
  final List<Map<String, dynamic>> sources;

  bool get ok => status == 'ok';
  bool get disconnected => status == 'disconnected' || status == 'error';
}

class MismatchCompany {
  MismatchCompany({
    required this.companyId,
    required this.issues,
    this.phone,
    this.displayName,
    this.activeUsers = 0,
    this.approvedDevices = 0,
    this.onlineDevices = 0,
    this.pendingDevices = 0,
    this.lockedDevices = 0,
    this.maxDevicesAllowed = 1,
  });

  factory MismatchCompany.fromJson(Map<String, dynamic> json) {
    return MismatchCompany(
      companyId: '${json['companyId'] ?? ''}',
      phone: json['phone'] == null ? null : '${json['phone']}',
      displayName: json['displayName'] == null ? null : '${json['displayName']}',
      activeUsers: json['activeUsers'] is num ? (json['activeUsers'] as num).toInt() : 0,
      approvedDevices: json['approvedDevices'] is num ? (json['approvedDevices'] as num).toInt() : 0,
      onlineDevices: json['onlineDevices'] is num ? (json['onlineDevices'] as num).toInt() : 0,
      pendingDevices: json['pendingDevices'] is num ? (json['pendingDevices'] as num).toInt() : 0,
      lockedDevices: json['lockedDevices'] is num ? (json['lockedDevices'] as num).toInt() : 0,
      maxDevicesAllowed: json['maxDevicesAllowed'] is num ? (json['maxDevicesAllowed'] as num).toInt() : 1,
      issues: (json['issues'] as List?)?.map((e) => '$e').toList() ?? const [],
    );
  }

  final String companyId;
  final String? phone;
  final String? displayName;
  final int activeUsers;
  final int approvedDevices;
  final int onlineDevices;
  final int pendingDevices;
  final int lockedDevices;
  final int maxDevicesAllowed;
  final List<String> issues;
}

class OpsAlertsInfo {
  OpsAlertsInfo({
    required this.sheet,
    required this.alerts,
    required this.companies,
    required this.totals,
    this.onlineWindowHours = 24,
  });

  factory OpsAlertsInfo.fromJson(Map<String, dynamic> json) {
    final mismatch = (json['mismatch'] as Map?)?.cast<String, dynamic>() ?? const {};
    final totals = (mismatch['totals'] as Map?)?.cast<String, dynamic>() ?? const {};
    return OpsAlertsInfo(
      sheet: SheetHealthInfo.fromJson((json['sheet'] as Map?)?.cast<String, dynamic>()),
      alerts: ((json['alerts'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => OpsAlert.fromJson(e.cast<String, dynamic>()))
          .toList(growable: false),
      companies: ((mismatch['companies'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => MismatchCompany.fromJson(e.cast<String, dynamic>()))
          .toList(growable: false),
      totals: totals.map((k, v) => MapEntry(k, v)),
      onlineWindowHours: mismatch['onlineWindowHours'] is num ? (mismatch['onlineWindowHours'] as num).toInt() : 24,
    );
  }

  final SheetHealthInfo sheet;
  final List<OpsAlert> alerts;
  final List<MismatchCompany> companies;
  final Map<String, dynamic> totals;
  final int onlineWindowHours;
}

class WaQrInfo {
  WaQrInfo({required this.alreadyLinked, this.mime, this.dataUrl});

  factory WaQrInfo.fromJson(Map<String, dynamic> json) {
    return WaQrInfo(
      alreadyLinked: json['alreadyLinked'] == true,
      mime: json['mime'] == null ? null : '${json['mime']}',
      dataUrl: json['dataUrl'] == null ? null : '${json['dataUrl']}',
    );
  }

  final bool alreadyLinked;
  final String? mime;
  final String? dataUrl;

  Uint8List? get imageBytes {
    final url = dataUrl;
    if (url == null || url.isEmpty) return null;
    final comma = url.indexOf(',');
    if (comma < 0) return null;
    try {
      return base64Decode(url.substring(comma + 1));
    } catch (_) {
      return null;
    }
  }
}

class LoginRepairItem {
  LoginRepairItem({
    required this.deviceId,
    required this.phone,
    required this.shopName,
    required this.model,
    required this.machineNo,
    required this.kind,
    required this.action,
    required this.defaultSelected,
    required this.label,
  });

  factory LoginRepairItem.fromJson(Map<String, dynamic> json) {
    return LoginRepairItem(
      deviceId: '${json['deviceId'] ?? ''}',
      phone: '${json['phone'] ?? ''}',
      shopName: '${json['shopName'] ?? ''}',
      model: '${json['model'] ?? ''}',
      machineNo: '${json['machineNo'] ?? ''}',
      kind: '${json['kind'] ?? ''}',
      action: '${json['action'] ?? ''}',
      defaultSelected: json['defaultSelected'] == true,
      label: '${json['label'] ?? ''}',
    );
  }

  final String deviceId;
  final String phone;
  final String shopName;
  final String model;
  final String machineNo;
  final String kind;
  final String action;
  final bool defaultSelected;
  final String label;
}

class LoginRepairPreview {
  LoginRepairPreview({required this.phone, required this.scanned, required this.items, this.note = ''});

  factory LoginRepairPreview.fromJson(Map<String, dynamic> json) {
    final raw = json['items'];
    return LoginRepairPreview(
      phone: '${json['phone'] ?? ''}',
      scanned: (json['scanned'] as num?)?.toInt() ?? 0,
      note: '${json['note'] ?? ''}',
      items: raw is List
          ? raw.whereType<Map>().map((e) => LoginRepairItem.fromJson(e.cast<String, dynamic>())).toList(growable: false)
          : const [],
    );
  }

  final String phone;
  final int scanned;
  final String note;
  final List<LoginRepairItem> items;
}

class MerchantQuotaInfo {
  MerchantQuotaInfo({
    required this.phone,
    required this.displayName,
    required this.role,
    required this.ownerUserId,
    required this.ownerPhone,
    required this.ownerDisplayName,
    required this.maxExtraDevices,
    required this.maxDevicesAllowed,
    required this.approvedCount,
    required this.remaining,
    required this.devices,
    required this.maxExtraStaff,
    required this.maxStaffAllowed,
    required this.staffCount,
    required this.staffRemaining,
    required this.staff,
  });

  factory MerchantQuotaInfo.fromJson(Map<String, dynamic> json) {
    final user = (json['user'] as Map?)?.cast<String, dynamic>() ?? const {};
    final owner = (json['owner'] as Map?)?.cast<String, dynamic>() ?? const {};
    final extra = (json['maxExtraDevices'] as num?)?.toInt() ?? 0;
    final allowed = (json['maxDevicesAllowed'] as num?)?.toInt() ?? (1 + extra);
    final used = (json['approvedCount'] as num?)?.toInt() ?? 0;
    final staffExtra = (json['maxExtraStaff'] as num?)?.toInt() ?? 0;
    final staffAllowed = (json['maxStaffAllowed'] as num?)?.toInt() ?? staffExtra;
    final staffUsed = (json['staffCount'] as num?)?.toInt() ?? 0;
    final devices = json['devices'];
    final staff = json['staff'];
    return MerchantQuotaInfo(
      phone: '${user['phone'] ?? json['phone'] ?? ''}',
      displayName: '${user['displayName'] ?? user['phone'] ?? ''}',
      role: '${user['role'] ?? ''}',
      ownerUserId: '${user['ownerUserId'] ?? ''}',
      ownerPhone: '${owner['phone'] ?? ''}',
      ownerDisplayName: '${owner['displayName'] ?? owner['phone'] ?? ''}',
      maxExtraDevices: extra,
      maxDevicesAllowed: allowed,
      approvedCount: used,
      remaining: (json['remaining'] as num?)?.toInt() ?? (allowed > used ? allowed - used : 0),
      devices: devices is List
          ? devices.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList(growable: false)
          : const [],
      maxExtraStaff: staffExtra,
      maxStaffAllowed: staffAllowed,
      staffCount: staffUsed,
      staffRemaining: (json['staffRemaining'] as num?)?.toInt() ??
          (staffAllowed > staffUsed ? staffAllowed - staffUsed : 0),
      staff: staff is List
          ? staff.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList(growable: false)
          : const [],
    );
  }

  final String phone;
  final String displayName;
  final String role;
  final String ownerUserId;
  final String ownerPhone;
  final String ownerDisplayName;
  final int maxExtraDevices;
  final int maxDevicesAllowed;
  final int approvedCount;
  final int remaining;
  final List<Map<String, dynamic>> devices;
  final int maxExtraStaff;
  final int maxStaffAllowed;
  final int staffCount;
  final int staffRemaining;
  final List<Map<String, dynamic>> staff;

  bool get isStaff => ownerUserId.trim().isNotEmpty;

  String get quotaOwnerPhone {
    final o = ownerPhone.trim();
    return o.isNotEmpty ? o : phone.trim();
  }

  String get shopDisplayName {
    final n = ownerDisplayName.trim();
    return n.isNotEmpty ? n : displayName;
  }
}

class BillingPlanQuote {
  BillingPlanQuote({required this.months, required this.amount, required this.days});

  factory BillingPlanQuote.fromJson(Map<String, dynamic>? json, {required int fallbackMonths, required int fallbackAmount, required int fallbackDays}) {
    return BillingPlanQuote(
      months: (json?['months'] as num?)?.toInt() ?? fallbackMonths,
      amount: (json?['amount'] as num?)?.toInt() ?? fallbackAmount,
      days: (json?['days'] as num?)?.toInt() ?? fallbackDays,
    );
  }

  final int months;
  final int amount;
  final int days;
}

class BillingConfigInfo {
  BillingConfigInfo({
    required this.config,
    required this.month,
    required this.year,
    this.sheetSynced,
  });

  factory BillingConfigInfo.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final cfgRaw = json['config'] is Map
        ? json['config'] as Map
        : (data is Map && data['config'] is Map ? data['config'] as Map : const {});
    final config = cfgRaw.map((k, v) => MapEntry('$k', '$v'));
    int n(String key, int fallback) => int.tryParse(config[key] ?? '') ?? fallback;
    final unitDays = n('BILLING_UNIT_DAYS', 30);
    final monthMonths = n('BILLING_MONTH_MONTHS', 6);
    final yearMonths = n('BILLING_YEAR_MONTHS', 12);
    final plans = json['plans'] is Map ? json['plans'] as Map : const {};
    return BillingConfigInfo(
      config: config,
      month: BillingPlanQuote.fromJson(
        plans['month'] is Map ? (plans['month'] as Map).cast<String, dynamic>() : null,
        fallbackMonths: monthMonths,
        fallbackAmount: n('BILLING_MONTH_AMOUNT', 600000),
        fallbackDays: monthMonths * unitDays,
      ),
      year: BillingPlanQuote.fromJson(
        plans['year'] is Map ? (plans['year'] as Map).cast<String, dynamic>() : null,
        fallbackMonths: yearMonths,
        fallbackAmount: n('BILLING_YEAR_AMOUNT', 1000000),
        fallbackDays: yearMonths * unitDays,
      ),
      sheetSynced: json['sheetSynced'] as bool?,
    );
  }

  final Map<String, String> config;
  final BillingPlanQuote month;
  final BillingPlanQuote year;
  final bool? sheetSynced;
}

/// REST client for the Lukice POS 5.0 management server.
class AdminApiClient {
  AdminApiClient({required this.baseUrl, http.Client? client})
      : _client = client ?? http.Client();

  static const _timeoutGet = Duration(seconds: 15);
  /// GAS 写桥 + ingest 常超过 12s；纠错实测约 25s。
  static const _timeoutWrite = Duration(seconds: 60);

  final String baseUrl;
  final http.Client _client;

  String? token;

  Future<http.Response> _req(Future<http.Response> future, {Duration? timeout}) async {
    try {
      return await future.timeout(timeout ?? _timeoutGet);
    } on TimeoutException {
      throw AdminApiException('服务器响应超时，操作可能仍在执行，请刷新后确认。', statusCode: 0);
    } on http.ClientException catch (e) {
      throw AdminApiException('网络错误：$e', statusCode: 0);
    } catch (e) {
      if (e is AdminApiException) rethrow;
      throw AdminApiException('网络错误：$e', statusCode: 0);
    }
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final root = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    return Uri.parse('$root$path').replace(queryParameters: query);
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<Map<String, dynamic>> _decode(http.Response res) async {
    Map<String, dynamic> body;
    try {
      body = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw AdminApiException('Invalid server response', statusCode: res.statusCode);
    }
    if (res.statusCode >= 200 && res.statusCode < 300 && body['ok'] != false) {
      return body;
    }
    throw AdminApiException(
      body['error'] as String? ?? 'Request failed',
      statusCode: res.statusCode,
    );
  }

  Future<AdminIdentity> login({
    required String phone,
    required String password,
    bool testMode = false,
  }) async {
    final res = await _req(_client.post(
      _uri('/api/v1/login'),
      headers: _headers,
      body: jsonEncode({'phone': phone, 'password': password, 'testMode': testMode}),
    ));
    final body = await _decode(res);
    token = body['token'] as String?;
    return AdminIdentity.fromJson((body['identity'] as Map).cast<String, dynamic>());
  }

  Future<void> logout() async {
    if (token == null) return;
    try {
      await _req(_client.post(_uri('/api/v1/logout'), headers: _headers));
    } finally {
      token = null;
    }
  }

  Future<Map<String, dynamic>> readiness() async {
    final res = await _req(_client.get(_uri('/readyz')));
    return _decode(res);
  }

  Future<List<Map<String, dynamic>>> dailyMonthly({String? from, String? to, String? ownerUserId}) =>
      _rows('/api/v1/reports/daily-monthly', {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (ownerUserId != null && ownerUserId.isNotEmpty) 'ownerUserId': ownerUserId,
      }, 'rows');

  Future<List<Map<String, dynamic>>> settlementExpenses({String? from, String? to, String? ownerUserId}) =>
      _rows('/api/v1/reports/settlement-expenses', {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (ownerUserId != null && ownerUserId.isNotEmpty) 'ownerUserId': ownerUserId,
      }, 'rows');

  Future<List<Map<String, dynamic>>> salesSummary({String? from, String? to, String? ownerUserId}) =>
      _rows('/api/v1/reports/sales-summary', {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (ownerUserId != null && ownerUserId.isNotEmpty) 'ownerUserId': ownerUserId,
      }, 'rows');

  Future<List<Map<String, dynamic>>> expenseSummary({String? from, String? to, String? ownerUserId}) =>
      _rows('/api/v1/reports/expense-summary', {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (ownerUserId != null && ownerUserId.isNotEmpty) 'ownerUserId': ownerUserId,
      }, 'rows');

  Future<List<Map<String, dynamic>>> fxSummary({String? from, String? to, String? ownerUserId}) =>
      _rows('/api/v1/reports/fx-summary', {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (ownerUserId != null && ownerUserId.isNotEmpty) 'ownerUserId': ownerUserId,
      }, 'rows');

  Future<List<Map<String, dynamic>>> salesDetail({String? from, String? to, String? ownerUserId}) =>
      _rows('/api/v1/reports/sales', {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (ownerUserId != null && ownerUserId.isNotEmpty) 'ownerUserId': ownerUserId,
      }, 'rows');

  Future<List<Map<String, dynamic>>> expenseDetail({String? from, String? to, String? ownerUserId}) =>
      _rows('/api/v1/reports/expenses', {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (ownerUserId != null && ownerUserId.isNotEmpty) 'ownerUserId': ownerUserId,
      }, 'rows');

  Future<List<Map<String, dynamic>>> fxDetail({String? from, String? to, String? ownerUserId}) =>
      _rows('/api/v1/reports/fx', {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (ownerUserId != null && ownerUserId.isNotEmpty) 'ownerUserId': ownerUserId,
      }, 'rows');

  Future<AdminIdentity> me() async {
    final body = await _decode(await _req(_client.get(_uri('/api/v1/me'), headers: _headers)));
    return AdminIdentity.fromJson((body['identity'] as Map).cast<String, dynamic>());
  }

  Future<Map<String, dynamic>> adminSync() => _post('/api/v1/admin/sync', const {});

  Future<List<Map<String, dynamic>>> fxRates() => _rows('/api/v1/ops/fx/rates', const {}, 'rates');

  Future<List<Map<String, dynamic>>> accounts({String? q}) =>
      _rows('/api/v1/accounts', {if (q != null && q.isNotEmpty) 'q': q}, 'accounts');

  Future<List<Map<String, dynamic>>> devices(String accountId) =>
      _rows('/api/v1/accounts/${Uri.encodeComponent(accountId)}/devices', const {}, 'devices');

  Future<List<Map<String, dynamic>>> devicesOverview({String? status, String? q}) => _rows(
        '/api/v1/ops/devices',
        {
          if (status != null && status.isNotEmpty) 'status': status,
          if (q != null && q.isNotEmpty) 'q': q,
        },
        'devices',
      );

  Future<List<Map<String, dynamic>>> errors({
    String? level,
    String? q,
    String? code,
    String? ownerUserId,
    int limit = 100,
  }) =>
      _rows(
        '/api/v1/errors',
        {
          if (level != null && level.isNotEmpty) 'level': level,
          if (q != null && q.isNotEmpty) 'q': q,
          if (code != null && code.isNotEmpty) 'code': code,
          if (ownerUserId != null && ownerUserId.isNotEmpty) 'ownerUserId': ownerUserId,
          'limit': '$limit',
        },
        'errors',
      );

  Future<List<Map<String, dynamic>>> operators() => _rows('/api/v1/operators', const {}, 'operators');

  Future<Map<String, dynamic>> createOperator({
    required String phone,
    required String password,
    String displayName = '',
    List<String>? permissions,
  }) async {
    final res = await _req(_client.post(
      _uri('/api/v1/operators'),
      headers: _headers,
      body: jsonEncode({
        'phone': phone,
        'password': password,
        'displayName': displayName,
        if (permissions != null) 'permissions': permissions,
      }),
    ));
    return _decode(res);
  }

  Future<Map<String, dynamic>> updateOperator(
    String id, {
    String? displayName,
    List<String>? permissions,
    String? password,
  }) async {
    final res = await _client.patch(
      _uri('/api/v1/operators/${Uri.encodeComponent(id)}'),
      headers: _headers,
      body: jsonEncode({
        if (displayName != null) 'displayName': displayName,
        if (permissions != null) 'permissions': permissions,
        if (password != null && password.isNotEmpty) 'password': password,
      }),
    );
    return _decode(res);
  }

  Future<void> suspendOperator(String id) async {
    await _decode(await _client.post(_uri('/api/v1/operators/${Uri.encodeComponent(id)}/suspend'), headers: _headers));
  }

  Future<void> resumeOperator(String id) async {
    await _decode(await _client.post(_uri('/api/v1/operators/${Uri.encodeComponent(id)}/resume'), headers: _headers));
  }

  Future<void> deleteOperator(String id) async {
    await _decode(await _client.delete(_uri('/api/v1/operators/${Uri.encodeComponent(id)}'), headers: _headers));
  }

  Future<WaStatusInfo> waStatus() async {
    final body = await _decode(await _req(_client.get(_uri('/api/v1/wa/status'), headers: _headers)));
    return WaStatusInfo.fromJson(body);
  }

  Future<WaQrInfo> waQr() async {
    final body = await _decode(await _req(_client.get(_uri('/api/v1/wa/qr'), headers: _headers)));
    return WaQrInfo.fromJson(body);
  }

  Future<Map<String, dynamic>> waSetSenderLinked({required bool linked}) =>
      _post('/api/v1/wa/sender-link', {'linked': linked});

  Future<List<Map<String, dynamic>>> waOutbox({int limit = 80}) =>
      _rows('/api/v1/wa/outbox', {'limit': '$limit'}, 'rows');

  Future<Map<String, dynamic>> waOutboxRetry(String id) => _post('/api/v1/wa/outbox/${Uri.encodeComponent(id)}/retry', const {});

  Future<List<Map<String, dynamic>>> waTemplates() => _rows('/api/v1/wa/templates', const {}, 'templates');

  Future<Map<String, dynamic>> updateWaTemplate(String kind, {String? title, required String body}) async {
    final res = await _client.patch(
      _uri('/api/v1/wa/templates/${Uri.encodeComponent(kind)}'),
      headers: _headers,
      body: jsonEncode({if (title != null) 'title': title, 'body': body}),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> waTestSend({required String to, String? body, String? kind}) =>
      _post('/api/v1/wa/test-send', {
        'to': to,
        if (body != null && body.isNotEmpty) 'body': body,
        if (kind != null && kind.isNotEmpty) 'kind': kind,
      });

  Future<OpsAlertsInfo> opsAlerts() async {
    final body = await _decode(await _client.get(_uri('/api/v1/ops/alerts'), headers: _headers));
    return OpsAlertsInfo.fromJson(body);
  }

  Future<Map<String, dynamic>> loginUnlock({required String phone, String? deviceId}) =>
      _post('/api/v1/ops/login/unlock', {
        'phone': phone,
        if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId,
      });

  Future<LoginRepairPreview> loginRepairPreview({String phone = ''}) async {
    final q = phone.trim().isEmpty ? null : {'phone': phone.trim()};
    final body = await _decode(await _req(_client.get(_uri('/api/v1/ops/login/repair/preview', q), headers: _headers)));
    return LoginRepairPreview.fromJson(body);
  }

  Future<Map<String, dynamic>> loginRepair({required List<Map<String, String>> repairs}) =>
      _post('/api/v1/ops/login/repair', {'repairs': repairs});

  Future<Map<String, dynamic>> loginApprove({required String phone, String? deviceId}) =>
      _post('/api/v1/ops/login/approve', {'phone': phone, if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId});

  Future<Map<String, dynamic>> loginRevoke({required String phone, String? deviceId}) =>
      _post('/api/v1/ops/login/revoke', {'phone': phone, if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId});

  Future<Map<String, dynamic>> loginLock({required String phone, String? deviceId}) =>
      _post('/api/v1/ops/login/lock', {'phone': phone, if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId});

  Future<Map<String, dynamic>> loginEnable({required String phone, String? deviceId}) =>
      _post('/api/v1/ops/login/enable', {'phone': phone, if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId});

  Future<MerchantQuotaInfo> lookupQuota({required String phone}) async {
    final body = await _decode(await _req(_client.get(_uri('/api/v1/ops/quota', {'phone': phone}), headers: _headers)));
    return MerchantQuotaInfo.fromJson(body);
  }

  Future<Map<String, dynamic>> loginQuota({
    required String phone,
    int? maxExtraDevices,
    int? maxExtraStaff,
  }) =>
      _post('/api/v1/ops/login/quota', {
        'phone': phone,
        if (maxExtraDevices != null) 'maxExtraDevices': maxExtraDevices,
        if (maxExtraStaff != null) 'maxExtraStaff': maxExtraStaff,
      });

  Future<Map<String, dynamic>> loginUserStatus({required String phone, required String status}) =>
      _post('/api/v1/ops/login/user-status', {'phone': phone, 'status': status});

  Future<List<Map<String, dynamic>>> billingDevices({required String phone}) =>
      _rows('/api/v1/ops/billing/devices', {'phone': phone}, 'devices');

  Future<Map<String, dynamic>> loginRecharge({
    required String phone,
    String plan = 'month',
    String? amount,
    String? days,
    String? months,
    String? deviceId,
    List<String>? deviceIds,
  }) =>
      _post('/api/v1/ops/login/recharge', {
        'phone': phone,
        'plan': plan,
        if (amount != null && amount.isNotEmpty) 'amount': amount,
        if (days != null && days.isNotEmpty) 'days': days,
        if (months != null && months.isNotEmpty) 'months': months,
        if (deviceIds != null && deviceIds.isNotEmpty)
          'deviceIds': deviceIds
        else if (deviceId != null && deviceId.isNotEmpty)
          'deviceId': deviceId,
      });

  Future<Map<String, dynamic>> merchantCreate({
    required String phone,
    required String password,
    required String displayName,
    String? posMode,
    String? trialDays,
    String? prefixes,
    String? whatsappTo,
  }) =>
      _post('/api/v1/ops/merchant/create', {
        'phone': phone,
        'password': password,
        'displayName': displayName,
        if (posMode != null && posMode.isNotEmpty) 'posMode': posMode,
        if (trialDays != null && trialDays.isNotEmpty) 'trialDays': trialDays,
        if (prefixes != null && prefixes.isNotEmpty) 'prefixes': prefixes,
        if (whatsappTo != null && whatsappTo.isNotEmpty) 'whatsappTo': whatsappTo,
      });

  Future<Map<String, dynamic>> merchantAddStaff({
    required String ownerPhone,
    required String phone,
    required String displayName,
    String? password,
    String? jobTitle,
  }) =>
      _post('/api/v1/ops/merchant/staff', {
        'ownerPhone': ownerPhone,
        'phone': phone,
        'displayName': displayName,
        if (password != null && password.isNotEmpty) 'password': password,
        if (jobTitle != null && jobTitle.isNotEmpty) 'jobTitle': jobTitle,
      });

  Future<Map<String, dynamic>> merchantReplaceStaff({
    required String oldPhone,
    required String newPhone,
    String? displayName,
    String? password,
    String? jobTitle,
  }) =>
      _post('/api/v1/ops/merchant/staff/replace', {
        'oldPhone': oldPhone,
        'newPhone': newPhone,
        if (displayName != null && displayName.isNotEmpty) 'displayName': displayName,
        if (password != null && password.isNotEmpty) 'password': password,
        if (jobTitle != null && jobTitle.isNotEmpty) 'jobTitle': jobTitle,
      });

  Future<Map<String, dynamic>> merchantSetPrefixes({required String phone, String? prefixes}) =>
      _post('/api/v1/ops/merchant/prefixes', {'phone': phone, 'prefixes': prefixes ?? ''});

  Future<Map<String, dynamic>> merchantSetPassword({required String phone, required String password}) =>
      _post('/api/v1/ops/merchant/password', {'phone': phone, 'password': password});

  Future<Map<String, dynamic>> merchantSetWhatsappTo({required String phone, String? whatsappTo}) =>
      _post('/api/v1/ops/merchant/whatsapp-to', {'phone': phone, 'whatsappTo': whatsappTo ?? ''});

  Future<Map<String, dynamic>> merchantDelete({required String phone}) =>
      _post('/api/v1/ops/merchant/delete', {'phone': phone});

  Future<Map<String, dynamic>> merchantUpdate({
    required String phone,
    String? displayName,
    String? posMode,
    String? jobTitle,
  }) =>
      _post('/api/v1/ops/merchant/update', {
        'phone': phone,
        if (displayName != null && displayName.isNotEmpty) 'displayName': displayName,
        if (posMode != null && posMode.isNotEmpty) 'posMode': posMode,
        if (jobTitle != null) 'jobTitle': jobTitle,
      });

  Future<Map<String, dynamic>> merchantStaff({required String ownerPhone}) async {
    final res = await _client.get(
      _uri('/api/v1/ops/merchant/staff', {'ownerPhone': ownerPhone}),
      headers: _headers,
    );
    return _decode(res);
  }

  Future<List<Map<String, dynamic>>> merchantStaffAll({String? q}) =>
      _rows('/api/v1/ops/merchant/staff-all', {if (q != null && q.isNotEmpty) 'q': q}, 'staff');

  Future<Map<String, dynamic>> deviceSetPrimary({required String phone, required String deviceId}) =>
      _post('/api/v1/ops/device/set-primary', {'phone': phone, 'deviceId': deviceId});

  Future<Map<String, dynamic>> deviceUnbind({required String phone, required String deviceId}) =>
      _post('/api/v1/ops/device/unbind', {'phone': phone, 'deviceId': deviceId});

  Future<Map<String, dynamic>> deviceDisableSoft({required String phone, required String deviceId}) =>
      _post('/api/v1/ops/device/disable', {'phone': phone, 'deviceId': deviceId});

  Future<Map<String, dynamic>> deviceEnableSoft({required String phone, required String deviceId}) =>
      _post('/api/v1/ops/device/enable-soft', {'phone': phone, 'deviceId': deviceId});

  Future<List<Map<String, dynamic>>> billingSeats() => _rows('/api/v1/ops/billing/seats', const {}, 'seats');

  Future<List<Map<String, dynamic>>> billingExpiry({int days = 7}) =>
      _rows('/api/v1/ops/billing/expiry', {'days': '$days'}, 'rows');

  Future<List<Map<String, dynamic>>> billingLog({String? phone, String? opType, int limit = 80}) => _rows(
        '/api/v1/ops/billing/log',
        {
          'limit': '$limit',
          if (phone != null && phone.isNotEmpty) 'phone': phone,
          if (opType != null && opType.isNotEmpty) 'opType': opType,
        },
        'rows',
      );

  Future<Map<String, dynamic>> sheetSyncNow() => _post('/api/v1/admin/sync', const {});

  Future<Map<String, dynamic>> appUpdates() async {
    final res = await _client.get(_uri('/api/v1/ops/updates'), headers: _headers);
    return _decode(res);
  }

  Future<Map<String, dynamic>> billingExpiryNotify({String? phone, int days = 7}) => _post(
        '/api/v1/ops/billing/expiry/notify',
        {'days': days, if (phone != null && phone.isNotEmpty) 'phone': phone},
      );

  Future<BillingConfigInfo> billingConfig() async {
    final body = await _decode(await _client.get(_uri('/api/v1/ops/billing/config'), headers: _headers));
    return BillingConfigInfo.fromJson(body);
  }

  Future<Map<String, dynamic>> billingConfigUpdate(Map<String, String> config) =>
      _patch('/api/v1/ops/billing/config', {'config': config});

  Future<Map<String, dynamic>> billingAdjust({
    required String phone,
    String? deviceId,
    String? days,
    String? expiresAt,
    String? note,
  }) =>
      _post('/api/v1/ops/billing/adjust', {
        'phone': phone,
        if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId,
        if (days != null && days.isNotEmpty) 'days': days,
        if (expiresAt != null && expiresAt.isNotEmpty) 'expiresAt': expiresAt,
        if (note != null && note.isNotEmpty) 'note': note,
      });


  Future<List<Map<String, dynamic>>> auditLog({String? action, String? q, String? target, int limit = 150}) =>
      _rows(
        '/api/v1/audit',
        {
          'limit': '$limit',
          if (action != null && action.isNotEmpty) 'action': action,
          if (q != null && q.isNotEmpty) 'q': q,
          if (target != null && target.isNotEmpty) 'target': target,
        },
        'rows',
      );

  Future<List<Map<String, dynamic>>> settlementOpen({String? supplier, String? q}) => _rows(
        '/api/v1/ops/settlement/open',
        {
          if (supplier != null && supplier.isNotEmpty) 'supplier': supplier,
          if (q != null && q.isNotEmpty) 'q': q,
        },
        'items',
      );

  Future<List<Map<String, dynamic>>> settlementClosedLines(String batchId) =>
      _rows('/api/v1/ops/settlement/closed/${Uri.encodeComponent(batchId)}', const {}, 'items');

  Future<List<Map<String, dynamic>>> settlementClosed({String? supplier, String? q, String? from, String? to}) =>
      _rows(
        '/api/v1/ops/settlement/closed',
        {
          if (supplier != null && supplier.isNotEmpty) 'supplier': supplier,
          if (q != null && q.isNotEmpty) 'q': q,
          if (from != null && from.isNotEmpty) 'from': from,
          if (to != null && to.isNotEmpty) 'to': to,
        },
        'items',
      );

  Future<Map<String, dynamic>> settlementSettle({
    required String obligationId,
    String paymentMethod = 'Cash',
    String? settleDate,
    String? note,
    String? settleQty,
    String? settleUnitPrice,
    List<String>? obligationIds,
  }) =>
      _post('/api/v1/ops/settlement/settle', {
        if (obligationId.isNotEmpty) 'obligationId': obligationId,
        if (obligationIds != null && obligationIds.isNotEmpty) 'obligationIds': obligationIds,
        'paymentMethod': paymentMethod,
        if (settleDate != null && settleDate.isNotEmpty) 'settleDate': settleDate,
        if (note != null && note.isNotEmpty) 'note': note,
        if (settleQty != null && settleQty.isNotEmpty) 'settleQty': settleQty,
        if (settleUnitPrice != null && settleUnitPrice.isNotEmpty) 'settleUnitPrice': settleUnitPrice,
      });

  Future<Map<String, dynamic>> menuCatalog() async {
    final res = await _client.get(_uri('/api/v1/ops/menu/catalog'), headers: _headers);
    return _decode(res);
  }

  Future<Map<String, dynamic>> menuPg() async {
    final res = await _client.get(_uri('/api/v1/ops/menu'), headers: _headers);
    return _decode(res);
  }

  Future<Map<String, dynamic>> menuItemCreate(Map<String, dynamic> body) => _post('/api/v1/ops/menu/items', body);

  Future<Map<String, dynamic>> menuCategoryCreate({
    required String group,
    String? category,
    String? groupCode,
    String? categoryCode,
  }) =>
      _post('/api/v1/ops/menu/categories/create', {
        'group': group,
        if (category != null && category.isNotEmpty) 'category': category,
        if (groupCode != null && groupCode.isNotEmpty) 'groupCode': groupCode,
        if (categoryCode != null && categoryCode.isNotEmpty) 'categoryCode': categoryCode,
      });

  Future<Map<String, dynamic>> menuItemBulk({
    String? group,
    String? category,
    String? groupCode,
    String? categoryCode,
    String? text,
    String? csv,
    List<Map<String, dynamic>>? rows,
  }) =>
      _post('/api/v1/ops/menu/items/bulk', {
        if (group != null && group.isNotEmpty) 'group': group,
        if (category != null && category.isNotEmpty) 'category': category,
        if (groupCode != null && groupCode.isNotEmpty) 'groupCode': groupCode,
        if (categoryCode != null && categoryCode.isNotEmpty) 'categoryCode': categoryCode,
        if (text != null && text.isNotEmpty) 'text': text,
        if (csv != null && csv.isNotEmpty) 'csv': csv,
        if (rows != null && rows.isNotEmpty) 'rows': rows,
      });

  Future<Map<String, dynamic>> menuItemUpdate(Map<String, dynamic> body) =>
      _post('/api/v1/ops/menu/items/update', body);

  Future<Map<String, dynamic>> menuItemDelete({required String code, bool hard = false}) =>
      _post('/api/v1/ops/menu/items/delete', {'code': code, if (hard) 'hard': true});

  Future<Map<String, dynamic>> menuCategoryUpdate({
    String? fromGroupCode,
    String? fromCategoryCode,
    String? fromGroup,
    String? fromCategory,
    String? group,
    String? category,
    String? groupCode,
    String? categoryCode,
  }) =>
      _post('/api/v1/ops/menu/categories', {
        if (fromGroupCode != null && fromGroupCode.isNotEmpty) 'fromGroupCode': fromGroupCode,
        if (fromCategoryCode != null && fromCategoryCode.isNotEmpty) 'fromCategoryCode': fromCategoryCode,
        if (fromGroup != null && fromGroup.isNotEmpty) 'fromGroup': fromGroup,
        if (fromCategory != null && fromCategory.isNotEmpty) 'fromCategory': fromCategory,
        if (group != null && group.isNotEmpty) 'group': group,
        if (category != null && category.isNotEmpty) 'category': category,
        if (groupCode != null && groupCode.isNotEmpty) 'groupCode': groupCode,
        if (categoryCode != null && categoryCode.isNotEmpty) 'categoryCode': categoryCode,
      });

  Future<Map<String, dynamic>> menuPush() => _post('/api/v1/ops/menu/push', const {});

  Future<Map<String, dynamic>> menuSeed({bool replace = false}) =>
      _post('/api/v1/ops/menu/seed', {'replace': replace});

  Future<Map<String, dynamic>> menuSeedFromSheet({bool replace = false}) =>
      _post('/api/v1/ops/menu/seed-from-sheet', {'replace': replace});

  Future<Map<String, dynamic>> menuUploadImage({
    required String code,
    required Uint8List bytes,
    String? mime,
    int? maxBytes,
  }) =>
      _post('/api/v1/ops/menu/items/image', {
        'code': code,
        'mime': mime ?? 'image/jpeg',
        'dataBase64': base64Encode(bytes),
        if (maxBytes != null) 'maxBytes': maxBytes,
      });

  Future<List<Map<String, dynamic>>> waTargets() => _rows('/api/v1/wa/targets', const {}, 'targets');

  Future<Map<String, dynamic>> waPatchTarget(
    String shopKey, {
    bool? sendExpiry,
    bool? sendRecharge,
    bool? sendSecurity,
    bool? sendOnboard,
    bool? sendDaily,
    bool? sendMonthly,
    String? whatsappTo,
    String? displayName,
    String? reportScope,
    String? machineNo,
  }) =>
      _patch('/api/v1/wa/targets/${Uri.encodeComponent(shopKey)}', {
        if (sendExpiry != null) 'sendExpiry': sendExpiry,
        if (sendRecharge != null) 'sendRecharge': sendRecharge,
        if (sendSecurity != null) 'sendSecurity': sendSecurity,
        if (sendOnboard != null) 'sendOnboard': sendOnboard,
        if (sendDaily != null) 'sendDaily': sendDaily,
        if (sendMonthly != null) 'sendMonthly': sendMonthly,
        if (whatsappTo != null && whatsappTo.isNotEmpty) 'whatsappTo': whatsappTo,
        if (displayName != null && displayName.isNotEmpty) 'displayName': displayName,
        if (reportScope != null) 'reportScope': reportScope,
        if (machineNo != null) 'machineNo': machineNo,
      });

  Future<Map<String, dynamic>> waPreviewReport({
    required String shopKey,
    String kind = 'daily',
    String? dateKey,
    String? monthKey,
  }) async {
    final body = await _decode(
      await _client.get(
        _uri('/api/v1/wa/preview-report', {
          'shopKey': shopKey,
          'kind': kind,
          if (dateKey != null && dateKey.isNotEmpty) 'dateKey': dateKey,
          if (monthKey != null && monthKey.isNotEmpty) 'monthKey': monthKey,
        }),
        headers: _headers,
      ),
    );
    return body;
  }

  Future<Map<String, dynamic>> waReportSettings() async {
    final res = await _client.get(_uri('/api/v1/wa/report-settings'), headers: _headers);
    return _decode(res);
  }

  Future<Map<String, dynamic>> waPatchReportSettings({
    bool? enabled,
    bool? sendEnabled,
    bool? sendDaily,
    bool? sendMonthly,
    int? hour,
    String? timeZone,
  }) =>
      _patch('/api/v1/wa/report-settings', {
        if (enabled != null) 'enabled': enabled,
        if (sendEnabled != null) 'sendEnabled': sendEnabled,
        if (sendDaily != null) 'sendDaily': sendDaily,
        if (sendMonthly != null) 'sendMonthly': sendMonthly,
        if (hour != null) 'hour': hour,
        if (timeZone != null && timeZone.isNotEmpty) 'timeZone': timeZone,
      });

  Future<Map<String, dynamic>> waSendReport({
    String kind = 'daily',
    String? shopKey,
    String? dateKey,
    String? monthKey,
  }) =>
      _post('/api/v1/wa/send-report', {
        'kind': kind,
        if (shopKey != null && shopKey.isNotEmpty) 'shopKey': shopKey,
        if (dateKey != null && dateKey.isNotEmpty) 'dateKey': dateKey,
        if (monthKey != null && monthKey.isNotEmpty) 'monthKey': monthKey,
      });

  Future<({List<String> income, List<String> expense})> cashbookCategoryCodes() async {
    final res = await _client.get(_uri('/api/v1/ops/cashbook/categories'), headers: _headers);
    final body = await _decode(res);
    List<String> asCodes(dynamic v) {
      if (v is! List) return const [];
      return v.map((e) => '$e').where((s) => s.isNotEmpty).toList(growable: false);
    }

    return (income: asCodes(body['income']), expense: asCodes(body['expense']));
  }

  Future<Map<String, dynamic>> cashbookSummary({String? from, String? to}) async {
    final res = await _client.get(
      _uri('/api/v1/ops/cashbook/summary', {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
      }),
      headers: _headers,
    );
    return _decode(res);
  }

  Future<List<Map<String, dynamic>>> cashbookList({
    String? kind,
    String? category,
    String? from,
    String? to,
    String? q,
    bool includeVoided = false,
    int limit = 150,
  }) =>
      _rows(
        '/api/v1/ops/cashbook',
        {
          'limit': '$limit',
          if (kind != null && kind.isNotEmpty) 'kind': kind,
          if (category != null && category.isNotEmpty) 'category': category,
          if (from != null && from.isNotEmpty) 'from': from,
          if (to != null && to.isNotEmpty) 'to': to,
          if (q != null && q.isNotEmpty) 'q': q,
          if (includeVoided) 'includeVoided': '1',
        },
        'rows',
      );

  Future<Map<String, dynamic>> cashbookCreate({
    required String kind,
    required String category,
    String? itemName,
    String? qty,
    String? unitPrice,
    String? amount,
    String? paymentMethod,
    String? businessDate,
    String? merchantPhone,
    String? merchantName,
    String? note,
    String? inventoryId,
  }) =>
      _post('/api/v1/ops/cashbook', {
        'kind': kind,
        'category': category,
        if (itemName != null && itemName.isNotEmpty) 'itemName': itemName,
        if (qty != null && qty.isNotEmpty) 'qty': qty,
        if (unitPrice != null && unitPrice.isNotEmpty) 'unitPrice': unitPrice,
        if (amount != null && amount.isNotEmpty) 'amount': amount,
        if (paymentMethod != null && paymentMethod.isNotEmpty) 'paymentMethod': paymentMethod,
        if (businessDate != null && businessDate.isNotEmpty) 'businessDate': businessDate,
        if (merchantPhone != null && merchantPhone.isNotEmpty) 'merchantPhone': merchantPhone,
        if (merchantName != null && merchantName.isNotEmpty) 'merchantName': merchantName,
        if (note != null && note.isNotEmpty) 'note': note,
        if (inventoryId != null && inventoryId.isNotEmpty) 'inventoryId': inventoryId,
      });

  Future<Map<String, dynamic>> cashbookUpdate(
    String id, {
    String? kind,
    String? category,
    String? itemName,
    String? qty,
    String? unitPrice,
    String? amount,
    String? paymentMethod,
    String? businessDate,
    String? merchantPhone,
    String? merchantName,
    String? note,
  }) =>
      _post('/api/v1/ops/cashbook/${Uri.encodeComponent(id)}/update', {
        if (kind != null && kind.isNotEmpty) 'kind': kind,
        if (category != null && category.isNotEmpty) 'category': category,
        if (itemName != null && itemName.isNotEmpty) 'itemName': itemName,
        if (qty != null && qty.isNotEmpty) 'qty': qty,
        if (unitPrice != null && unitPrice.isNotEmpty) 'unitPrice': unitPrice,
        if (amount != null && amount.isNotEmpty) 'amount': amount,
        if (paymentMethod != null && paymentMethod.isNotEmpty) 'paymentMethod': paymentMethod,
        if (businessDate != null && businessDate.isNotEmpty) 'businessDate': businessDate,
        if (merchantPhone != null && merchantPhone.isNotEmpty) 'merchantPhone': merchantPhone,
        if (merchantName != null && merchantName.isNotEmpty) 'merchantName': merchantName,
        if (note != null && note.isNotEmpty) 'note': note,
      });

  Future<Map<String, dynamic>> cashbookVoid(String id) =>
      _post('/api/v1/ops/cashbook/${Uri.encodeComponent(id)}/void', const {});

  Future<List<Map<String, dynamic>>> inventoryList() => _rows('/api/v1/ops/inventory', const {}, 'items');

  Future<List<Map<String, dynamic>>> inventoryLog(String id) =>
      _rows('/api/v1/ops/inventory/${Uri.encodeComponent(id)}/log', const {}, 'rows');

  Future<Map<String, dynamic>> inventoryCreate({
    required String name,
    String? sku,
    String? productCode,
    String? category,
    String? qty,
    String? unitCost,
    String? unitPrice,
    String? note,
  }) =>
      _post('/api/v1/ops/inventory', {
        'name': name,
        if (sku != null && sku.isNotEmpty) 'sku': sku,
        if (productCode != null && productCode.isNotEmpty) 'productCode': productCode,
        if (category != null && category.isNotEmpty) 'category': category,
        if (qty != null && qty.isNotEmpty) 'qty': qty,
        if (unitCost != null && unitCost.isNotEmpty) 'unitCost': unitCost,
        if (unitPrice != null && unitPrice.isNotEmpty) 'unitPrice': unitPrice,
        if (note != null && note.isNotEmpty) 'note': note,
      });

  Future<Map<String, dynamic>> inventoryUpdate(
    String id, {
    String? name,
    String? sku,
    String? productCode,
    String? category,
    String? unitCost,
    String? unitPrice,
    String? note,
  }) =>
      _post('/api/v1/ops/inventory/${Uri.encodeComponent(id)}/update', {
        if (name != null && name.isNotEmpty) 'name': name,
        if (sku != null && sku.isNotEmpty) 'sku': sku,
        if (productCode != null && productCode.isNotEmpty) 'productCode': productCode,
        if (category != null && category.isNotEmpty) 'category': category,
        if (unitCost != null && unitCost.isNotEmpty) 'unitCost': unitCost,
        if (unitPrice != null && unitPrice.isNotEmpty) 'unitPrice': unitPrice,
        if (note != null && note.isNotEmpty) 'note': note,
      });

  Future<Map<String, dynamic>> inventoryAdjust(String id, {required String delta, String? reason}) =>
      _post('/api/v1/ops/inventory/${Uri.encodeComponent(id)}/adjust', {
        'delta': delta,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      });

  Future<Map<String, dynamic>> inventorySell({
    required List<Map<String, dynamic>> items,
    String? paymentMethod,
    String? businessDate,
    String? merchantPhone,
    String? merchantName,
    String? note,
  }) =>
      _post('/api/v1/ops/inventory/sell', {
        'items': items,
        if (paymentMethod != null && paymentMethod.isNotEmpty) 'paymentMethod': paymentMethod,
        if (businessDate != null && businessDate.isNotEmpty) 'businessDate': businessDate,
        if (merchantPhone != null && merchantPhone.isNotEmpty) 'merchantPhone': merchantPhone,
        if (merchantName != null && merchantName.isNotEmpty) 'merchantName': merchantName,
        if (note != null && note.isNotEmpty) 'note': note,
      });

  Future<Map<String, dynamic>> inventoryPurchase({
    required List<Map<String, dynamic>> items,
    String? paymentMethod,
    String? businessDate,
    String? merchantPhone,
    String? merchantName,
    String? note,
  }) =>
      _post('/api/v1/ops/inventory/purchase', {
        'items': items,
        if (paymentMethod != null && paymentMethod.isNotEmpty) 'paymentMethod': paymentMethod,
        if (businessDate != null && businessDate.isNotEmpty) 'businessDate': businessDate,
        if (merchantPhone != null && merchantPhone.isNotEmpty) 'merchantPhone': merchantPhone,
        if (merchantName != null && merchantName.isNotEmpty) 'merchantName': merchantName,
        if (note != null && note.isNotEmpty) 'note': note,
      });

  Future<Map<String, dynamic>> inventoryDelete(String id) =>
      _post('/api/v1/ops/inventory/${Uri.encodeComponent(id)}/delete', const {});

  Future<List<Map<String, dynamic>>> errorCodes() => _rows('/api/v1/errors/codes', const {}, 'codes');

  Future<Map<String, dynamic>> changeMyPassword({required String password, required String oldPassword}) =>
      _post('/api/v1/me/password', {'password': password, 'oldPassword': oldPassword});

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final res = await _req(
      _client.post(_uri(path), headers: _headers, body: jsonEncode(body)),
      timeout: _timeoutWrite,
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> _patch(String path, Map<String, dynamic> body) async {
    final res = await _req(
      _client.patch(_uri(path), headers: _headers, body: jsonEncode(body)),
      timeout: _timeoutWrite,
    );
    return _decode(res);
  }

  Future<List<Map<String, dynamic>>> _rows(
    String path,
    Map<String, String> query,
    String key,
  ) async {
    final res = await _req(_client.get(_uri(path, query.isEmpty ? null : query), headers: _headers));
    final body = await _decode(res);
    final raw = body[key];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList(growable: false);
  }

  void dispose() => _client.close();
}
