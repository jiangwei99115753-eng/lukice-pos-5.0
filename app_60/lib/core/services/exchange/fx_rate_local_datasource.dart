import 'package:sqflite/sqflite.dart';

import '../../services/database/database_service.dart';
import 'fx_currency.dart';
import 'fx_daily_rate.dart';

class FxLastDealRate {
  final FxCurrency currency;
  final double rateToLak;
  final DateTime createdAt;

  const FxLastDealRate({
    required this.currency,
    required this.rateToLak,
    required this.createdAt,
  });
}

class FxRateLocalDatasource {
  Database get _db => DatabaseService.instance.database;

  Future<FxDailyRate?> getRate({
    required String businessDate,
    required FxCurrency currency,
  }) async {
    final rows = await _db.query(
      'FxDailyRate',
      where: 'businessDate = ? AND currency = ?',
      whereArgs: [businessDate, currency.code],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FxDailyRate.fromRow(rows.first);
  }

  Future<List<FxDailyRate>> listForDate(String businessDate) async {
    final rows = await _db.query(
      'FxDailyRate',
      where: 'businessDate = ?',
      whereArgs: [businessDate],
    );
    return rows.map(FxDailyRate.fromRow).toList();
  }

  Future<void> upsert(FxDailyRate rate) async {
    await _db.insert(
      'FxDailyRate',
      rate.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertMany(Iterable<FxDailyRate> rates) async {
    final batch = _db.batch();
    for (final rate in rates) {
      batch.insert(
        'FxDailyRate',
        rate.toRow(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  /// Latest stored rate for [currency] on or before [businessDate] (any source).
  Future<FxDailyRate?> latestOnOrBefore({
    required String businessDate,
    required FxCurrency currency,
  }) async {
    final rows = await _db.query(
      'FxDailyRate',
      where: 'currency = ? AND businessDate <= ?',
      whereArgs: [currency.code, businessDate],
      orderBy: 'businessDate DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FxDailyRate.fromRow(rows.first);
  }

  /// Latest **manual** shop rate on or before [businessDate].
  Future<FxDailyRate?> latestManualOnOrBefore({
    required String businessDate,
    required FxCurrency currency,
  }) async {
    final rows = await _db.query(
      'FxDailyRate',
      where: "currency = ? AND businessDate <= ? AND lower(source) = 'manual'",
      whereArgs: [currency.code, businessDate],
      orderBy: 'businessDate DESC, updatedAt DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FxDailyRate.fromRow(rows.first);
  }

  /// Latest Google mid on or before [businessDate] (from googleRateToLak or google source).
  Future<double?> latestGoogleRateOnOrBefore({
    required String businessDate,
    required FxCurrency currency,
  }) async {
    final rows = await _db.query(
      'FxDailyRate',
      where: 'currency = ? AND businessDate <= ?',
      whereArgs: [currency.code, businessDate],
      orderBy: 'businessDate DESC',
      limit: 20,
    );
    for (final row in rows) {
      final g = row['googleRateToLak'];
      if (g is num && g > 0) return g.toDouble();
      if ((row['source'] as String?)?.toLowerCase() == 'google') {
        final mid = row['rateToLak'];
        if (mid is num && mid > 0) return mid.toDouble();
      }
    }
    return null;
  }

  /// Last completed exchange rate for [currency] (not refunds), optional shop filter.
  Future<FxLastDealRate?> latestDealRate({
    required FxCurrency currency,
    String? userId,
  }) async {
    final code = currency.code;
    final args = <Object?>[code, code];
    var where =
        "(fromCurrency = ? OR toCurrency = ?) AND lower(COALESCE(eventType,'exchange')) = 'exchange'";
    if (userId != null && userId.isNotEmpty) {
      where = 'userId = ? AND $where';
      args.insert(0, userId);
    }
    final rows = await _db.query(
      'FxExchangeLedger',
      where: where,
      whereArgs: args,
      orderBy: 'createdAt DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final from = (row['fromCurrency'] as String? ?? '').toUpperCase();
    final rate = from == code
        ? (row['fromRateToLak'] as num?)?.toDouble()
        : (row['toRateToLak'] as num?)?.toDouble();
    if (rate == null || rate <= 0) return null;
    final created =
        DateTime.tryParse(row['createdAt'] as String? ?? '')?.toLocal() ?? DateTime.now();
    return FxLastDealRate(currency: currency, rateToLak: rate, createdAt: created);
  }
}
