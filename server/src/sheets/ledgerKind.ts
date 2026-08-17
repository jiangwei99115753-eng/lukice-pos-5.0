export type LedgerKind =
  | 'sale'
  | 'refund'
  | 'expense'
  | 'income'
  | 'fx'
  | 'fx_refund'
  | 'settlement'
  | 'settlement_obligation'
  | 'settlement_line'
  | 'unknown';

/** Infer Ledger.kind; also understands legacy split-tab rows without kind. */
export function inferLedgerKind(row: Record<string, unknown>): LedgerKind {
  const k = String(row.kind ?? '')
    .trim()
    .toLowerCase();
  if (k === 'refund' || k === 'sale') return k;
  if (k === 'expense') return 'expense';
  if (k === 'income') return 'income';
  if (k === 'fx' || k === 'exchange') return 'fx';
  if (k === 'fx_refund') return 'fx_refund';
  if (k === 'settlement' || k === 'settlement_batch' || k === 'supplier_settlement') return 'settlement';
  if (k === 'settlement_obligation' || k === 'obligation') return 'settlement_obligation';
  if (k === 'settlement_line' || k === 'line') return 'settlement_line';

  const et = String(row.eventType ?? '')
    .trim()
    .toLowerCase();
  if (String(row.fromCurrency ?? '').trim() && String(row.toCurrency ?? '').trim()) {
    return et === 'refund' ? 'fx_refund' : 'fx';
  }
  if (et === 'refund') return 'refund';
  if (et === 'sale') return 'sale';
  if (String(row.itemsJson ?? '') || String(row.orderNo ?? '')) return et === 'refund' ? 'refund' : 'sale';

  const batchId = String(row.batchId ?? '').trim();
  if (batchId && row.settleQty != null && String(row.settleQty) !== '') return 'settlement_line';
  if (
    !batchId &&
    String(row.saleItemId ?? '').trim() &&
    (row.qty != null || row.settledQty != null || row.defaultCost != null || row.soldAt)
  ) {
    return 'settlement_obligation';
  }
  if (String(row.type ?? '') === 'supplier_settlement' || String(row.source ?? '') === 'supplier_settlement') {
    return 'settlement';
  }
  if (String(row.settleDate ?? '') && (row.totalAmount != null || row.expenseId)) return 'settlement';
  const income = row.income;
  const expense = row.expense;
  if (income != null && String(income) !== '' && (expense == null || String(expense) === '')) {
    return 'income';
  }
  if (String(row.date ?? '') || row.amount != null || String(row.category ?? '')) return 'expense';
  return 'unknown';
}

export function isLedgerSale(kind: LedgerKind): boolean {
  return kind === 'sale' || kind === 'refund';
}

export function isLedgerCashOut(kind: LedgerKind): boolean {
  return kind === 'expense' || kind === 'settlement';
}

/** Expense / income cashbook rows (plus supplier settlement batches). */
export function isLedgerCashbook(kind: LedgerKind): boolean {
  return kind === 'expense' || kind === 'income' || kind === 'settlement';
}

export function isLedgerFx(kind: LedgerKind): boolean {
  return kind === 'fx' || kind === 'fx_refund';
}
