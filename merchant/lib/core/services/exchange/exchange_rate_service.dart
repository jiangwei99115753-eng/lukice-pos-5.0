import 'fx_currency.dart';
import 'fx_daily_rate.dart';
import 'fx_rate_local_datasource.dart';
import 'fx_rate_remote_datasource.dart';

class FxRemoteRatesResult {
  final String businessDate;
  final int written;
  final List<String> missing;
  final String fetchedAt;

  const FxRemoteRatesResult({
    required this.businessDate,
    required this.written,
    required this.missing,
    required this.fetchedAt,
  });
}

enum FxAppliedSource {
  manual,
  deal,
  google;

  String get storage {
    switch (this) {
      case FxAppliedSource.manual:
        return 'manual';
      case FxAppliedSource.deal:
        return 'deal';
      case FxAppliedSource.google:
        return 'google';
    }
  }
}

class FxBoardEntry {
  final FxCurrency currency;
  /// Applied shop rate (last manual/deal, else Google).
  final double? rateToLak;
  final double? buyRateToLak;
  final double? sellRateToLak;
  final FxAppliedSource? appliedSource;
  final DateTime? updatedAt;
  /// Google Finance reference for today (board display).
  final double? googleRateToLak;
  final DateTime? googleUpdatedAt;

  const FxBoardEntry({
    required this.currency,
    this.rateToLak,
    this.buyRateToLak,
    this.sellRateToLak,
    this.appliedSource,
    this.updatedAt,
    this.googleRateToLak,
    this.googleUpdatedAt,
  });

  /// Legacy board still checks FxRateSource — map applied.
  FxRateSource? get source {
    switch (appliedSource) {
      case FxAppliedSource.manual:
        return FxRateSource.manual;
      case FxAppliedSource.deal:
      case FxAppliedSource.google:
        return FxRateSource.google;
      case null:
        return null;
    }
  }
}

/// Resolves effective FX rates and converts.
class ExchangeRateService {
  final FxRateLocalDatasource _local;
  final FxRateRemoteDatasource _remote;

  ExchangeRateService({
    required FxRateLocalDatasource local,
    required FxRateRemoteDatasource remote,
  })  : _local = local,
        _remote = remote;

