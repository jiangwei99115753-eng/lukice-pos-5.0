/// Supported FX currencies for the admin exchange tool (LAK is base).
enum FxCurrency {
  lak('LAK', '₭', 'Lao Kip'),
  cny('CNY', '¥', 'CNY'),
  usd('USD', '\$', 'USD'),
  usdt('USDT', '₮', 'USDT'),
  thb('THB', '฿', 'THB'),
  eur('EUR', '€', 'EUR'),
  gbp('GBP', '£', 'GBP');

  const FxCurrency(this.code, this.symbol, this.label);

  final String code;
  final String symbol;
  final String label;

  static const base = FxCurrency.lak;

  /// Currencies that appear on the board (all including LAK).
  static const List<FxCurrency> all = FxCurrency.values;

  /// Foreign currencies quoted as 1 unit → LAK.
  static const List<FxCurrency> quoted = [
    FxCurrency.usd,
    FxCurrency.usdt,
    FxCurrency.cny,
    FxCurrency.thb,
    FxCurrency.eur,
    FxCurrency.gbp,
  ];

  static FxCurrency? tryParse(String? raw) {
    final code = (raw ?? '').trim().toUpperCase();
    for (final c in FxCurrency.values) {
      if (c.code == code) return c;
    }
    return null;
  }
}

enum FxRateSource {
  google,
  manual;

  static FxRateSource parse(String? raw) {
    if ((raw ?? '').toLowerCase() == 'manual') return FxRateSource.manual;
    return FxRateSource.google;
  }

  String get storage => name;
}
