import '../../config/app_currency.dart';

/// Lao Kip amount entry helpers.
///
/// Cashiers type short numbers; the last three zeros are implied.
/// Example: enter `15` → `15,000` ₭.
class LakAmountInput {
  LakAmountInput._();

  static const double scale = 1000;

  static const helperText = 'Short number + ,000  (15 → ₭15,000)';

  /// Show 15000 as "15", 15500 as "15.5".
  static String toInputText(double lakAmount) {
    final scaled = lakAmount / scale;
    if (scaled == scaled.roundToDouble()) {
      return scaled.toInt().toString();
    }

    var text = scaled.toStringAsFixed(2);
    if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return text;
  }

  /// Parse "15" → 15000. Returns null if invalid.
  static double? parseToLak(String? raw) {
    final value = double.tryParse(raw?.trim() ?? '');
    if (value == null || !value.isFinite || value < 0) {
      return null;
    }

    return value * scale;
  }

  /// Parse sheet/API values that may include ₭, commas, or LAK/KIP.
  static double? parseMoney(Object? raw) {
    if (raw == null) {
      return null;
    }
    if (raw is num) {
      return raw.toDouble();
    }
    final cleaned = raw
        .toString()
        .trim()
        .replaceAll(AppCurrency.symbol, '')
        .replaceAll(RegExp(r'[,\s]'), '')
        .replaceAll(RegExp(r'(?i)LAK|KIP'), '');
    final value = double.tryParse(cleaned);
    if (value == null || !value.isFinite) {
      return null;
    }
    return value;
  }

  static String formatNumber(double lakAmount, {int fractionDigits = 0}) {
    final rounded = fractionDigits == 0 ? lakAmount.roundToDouble() : lakAmount;
    final fixed = fractionDigits == 0
        ? rounded.round().abs().toString()
        : rounded.abs().toStringAsFixed(fractionDigits);
    final intPart = fixed.contains('.') ? fixed.split('.').first : fixed;
    final frac = fixed.contains('.') ? '.${fixed.split('.').last}' : '';
    final buffer = StringBuffer();
    for (var index = 0; index < intPart.length; index++) {
      if (index > 0 && (intPart.length - index) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(intPart[index]);
    }
    final sign = lakAmount < 0 ? '-' : '';
    return '$sign$buffer$frac';
  }

  /// UI default: ₭1,000,000
  static String formatLak(double lakAmount, {int fractionDigits = 0}) {
    return '${AppCurrency.symbol}${formatNumber(lakAmount, fractionDigits: fractionDigits)}';
  }

  /// Receipt / thermal: 1,000,000 KIP
  static String formatReceipt(double lakAmount) {
    return '${formatNumber(lakAmount)} ${AppCurrency.receiptCode}';
  }
}
