import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/entities/auth_session_entity.dart';
import '../../errors/app_error_codes.dart';

/// Dual local billing gate:
/// 1) wall-clock vs expiresAt + graceDays
/// 2) monotonic time anchor from past logins (blocks clock rollback)
class BillingLocalGuard {
  static const anchorKey = 'billing_wall_clock_anchor_utc';
  static const tolerance = Duration(minutes: 5);

  final SharedPreferences _prefs;

  BillingLocalGuard(this._prefs);

  DateTime? get anchorUtc {
    final raw = _prefs.getString(anchorKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return DateTime.tryParse(raw)?.toUtc();
  }

  /// Advance the device time floor using session validation time and now.
  Future<void> touch(AuthSessionEntity session, {DateTime? now}) async {
    final n = (now ?? DateTime.now()).toUtc();
    final candidates = <DateTime>[
      n,
      session.lastValidatedAt.toUtc(),
      if (anchorUtc != null) anchorUtc!,
    ];
    var max = candidates.first;
    for (final t in candidates.skip(1)) {
      if (t.isAfter(max)) {
        max = t;
      }
    }
    await _prefs.setString(anchorKey, max.toIso8601String());
  }

  /// Returns null when access is allowed; otherwise a 5-digit error code.
  String? denyReason(AuthSessionEntity session, {DateTime? now}) {
    final n = (now ?? DateTime.now()).toUtc();

    // (2) Clock rollback vs login mark + persisted anchor
    final marks = <DateTime>[
      session.lastValidatedAt.toUtc(),
      if (anchorUtc != null) anchorUtc!,
    ];
    DateTime? floor;
    for (final m in marks) {
      if (floor == null || m.isAfter(floor)) {
        floor = m;
      }
    }
    if (floor != null && n.add(tolerance).isBefore(floor)) {
      return AppErrors.billingClockTamper.code;
    }

    if (session.hasClockRollback) {
      return AppErrors.billingClockTamper.code;
    }

    // (1) Local expiry + grace
    if (!session.billing.allowsAccessAt(n)) {
      return AppErrors.subscriptionExpired.code;
    }

    return null;
  }

  bool allows(AuthSessionEntity session, {DateTime? now}) => denyReason(session, now: now) == null;
}
