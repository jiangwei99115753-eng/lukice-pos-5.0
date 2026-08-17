import 'package:equatable/equatable.dart';

class BillingSnapshotEntity extends Equatable {
  final String status;
  final String expiresAt;
  final int daysLeft;
  /// Copied from server AdminConfig so offline devices can recompute grace end.
  final int graceDays;
  final bool isOperator;
  final bool exempt;
  final bool allowsPos;
  final bool allowsMenu;
  final double totalPaid;
  final bool untracked;

  const BillingSnapshotEntity({
    this.status = 'active',
    this.expiresAt = '',
    this.daysLeft = 0,
    this.graceDays = 3,
    this.isOperator = false,
    this.exempt = false,
    this.allowsPos = true,
    this.allowsMenu = true,
    this.totalPaid = 0,
    this.untracked = false,
  });

  /// Local wall-clock check (ignores cached allowsPos when expiresAt is present).
  bool allowsAccessAt([DateTime? now]) {
    if (exempt) {
      return true;
    }
    if (untracked && expiresAt.trim().isEmpty) {
      return true;
    }

    final n = (now ?? DateTime.now()).toUtc();
    final exp = DateTime.tryParse(expiresAt)?.toUtc();
    if (exp == null) {
      return allowsPos && allowsMenu;
    }
    final grace = graceDays < 0 ? 0 : graceDays;
    final graceEnd = exp.add(Duration(days: grace));
    return !n.isAfter(graceEnd);
  }

  /// Hard block for POS / menu / expenses (local time + grace).
  bool get isExpiredHard => !allowsAccessAt();

  factory BillingSnapshotEntity.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const BillingSnapshotEntity();
    }
    return BillingSnapshotEntity(
      status: json['status'] as String? ?? 'active',
      expiresAt: json['expiresAt'] as String? ?? '',
      daysLeft: (json['daysLeft'] as num?)?.toInt() ?? 0,
      graceDays: (json['graceDays'] as num?)?.toInt() ?? 3,
      isOperator: json['isOperator'] == true,
      exempt: json['exempt'] == true,
      allowsPos: json['allowsPos'] != false,
      allowsMenu: json['allowsMenu'] != false,
      totalPaid: (json['totalPaid'] as num?)?.toDouble() ?? 0,
      untracked: json['untracked'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'expiresAt': expiresAt,
      'daysLeft': daysLeft,
      'graceDays': graceDays,
      'isOperator': isOperator,
      'exempt': exempt,
      'allowsPos': allowsPos,
      'allowsMenu': allowsMenu,
      'totalPaid': totalPaid,
      'untracked': untracked,
    };
  }

  @override
  List<Object?> get props => [
        status,
        expiresAt,
        daysLeft,
        graceDays,
        isOperator,
        exempt,
        allowsPos,
        allowsMenu,
        totalPaid,
        untracked,
      ];
}
