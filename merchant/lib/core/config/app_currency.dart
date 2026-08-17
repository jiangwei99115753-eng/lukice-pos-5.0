/// Default store currency: Lao Kip.
abstract final class AppCurrency {
  /// UI / sheet display symbol.
  static const String symbol = '₭';

  /// ASCII label for ESC/POS thermal printers (many lack ₭ glyphs).
  static const String receiptCode = 'KIP';

  static const String code = 'LAK';
}
