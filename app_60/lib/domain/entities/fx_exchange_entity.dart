enum FxExchangeSyncStatus { pending, synced, failed }

enum FxExchangeEventType { exchange, refund }

class FxExchangeEntity {
  final String id;
  final FxExchangeEventType eventType;
  final String? originalExchangeId;
  final String deviceId;
  final String userId;
  final String businessDate;
  final String fromCurrency;
  final double fromAmount;
  final String toCurrency;
  final double toAmount;
  final double? fromRateToLak;
  final double? toRateToLak;
  final String rateSource;
  final String? note;
  final String? reason;
  final DateTime createdAt;
  final FxExchangeSyncStatus syncStatus;
  final DateTime? uploadedAt;

  const FxExchangeEntity({
    required this.id,
    required this.deviceId,
    required this.userId,
    required this.businessDate,
    required this.fromCurrency,
    required this.fromAmount,
    required this.toCurrency,
    required this.toAmount,
    required this.rateSource,
    required this.createdAt,
    required this.syncStatus,
    this.eventType = FxExchangeEventType.exchange,
    this.originalExchangeId,
    this.fromRateToLak,
    this.toRateToLak,
    this.note,
    this.reason,
    this.uploadedAt,
  });

  bool get isRefund => eventType == FxExchangeEventType.refund;
}
