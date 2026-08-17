import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

/// Local-only credential bundle for known devices (never sent to the server).
class LocalAuthCredentials {
  const LocalAuthCredentials({
    required this.phone,
    required this.deviceId,
    required this.salt,
    required this.passwordHash,
  });

  final String phone;
  final String deviceId;
  final String salt;
  final String passwordHash;

  factory LocalAuthCredentials.create({
    required String phone,
    required String deviceId,
    required String password,
  }) {
    final salt = const Uuid().v4();
    return LocalAuthCredentials(
      phone: phone.trim(),
      deviceId: deviceId,
      salt: salt,
      passwordHash: hashLocalPassword(password, salt),
    );
  }

  factory LocalAuthCredentials.fromJson(Map<String, dynamic> json) {
    return LocalAuthCredentials(
      phone: json['phone'] as String,
      deviceId: json['deviceId'] as String,
      salt: json['salt'] as String,
      passwordHash: json['passwordHash'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'phone': phone,
      'deviceId': deviceId,
      'salt': salt,
      'passwordHash': passwordHash,
    };
  }

  bool matches({
    required String phone,
    required String password,
    required String deviceId,
  }) {
    if (this.deviceId != deviceId) {
      return false;
    }
    if (!samePhone(phone)) {
      return false;
    }
    return passwordHash == hashLocalPassword(password, salt);
  }

  /// True when [phone] is the same account identity as this credential.
  bool samePhone(String phone) => phonesEqual(this.phone, phone);

  LocalAuthCredentials withPassword(String password) {
    return LocalAuthCredentials(
      phone: phone,
      deviceId: deviceId,
      salt: salt,
      passwordHash: hashLocalPassword(password, salt),
    );
  }

  static String hashLocalPassword(String password, String salt) {
    return sha256.convert(utf8.encode('$salt:$password')).toString();
  }

  static bool phonesEqual(String left, String right) {
    String normalize(String value) {
      final raw = value.trim();
      final phone = raw.replaceAll(RegExp(r'[^\d+]'), '');
      if (phone.replaceAll('+', '').length >= 6) {
        return phone;
      }
      return raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    }

    return normalize(left) == normalize(right);
  }
}

class DeviceAuthLockState {
  const DeviceAuthLockState({
    required this.deviceId,
    required this.status,
    required this.failCount,
    this.lockedAt,
    this.unlockRequestPending = false,
    this.hideSignIn = false,
    this.nonP9 = false,
  });

  final String deviceId;
  final String status;
  final int failCount;
  final DateTime? lockedAt;
  final bool unlockRequestPending;
  final bool hideSignIn;
  final bool nonP9;

  bool get isLocked => status == 'locked';
}