  /// `yyyy-MM-dd` in device local calendar (devices should use Laos TZ).
  static String businessDateOf(DateTime date) {
    final local = date.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String todayBusinessDate() => businessDateOf(DateTime.now());

  /// Today 08:00 local — Google board refresh threshold.
  static DateTime todayEightAm([DateTime? now]) {
    final n = (now ?? DateTime.now()).toLocal();
    return DateTime(n.year, n.month, n.day, 8);
  }

  /// True when Google mid for [businessDate] should be pulled (past 08:00, stale/missing).
  Future<bool> needsMorningGoogleRefresh(String businessDate) async {
    final now = DateTime.now().toLocal();
    if (businessDate != todayBusinessDate()) return false;
    if (now.isBefore(todayEightAm(now))) return false;
    for (final c in FxCurrency.quoted) {
      final row = await _local.getRate(businessDate: businessDate, currency: c);
      final gAt = row?.googleUpdatedAt;
      if (row?.googleRateToLak == null || row!.googleRateToLak! <= 0) return true;
      if (gAt == null || gAt.isBefore(todayEightAm(now))) return true;
    }
    return false;
  }

  Future<List<FxBoardEntry>> loadBoard(String businessDate, {String? userId}) async {
    final out = <FxBoardEntry>[];
    for (final c in FxCurrency.quoted) {
      final day = await _local.getRate(businessDate: businessDate, currency: c);
      final google = day?.googleRateToLak ??
          await _local.latestGoogleRateOnOrBefore(businessDate: businessDate, currency: c);
      final applied = await resolveAppliedRate(
        businessDate: businessDate,
        currency: c,
        userId: userId,
        dayRow: day,
        googleMid: google,
      );
      out.add(
        FxBoardEntry(
          currency: c,
          rateToLak: applied?.rateToLak,
          buyRateToLak: applied?.buyRateToLak,
          sellRateToLak: applied?.sellRateToLak,
          appliedSource: applied?.source,
          updatedAt: applied?.updatedAt ?? day?.googleUpdatedAt,
          googleRateToLak: google,
          googleUpdatedAt: day?.googleUpdatedAt,
        ),
      );
    }
    return out;
  }

  /// Effective 1 [currency] → LAK for deals.
  /// Priority: newer of (last manual, last deal) → else Google.
  Future<FxDailyRate?> effectiveRate({
    required String businessDate,
    required FxCurrency currency,
    String? userId,
  }) async {
    if (currency == FxCurrency.lak) {
      return FxDailyRate.pair(
        businessDate: businessDate,
        currency: FxCurrency.lak,
        buyRateToLak: 1,
        sellRateToLak: 1,
        source: FxRateSource.manual,
      );
    }
    final day = await _local.getRate(businessDate: businessDate, currency: currency);
    final google = day?.googleRateToLak ??
        await _local.latestGoogleRateOnOrBefore(businessDate: businessDate, currency: currency);
    final applied = await resolveAppliedRate(
      businessDate: businessDate,
      currency: currency,
      userId: userId,
      dayRow: day,
      googleMid: google,
    );
    if (applied == null) return null;
    return FxDailyRate.pair(
      businessDate: businessDate,
      currency: currency,
      buyRateToLak: applied.buyRateToLak,
      sellRateToLak: applied.sellRateToLak,
      source: applied.source == FxAppliedSource.manual
          ? FxRateSource.manual
          : FxRateSource.google,
      updatedAt: applied.updatedAt,
      googleRateToLak: google,
      googleUpdatedAt: day?.googleUpdatedAt,
    );
  }

  Future<({
    double buyRateToLak,
    double sellRateToLak,
    double rateToLak,
    FxAppliedSource source,
    DateTime updatedAt,
  })?> resolveAppliedRate({
    required String businessDate,
    required FxCurrency currency,
    String? userId,
    FxDailyRate? dayRow,
    double? googleMid,
  }) async {
    final manual = dayRow?.source == FxRateSource.manual
        ? dayRow
        : await _local.latestManualOnOrBefore(businessDate: businessDate, currency: currency);
    final deal = await _local.latestDealRate(currency: currency, userId: userId);

    DateTime? manualAt = manual?.updatedAt;
    DateTime? dealAt = deal?.createdAt;

    if (manual != null && deal != null) {
      if (!dealAt!.isBefore(manualAt!)) {
        final r = deal.rateToLak;
        return (
          buyRateToLak: r,
          sellRateToLak: r,
          rateToLak: r,
          source: FxAppliedSource.deal,
          updatedAt: dealAt,
        );
      }
      return (
        buyRateToLak: manual.buyRateToLak,
        sellRateToLak: manual.sellRateToLak,
        rateToLak: manual.rateToLak,
        source: FxAppliedSource.manual,
        updatedAt: manualAt,
      );
    }
    if (manual != null) {
      return (
        buyRateToLak: manual.buyRateToLak,
        sellRateToLak: manual.sellRateToLak,
        rateToLak: manual.rateToLak,
        source: FxAppliedSource.manual,
        updatedAt: manualAt ?? DateTime.now(),
      );
    }
    if (deal != null) {
      final r = deal.rateToLak;
      return (
        buyRateToLak: r,
        sellRateToLak: r,
        rateToLak: r,
        source: FxAppliedSource.deal,
        updatedAt: dealAt ?? DateTime.now(),
      );
    }
    final g = googleMid;
    if (g != null && g > 0) {
      return (
        buyRateToLak: g,
        sellRateToLak: g,
        rateToLak: g,
        source: FxAppliedSource.google,
        updatedAt: dayRow?.googleUpdatedAt ?? DateTime.now(),
      );
    }
    return null;
  }

  Future<void> saveManualRate({
    required String businessDate,
    required FxCurrency currency,
    required double buyRateToLak,
    required double sellRateToLak,
  }) async {
    if (currency == FxCurrency.lak) {
      throw ArgumentError('LAK is the base currency.');
    }
    if (buyRateToLak <= 0 || !buyRateToLak.isFinite) {
      throw ArgumentError('Buy rate must be a positive number.');
    }
    if (sellRateToLak <= 0 || !sellRateToLak.isFinite) {
      throw ArgumentError('Sell rate must be a positive number.');
    }
    final existing = await _local.getRate(businessDate: businessDate, currency: currency);
    final rate = FxDailyRate.pair(
      businessDate: businessDate,
      currency: currency,
      buyRateToLak: buyRateToLak,
      sellRateToLak: sellRateToLak,
      source: FxRateSource.manual,
      googleRateToLak: existing?.googleRateToLak,
      googleUpdatedAt: existing?.googleUpdatedAt,
    );
    await _local.upsert(rate);
    // Keep USDT google mid in sync when editing USD; don't wipe USDT manual.
    if (currency == FxCurrency.usd) {
      final usdt = await _local.getRate(
        businessDate: businessDate,
        currency: FxCurrency.usdt,
      );
      final g = existing?.googleRateToLak ?? buyRateToLak;
      if (usdt == null || usdt.source != FxRateSource.manual) {
        await _local.upsert(
          FxDailyRate.pair(
            businessDate: businessDate,
            currency: FxCurrency.usdt,
            buyRateToLak: buyRateToLak,
            sellRateToLak: sellRateToLak,
            source: FxRateSource.google,
            googleRateToLak: g,
            googleUpdatedAt: existing?.googleUpdatedAt ?? DateTime.now(),
          ),
        );
      } else {
        await _local.upsert(
          usdt.copyWith(
            googleRateToLak: g,
            googleUpdatedAt: existing?.googleUpdatedAt ?? usdt.googleUpdatedAt,
          ),
        );
      }
    }
  }

  /// Refresh Google mids into [googleRateToLak]. Does not overwrite manual buy/sell.
  /// If the day has no manual row, also seeds buy/sell = Google for display/fallback.
  Future<FxRemoteRatesResult> refreshGoogle({
    required String token,
    String? businessDate,
  }) async {
    final remote = await _remote.fetchGoogleRates(token: token);
    final date = (businessDate != null && businessDate.isNotEmpty)
        ? businessDate
        : (remote.businessDate.isNotEmpty ? remote.businessDate : todayBusinessDate());

    final now = DateTime.now();
    final toWrite = <FxDailyRate>[];
    for (final entry in remote.rates.entries) {
      final currency = FxCurrency.tryParse(entry.key);
      if (currency == null || currency == FxCurrency.lak) continue;

      final mid = _normalizeLakRate(entry.value);
      if (!mid.isFinite || mid <= 0) continue;

      final existing = await _local.getRate(businessDate: date, currency: currency);
      if (existing?.source == FxRateSource.manual) {
        toWrite.add(
          existing!.copyWith(
            googleRateToLak: mid,
            googleUpdatedAt: now,
          ),
        );
      } else {
        toWrite.add(
          FxDailyRate.pair(
            businessDate: date,
            currency: currency,
            buyRateToLak: mid,
            sellRateToLak: mid,
            source: FxRateSource.google,
            updatedAt: now,
            googleRateToLak: mid,
            googleUpdatedAt: now,
          ),
        );
      }
    }
    if (toWrite.isNotEmpty) {
      await _local.upsertMany(toWrite);
    }
    return FxRemoteRatesResult(
      businessDate: date,
      written: toWrite.length,
      missing: remote.missing,
      fetchedAt: remote.fetchedAt,
    );
  }

  /// 1 foreign → LAK. Flip accidental inverted quotes (~0.00004).
  static double _normalizeLakRate(double n) {
    if (!n.isFinite || n <= 0) return n;
    var v = n;
    if (v < 1) v = 1 / v;
    return v;
  }

  /// Convert [amount] from [from] to [to] using LAK as bridge (mid rates).
  Future<double?> convert({
    required String businessDate,
    required double amount,
    required FxCurrency from,
    required FxCurrency to,
    String? userId,
  }) async {
    if (!amount.isFinite) return null;
    if (from == to) return amount;

    final fromRate = await effectiveRate(businessDate: businessDate, currency: from, userId: userId);
    final toRate = await effectiveRate(businessDate: businessDate, currency: to, userId: userId);
    if (fromRate == null || toRate == null) return null;
    if (fromRate.rateToLak <= 0 || toRate.rateToLak <= 0) return null;

    final inLak = amount * fromRate.rateToLak;
    return inLak / toRate.rateToLak;
  }

  /// Foreign ↔ LAK using shop buy or sell quote.
  Future<({double? foreign, double? lak, double? rate})> convertDeal({
    required String businessDate,
    required FxCurrency foreignCurrency,
    required bool buyForeign,
    required bool amountInForeign,
    required double amount,
    String? userId,
  }) async {
    final rateRow = await effectiveRate(
      businessDate: businessDate,
      currency: foreignCurrency,
      userId: userId,
    );
    final rate = rateRow?.rateForBuy(buyForeign);
    if (rate == null || rate <= 0) {
      return (foreign: null, lak: null, rate: null);
    }
    if (amountInForeign) {
      return (foreign: amount, lak: amount * rate, rate: rate);
    }
    return (foreign: amount / rate, lak: amount, rate: rate);
  }
}
