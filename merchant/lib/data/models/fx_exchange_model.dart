import '../../domain/entities/fx_exchange_entity.dart';

class FxExchangeModel extends FxExchangeEntity {
  const FxExchangeModel({
    required super.id,
    required super.deviceId,
    required super.userId,
    required super.businessDate,
    required super.fromCurrency,
    required super.fromAmount,
    required super.toCurrency,
    required super.toAmount,
    required super.rateSource,
    required super.createdAt,
    required super.syncStatus,
    super.eventType,
    super.originalExchangeId,
    super.fromRateToLak,
    super.toRateToLak,
    super.note,
    super.reason,
    super.uploadedAt,
  });

  static FxExchangeEventType _parseEvent(Object? raw) {
    final value = '${raw ?? ''}'.trim().toLowerCase();
    if (value == 'refund') return FxExchangeEventType.refund;
    return FxExchangeEventType.exchange;
  }

  factory FxExchangeModel.fromJson(Map<String, dynamic> json) {
    return FxExchangeModel(
      id: json['id'] as String,
      eventType: _parseEvent(json['eventType']),
      originalExchangeId: (json['originalExchangeId'] as String?)?.trim().isEmpty == true
          ? null
          : json['originalExchangeId'] as String?,
      deviceId: json['deviceId'] as String,
      userId: json['userId'] as String,
      businessDate: json['businessDate'] as String,
      fromCurrency: (json['fromCurrency'] as String).toUpperCase(),
      fromAmount: (json['fromAmount'] as num).toDouble(),
      toCurrency: (json['toCurrency'] as String).toUpperCase(),
      toAmount: (json['toAmount'] as num).toDouble(),
      fromRateToLak: json['fromRateToLak'] == null
          ? null
          : (json['fromRateToLak'] as num).toDouble(),
      toRateToLak:
          json['toRateToLak'] == null ? null : (json['toRateToLak'] as num).toDouble(),
      rateSource: '${json['rateSource'] ?? 'unknown'}',
      note: (json['note'] as String?)?.trim().isEmpty == true
          ? null
          : json['note'] as String?,
      reason: (json['reason'] as String?)?.trim().isEmpty == true
          ? null
          : json['reason'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
      syncStatus: FxExchangeSyncStatus.values.byName(
        json['syncStatus'] as String? ?? FxExchangeSyncStatus.pending.name,
      ),
      uploadedAt: json['uploadedAt'] == null
          ? null
          : DateTime.tryParse(json['uploadedAt'] as String)?.toUtc(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'eventType': eventType.name,
        'originalExchangeId': originalExchangeId,
        'deviceId': deviceId,
        'userId': userId,
        'businessDate': businessDate,
        'fromCurrency': fromCurrency,
        'fromAmount': fromAmount,
        'toCurrency': toCurrency,
        'toAmount': toAmount,
        'fromRateToLak': fromRateToLak,
        'toRateToLak': toRateToLak,
        'rateSource': rateSource,
        'note': note,
        'reason': reason,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'syncStatus': syncStatus.name,
        'uploadedAt': uploadedAt?.toUtc().toIso8601String(),
      };

  factory FxExchangeModel.fromRow(Map<String, Object?> row) {
    return FxExchangeModel(
      id: row['id'] as String,
      eventType: _parseEvent(row['eventType']),
      originalExchangeId: row['originalExchangeId'] as String?,
      deviceId: row['deviceId'] as String,
      userId: row['userId'] as String,
      businessDate: row['businessDate'] as String,
      fromCurrency: row['fromCurrency'] as String,
      fromAmount: (row['fromAmount'] as num).toDouble(),
      toCurrency: row['toCurrency'] as String,
      toAmount: (row['toAmount'] as num).toDouble(),
      fromRateToLak: row['fromRateToLak'] == null
          ? null
          : (row['fromRateToLak'] as num).toDouble(),
      toRateToLak: row['toRateToLak'] == null
          ? null
          : (row['toRateToLak'] as num).toDouble(),
      rateSource: row['rateSource'] as String? ?? 'unknown',
      note: row['note'] as String?,
      reason: row['reason'] as String?,
      createdAt: DateTime.parse(row['createdAt'] as String).toUtc(),
      syncStatus: FxExchangeSyncStatus.values.byName(
        row['syncStatus'] as String? ?? FxExchangeSyncStatus.pending.name,
      ),
      uploadedAt: row['uploadedAt'] == null
          ? null
          : DateTime.tryParse(row['uploadedAt'] as String)?.toUtc(),
    );
  }

  Map<String, Object?> toRow() => {
        'id': id,
        'eventType': eventType.name,
        'originalExchangeId': originalExchangeId,
        'deviceId': deviceId,
        'userId': userId,
        'businessDate': businessDate,
        'fromCurrency': fromCurrency,
        'fromAmount': fromAmount,
        'toCurrency': toCurrency,
        'toAmount': toAmount,
        'fromRateToLak': fromRateToLak,
        'toRateToLak': toRateToLak,
        'rateSource': rateSource,
        'note': note,
        'reason': reason,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'syncStatus': syncStatus.name,
        'uploadedAt': uploadedAt?.toUtc().toIso8601String(),
      };

  FxExchangeModel copyWith({
    FxExchangeSyncStatus? syncStatus,
    DateTime? uploadedAt,
  }) {
    return FxExchangeModel(
      id: id,
      eventType: eventType,
      originalExchangeId: originalExchangeId,
      deviceId: deviceId,
      userId: userId,
      businessDate: businessDate,
      fromCurrency: fromCurrency,
      fromAmount: fromAmount,
      toCurrency: toCurrency,
      toAmount: toAmount,
      fromRateToLak: fromRateToLak,
      toRateToLak: toRateToLak,
      rateSource: rateSource,
      note: note,
      reason: reason,
      createdAt: createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      uploadedAt: uploadedAt ?? this.uploadedAt,
    );
  }
}
