import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  currencyAmountText,
  ledgerCurrency,
  ledgerKind,
  netByCurrency,
} from '../src/reports/waReportText';

test('ledgerKind / ledgerCurrency match 4.0 cashbook', () => {
  assert.equal(ledgerKind('income'), 'income');
  assert.equal(ledgerKind('EXPENSE'), 'expense');
  assert.equal(ledgerKind(''), 'expense');
  assert.equal(ledgerCurrency('thb'), 'THB');
  assert.equal(ledgerCurrency('xyz'), 'LAK');
  assert.equal(ledgerCurrency(''), 'LAK');
});

test('currencyAmountText orders LAK then THB then USD', () => {
  assert.equal(currencyAmountText({ USD: 50, LAK: 90000, THB: 20 }), 'LAK 90000 · THB 20 · USD 50');
  assert.equal(currencyAmountText({ LAK: 0, USD: 10 }), 'USD 10');
  assert.equal(currencyAmountText({}), '');
});

test('netByCurrency puts sales in LAK then subtracts expense / adds income', () => {
  const net = netByCurrency(100000, { LAK: 10000, THB: 50 }, { USD: 20 });
  assert.equal(net.LAK, 90000);
  assert.equal(net.THB, -50);
  assert.equal(net.USD, 20);
  assert.equal(currencyAmountText(net, true), 'LAK +90000 · THB -50 · USD +20');
});
