import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  inferLedgerKind,
  isLedgerCashOut,
  isLedgerCashbook,
  isLedgerFx,
  isLedgerSale,
} from '../src/sheets/ledgerKind';

test('kind column wins', () => {
  assert.equal(inferLedgerKind({ kind: 'settlement_obligation', orderNo: 'A1' }), 'settlement_obligation');
  assert.equal(inferLedgerKind({ kind: 'expense', eventType: 'sale' }), 'expense');
});

test('legacy sale / refund without kind', () => {
  assert.equal(inferLedgerKind({ eventType: 'sale', orderNo: 'T1' }), 'sale');
  assert.equal(inferLedgerKind({ eventType: 'refund', itemsJson: '[]' }), 'refund');
  assert.equal(isLedgerSale(inferLedgerKind({ eventType: 'sale', orderNo: 'T1' })), true);
});

test('income kind', () => {
  assert.equal(inferLedgerKind({ kind: 'income', amount: 10 }), 'income');
  assert.equal(inferLedgerKind({ date: '2026-08-01', income: 100, expense: '' }), 'income');
  assert.equal(isLedgerCashbook('income'), true);
  assert.equal(isLedgerCashOut('income'), false);
});

test('legacy expense vs settlement', () => {
  assert.equal(inferLedgerKind({ date: '2026-08-01', amount: 100, type: 'salary' }), 'expense');
  assert.equal(inferLedgerKind({ type: 'supplier_settlement', amount: 50 }), 'settlement');
  assert.equal(isLedgerCashOut('settlement'), true);
});

test('fx vs sale refund', () => {
  assert.equal(inferLedgerKind({ kind: 'fx', fromCurrency: 'USD', toCurrency: 'LAK' }), 'fx');
  assert.equal(
    inferLedgerKind({ eventType: 'refund', fromCurrency: 'USD', toCurrency: 'LAK' }),
    'fx_refund',
  );
  assert.equal(inferLedgerKind({ eventType: 'refund', orderNo: 'T1', itemsJson: '[]' }), 'refund');
  assert.equal(isLedgerFx('fx_refund'), true);
  assert.equal(isLedgerSale('fx'), false);
});

test('legacy obligation vs line', () => {
  assert.equal(
    inferLedgerKind({ saleItemId: 'i1', qty: 2, settledQty: 0, soldAt: '2026-08-01' }),
    'settlement_obligation',
  );
  assert.equal(
    inferLedgerKind({ batchId: 'b1', saleItemId: 'i1', settleQty: 1 }),
    'settlement_line',
  );
});
