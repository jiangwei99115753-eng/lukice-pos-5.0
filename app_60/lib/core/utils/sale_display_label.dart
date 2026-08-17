/// UI-only short labels for sales lists. Storage/sync keep full [orderNo].
class SaleDisplayLabel {
  SaleDisplayLabel._();

  /// Matches localized table notes written at checkout, e.g.
  /// `Table 3`, `桌 3`, `ໂຕະ 3`, `Bảng 3`, or joined `VIP · 桌 3`.
  static final _tableNote = RegExp(
    r'(?:Table|桌|ໂຕະ|Bảng|테이블)\s+(\S+)',
    caseSensitive: false,
  );

  /// Restaurant: `{table}--{last4}`; retail: `{last4}`.
  static String format({
    required String orderNo,
    String? note,
  }) {
    final last4 = lastFour(orderNo);
    final table = tableFromNote(note);
    if (table != null && table.isNotEmpty) {
      return '$table--$last4';
    }
    return last4;
  }

  static String lastFour(String orderNo) {
    final trimmed = orderNo.trim();
    if (trimmed.isEmpty) {
      return trimmed;
    }
    if (trimmed.length <= 4) {
      return trimmed;
    }
    return trimmed.substring(trimmed.length - 4);
  }

  static String? tableFromNote(String? note) {
    if (note == null || note.trim().isEmpty) {
      return null;
    }
    final match = _tableNote.firstMatch(note);
    return match?.group(1);
  }

  /// Compact product-name line for list tiles.
  static String itemsSummary(
    Iterable<String> names, {
    int maxNames = 3,
    String separator = '、',
  }) {
    final cleaned = names
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .toList(growable: false);
    if (cleaned.isEmpty) return '';
    if (cleaned.length <= maxNames) {
      return cleaned.join(separator);
    }
    return '${cleaned.take(maxNames).join(separator)}…';
  }
}
