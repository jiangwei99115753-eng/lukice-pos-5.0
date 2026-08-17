class LedgerQueryParams {
  final DateTime? rangeStart;
  final DateTime? rangeEndExclusive;
  final int limit;
  final int offset;

  const LedgerQueryParams({
    this.rangeStart,
    this.rangeEndExclusive,
    this.limit = 50,
    this.offset = 0,
  });
}
