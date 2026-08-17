import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/billing_snapshot_entity.dart';
import '../../../domain/entities/device_registration_entity.dart';
import '../interfaces/auth_datasource.dart';
import '../../models/app_user_model.dart';
import '../../models/auth_session_model.dart';
import '../../models/device_profile_model.dart';
import '../../models/device_registration_model.dart';
import '../../models/local_auth_credentials.dart';

class AuthLocalDatasourceImpl implements AuthLocalDatasource {
  static const _tokenKey = 'lukice_auth_token';
  static const _credentialsKey = 'lukice_local_credentials';

  final Database _database;
  final FlutterSecureStorage _secureStorage;

  AuthLocalDatasourceImpl({
    required Database database,
    required FlutterSecureStorage secureStorage,
  })  : _database = database,
        _secureStorage = secureStorage;

  @override
  Future<AuthSessionModel?> getSession() async {
    final token = await _secureStorage.read(key: _tokenKey);
    final rows = await _database.query('AuthSession', where: 'id = ?', whereArgs: [1], limit: 1);

    if (token == null || rows.isEmpty) {
      return null;
    }

    final row = rows.first;
    final billingRaw = row['billingJson'] as String? ?? '';
    BillingSnapshotEntity billing = const BillingSnapshotEntity();
    if (billingRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(billingRaw);
        if (decoded is Map<String, dynamic>) {
          billing = BillingSnapshotEntity.fromJson(decoded);
        } else if (decoded is Map) {
          billing = BillingSnapshotEntity.fromJson(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {
        billing = const BillingSnapshotEntity();
      }
    }

    String companyDisplayName = '';
    String companyPhone = '';
    String companyId = '';
    int? machineNo;
    String machineLabel = '';
    var isPrimaryDevice = false;
    var canDownloadFullReport = false;
    var needsFullReportFeature = false;
    final companyRaw = row['companySessionJson'] as String? ?? '';
    if (companyRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(companyRaw);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          companyDisplayName = map['companyDisplayName'] as String? ?? '';
          companyPhone = map['companyPhone'] as String? ?? '';
          companyId = map['companyId'] as String? ?? '';
          final machineRaw = map['machineNo'];
          if (machineRaw is int) {
            machineNo = machineRaw;
          } else if (machineRaw != null) {
            machineNo = int.tryParse(machineRaw.toString());
          }
          machineLabel = map['machineLabel'] as String? ?? '';
          isPrimaryDevice = map['isPrimaryDevice'] == true ||
              map['isPrimaryDevice']?.toString().toLowerCase() == 'true';
          canDownloadFullReport = map['canDownloadFullReport'] == true ||
              map['canDownloadFullReport']?.toString().toLowerCase() == 'true';
          needsFullReportFeature = map['needsFullReportFeature'] == true ||
              map['needsFullReportFeature']?.toString().toLowerCase() == 'true';
        }
      } catch (_) {}
    }

    return AuthSessionModel(
      token: token,
      user: AppUserModel.fromJson(jsonDecode(row['userJson'] as String) as Map<String, dynamic>),
      device: DeviceProfileModel.fromJson(jsonDecode(row['deviceJson'] as String) as Map<String, dynamic>),
      lastValidatedAt: DateTime.parse(row['lastValidatedAt'] as String).toUtc(),
      expiresAt: DateTime.parse(row['expiresAt'] as String).toUtc(),
      supportWhatsapp: row['supportWhatsapp'] as String? ?? '',
      merchantName: row['merchantName'] as String? ?? '',
      merchantPhone: row['merchantPhone'] as String? ?? '',
      companyDisplayName: companyDisplayName,
      companyPhone: companyPhone,
      companyId: companyId,
      machineNo: machineNo,
      machineLabel: machineLabel,
      isPrimaryDevice: isPrimaryDevice,
      canDownloadFullReport: canDownloadFullReport,
      needsFullReportFeature: needsFullReportFeature,
      billing: billing,
    );
  }

