import 'package:equatable/equatable.dart';

enum CommissionMode {
  inherit,
  percent,
  fixed;

  String get jsonValue => switch (this) {
        CommissionMode.inherit => 'inherit',
        CommissionMode.percent => 'percent',
        CommissionMode.fixed => 'fixed',
      };

  static CommissionMode fromJson(String? value) => switch (value) {
        'percent' => CommissionMode.percent,
        'fixed' => CommissionMode.fixed,
        _ => CommissionMode.inherit,
      };
}

class TechnicianStoreSettings extends Equatable {
  final CommissionMode defaultMode;
  final double defaultRate;
  final double requestBonus;

  const TechnicianStoreSettings({
    this.defaultMode = CommissionMode.percent,
    this.defaultRate = 30.0,
    this.requestBonus = 0.0,
  });

  TechnicianStoreSettings copyWith({
    CommissionMode? defaultMode,
    double? defaultRate,
    double? requestBonus,
  }) {
    return TechnicianStoreSettings(
      defaultMode: defaultMode ?? this.defaultMode,
      defaultRate: defaultRate ?? this.defaultRate,
      requestBonus: requestBonus ?? this.requestBonus,
    );
  }

  @override
  List<Object?> get props => [defaultMode, defaultRate, requestBonus];
}

class TechnicianEntity extends Equatable {
  final String id;
  final String techNo;
  final String name;
  final String? phone;
  final CommissionMode commissionMode;
  final double? rateValue;
  final bool isActive;
  final DateTime createdAt;

  const TechnicianEntity({
    required this.id,
    required this.techNo,
    required this.name,
    this.phone,
    this.commissionMode = CommissionMode.inherit,
    this.rateValue,
    this.isActive = true,
    required this.createdAt,
  });

  TechnicianEntity copyWith({
    String? id,
    String? techNo,
    String? name,
    String? phone,
    CommissionMode? commissionMode,
    double? rateValue,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return TechnicianEntity(
      id: id ?? this.id,
      techNo: techNo ?? this.techNo,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      commissionMode: commissionMode ?? this.commissionMode,
      rateValue: rateValue ?? this.rateValue,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Calculates the commission amount for a given service price and service type.
  double calculateCommission({
    required double servicePrice,
    required bool isRequest,
    required TechnicianStoreSettings storeSettings,
  }) {
    final mode = commissionMode == CommissionMode.inherit
        ? storeSettings.defaultMode
        : commissionMode;
    final rate = (commissionMode == CommissionMode.inherit
            ? storeSettings.defaultRate
            : (rateValue ?? storeSettings.defaultRate));

    double baseCommission = 0;
    if (mode == CommissionMode.percent) {
      baseCommission = (servicePrice * (rate / 100.0)).roundToDouble();
    } else {
      baseCommission = rate;
    }

    if (isRequest && storeSettings.requestBonus > 0) {
      baseCommission += storeSettings.requestBonus;
    }

    return baseCommission;
  }

  @override
  List<Object?> get props => [
        id,
        techNo,
        name,
        phone,
        commissionMode,
        rateValue,
        isActive,
        createdAt,
      ];
}
