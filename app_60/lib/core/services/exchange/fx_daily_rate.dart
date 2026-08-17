import 'fx_currency.dart';

class FxDailyRate {
  final String businessDate;
  final FxCurrency currency;
  /// Mid / legacy display rate (usually average of buy & sell).
  final double rateToLak;
  /// Shop buys foreign from customer (foreign → LAK). Typically lower.
  final double buyRateToLak;
  /// Shop sells foreign to customer (LAK → foreign). Typically higher.
  final double sellRateToLak;
  final FxRateSource source;
  final DateTime updatedAt;
  /// Google Finance mid for the day (reference; independent of manual).
  final double? googleRateToLak;
  final DateTime? googleUpdatedAt;

  const FxDailyRate({
    required this.businessDate,
    required this.currency,
    required this.rateToLak,
    required this.buyRateToLak,
    required this.sellRateToLak,
    required this.source,
    required this.updatedAt,
    this.googleRateToLak,
    this.googleUpdatedAt,
  });

  /// Applied teller rate for a buy/sell deal.
  double rateForBuy(bool isBuy) => isBuy ? buyRateToLak : sellRateToLak;

  static double midOf(double buy, double sell) => (buy + sell) / 2;

  Map<String, Object?> toRow() => {
        'businessDate': businessDate,
        'currency': currency.code,
        'rateToLak': rateToLak,
        'buyRateToLak': buyRateToLak,
        'sellRateToLak': sellRateToLak,
        'source': source.storage,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'googleRateToLak': googleRateToLak,
        'googleUpdatedAt': googleUpdatedAt?.toUtc().toIso8601String(),
      };

  factory FxDailyRate.fromRow(Map<String, Object?> row) {
    final mid = (row['rateToLak'] as num).toDouble();
    final buyRaw = row['buyRateToLak'];
    final sellRaw = row['sellRateToLak'];
    final buy = buyRaw is num ? buyRaw.toDouble() : mid;
    final sell = sellRaw is num ? sellRaw.toDouble() : mid;
    final gRaw = row['googleRateToLak'];
    final g = gRaw is num ? gRaw.toDouble() : null;
    return FxDailyRate(
      businessDate: row['businessDate'] as String,
      currency: FxCurrency.tryParse(row['currency'] as String?) ?? FxCurrency.usd,
      rateToLak: mid,
      buyRateToLak: buy > 0 ? buy : mid,
      sellRateToLak: sell > 0 ? sell : mid,
      source: FxRateSource.parse(row['source'] as String?),
      updatedAt: DateTime.tryParse(row['updatedAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      googleRateToLak: g != null && g > 0 ? g : null,
      googleUpdatedAt:
          DateTime.tryParse(row['googleUpdatedAt'] as String? ?? '')?.toLocal(),
    );
  }

  factory FxDailyRate.pair({
    required String businessDate,
    required FxCurrency currency,
    required double buyRateToLak,
    required double sellRateToLak,
    required FxRateSource source,
    DateTime? updatedAt,
    double? googleRateToLak,
    DateTime? googleUpdatedAt,
  }) {
    return FxDailyRate(
      businessDate: businessDate,
      currency: currency,
      rateToLak: midOf(buyRateToLak, sellRateToLak),
      buyRateToLak: buyRateToLak,
      sellRateToLak: sellRateToLak,
      source: source,
      updatedAt: updatedAt ?? DateTime.now(),
      googleRateToLak: googleRateToLak,
      googleUpdatedAt: googleUpdatedAt,
    );
  }

  FxDailyRate copyWith({
    double? buyRateToLak,
    double? sellRateToLak,
    FxRateSource? source,
    DateTime? updatedAt,
    double? googleRateToLak,
    DateTime? googleUpdatedAt,
    bool clearGoogle = false,
  }) {
    final buy = buyRateToLak ?? this.buyRateToLak;
    final sell = sellRateToLak ?? this.sellRateToLak;
    return FxDailyRate(
      businessDate: businessDate,
      currency: currency,
      rateToLak: midOf(buy, sell),
      buyRateToLak: buy,
      sellRateToLak: sell,
      source: source ?? this.source,
      updatedAt: updatedAt ?? this.updatedAt,
      googleRateToLak: clearGoogle ? null : (googleRateToLak ?? this.googleRateToLak),
      googleUpdatedAt: clearGoogle ? null : (googleUpdatedAt ?? this.googleUpdatedAt),
    );
  }
}
