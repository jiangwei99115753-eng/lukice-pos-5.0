import { test } from 'node:test';
import assert from 'node:assert/strict';
import { sheetLedgerCutoffDateKey } from '../src/reports/sheetRetention';

test('cutoff keeps previous month through day 2', () => {
  // 2026-09-01 17:00Z = Sep 2 00:00 Asia/Vientiane
  const day2 = new Date('2026-09-01T17:00:00.000Z');
  assert.equal(sheetLedgerCutoffDateKey(day2), '2026-08-01');
});

test('cutoff on day 3 drops previous month', () => {
  const day3 = new Date('2026-09-02T17:00:00.000Z'); // Sep 3 00:00+7
  assert.equal(sheetLedgerCutoffDateKey(day3), '2026-09-01');
});

test('cutoff mid-month is first of current month', () => {
  const mid = new Date('2026-08-08T10:00:00.000Z'); // Aug 8 17:00+7
  assert.equal(sheetLedgerCutoffDateKey(mid), '2026-08-01');
});

test('cutoff January day 1 keeps December', () => {
  const jan1 = new Date('2025-12-31T17:00:00.000Z'); // 2026-01-01 00:00+7
  assert.equal(sheetLedgerCutoffDateKey(jan1), '2025-12-01');
});