  @override
  Future<void> saveSession(AuthSessionModel session) async {
    await _secureStorage.write(key: _tokenKey, value: session.token);
    final companySessionJson = jsonEncode({
      'companyDisplayName': session.companyDisplayName,
      'companyPhone': session.companyPhone,
      'companyId': session.companyId,
      'machineNo': session.machineNo,
      'machineLabel': session.machineLabel,
      'isPrimaryDevice': session.isPrimaryDevice,
      'canDownloadFullReport': session.canDownloadFullReport,
      'needsFullReportFeature': session.needsFullReportFeature,
    });
    await _database.transaction((transaction) async {
      await transaction.insert(
        'AuthSession',
        {
          'id': 1,
          'userJson': jsonEncode(AppUserModel.fromEntity(session.user).toJson()),
          'deviceJson': jsonEncode(DeviceProfileModel.fromEntity(session.device).toJson()),
          'lastValidatedAt': session.lastValidatedAt.toUtc().toIso8601String(),
          'expiresAt': session.expiresAt.toUtc().toIso8601String(),
          'supportWhatsapp': session.supportWhatsapp,
          'merchantName': session.merchantName,
          'merchantPhone': session.merchantPhone,
          'billingJson': jsonEncode(session.billing.toJson()),
          'companySessionJson': companySessionJson,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await transaction.delete('PendingRegistration');
    });
  }

  @override
  Future<void> clearSession() async {
    await _secureStorage.delete(key: _tokenKey);
    await _database.delete('AuthSession');
  }

  @override
  Future<DeviceRegistrationModel?> getPendingRegistration() async {
    final rows = await _database.query('PendingRegistration', where: 'id = ?', whereArgs: [1], limit: 1);
    if (rows.isEmpty) {
      return null;
    }

    final row = rows.first;
    return DeviceRegistrationModel(
      registrationId: row['registrationId'] as String,
      phone: row['phone'] as String,
      deviceId: row['deviceId'] as String,
      status: DeviceApprovalStatus.fromJson(row['status'] as String),
      message: row['message'] as String?,
    );
  }

  @override
  Future<void> savePendingRegistration(DeviceRegistrationModel registration) async {
    await _database.insert(
      'PendingRegistration',
      {
        'id': 1,
        'registrationId': registration.registrationId,
        'phone': registration.phone,
        'deviceId': registration.deviceId,
        'status': registration.status.name,
        'message': registration.message,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> clearPendingRegistration() async {
    await _database.delete('PendingRegistration');
  }

  @override
  Future<LocalAuthCredentials?> getLocalCredentials() async {
    final raw = await _secureStorage.read(key: _credentialsKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) {
        return null;
      }
      return LocalAuthCredentials.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveLocalCredentials(LocalAuthCredentials credentials) async {
    await _secureStorage.write(
      key: _credentialsKey,
      value: jsonEncode(credentials.toJson()),
    );
  }

  @override
  Future<void> clearLocalCredentials() async {
    await _secureStorage.delete(key: _credentialsKey);
  }

  @override
  Future<DeviceAuthLockState?> getDeviceAuthLock() async {
    final rows = await _database.query('DeviceAuthLock', where: 'id = ?', whereArgs: [1], limit: 1);
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.first;
    final lockedAtRaw = row['lockedAt'] as String?;
    final rawStatus = row['status'] as String;
    final pending = rawStatus == 'locked_pending';
    final nonP9 = rawStatus == 'locked_nonp9';
    final locked = pending || nonP9 || rawStatus == 'locked';
    return DeviceAuthLockState(
      deviceId: row['deviceId'] as String,
      status: locked ? 'locked' : rawStatus,
      failCount: row['failCount'] as int? ?? 0,
      lockedAt: lockedAtRaw == null || lockedAtRaw.isEmpty
          ? null
          : DateTime.tryParse(lockedAtRaw)?.toUtc(),
      unlockRequestPending: pending,
      hideSignIn: nonP9,
      nonP9: nonP9,
    );
  }

  @override
  Future<void> saveDeviceAuthLock(DeviceAuthLockState lock) async {
    final status = !lock.isLocked
        ? 'open'
        : lock.hideSignIn || lock.nonP9
            ? 'locked_nonp9'
            : lock.unlockRequestPending
                ? 'locked_pending'
                : 'locked';
    await _database.insert(
      'DeviceAuthLock',
      {
        'id': 1,
        'deviceId': lock.deviceId,
        'status': status,
        'failCount': lock.failCount,
        'lockedAt': lock.lockedAt?.toUtc().toIso8601String(),
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> clearDeviceAuthLock() async {
    await _database.delete('DeviceAuthLock');
  }
}
