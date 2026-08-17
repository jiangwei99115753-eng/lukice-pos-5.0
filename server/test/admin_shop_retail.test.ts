import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  cashbookCategoryForInventory,
  nextProductCode,
  productCodePrefix,
  resolveRetailQty,
  resolveRetailUnitCost,
  resolveRetailUnitPrice,
  roundMoney,
} from '../src/inventory/retail';

test('product codes increment by category prefix', () => {
  assert.equal(productCodePrefix('device'), 'D');
  assert.equal(productCodePrefix('printer'), 'P');
  assert.equal(productCodePrefix('paper'), 'R');
  assert.equal(productCodePrefix('accessory'), 'A');
  assert.equal(productCodePrefix('other'), 'X');
  assert.equal(nextProductCode(null, 'D'), 'D-0001');
  assert.equal(nextProductCode('D-0007', 'D'), 'D-0008');
  assert.equal(nextProductCode('P-12', 'P'), 'P-0013');
});

test('inventory category maps to admin shop cashbook category', () => {
  assert.equal(cashbookCategoryForInventory('device', 'income'), 'device_sale');
  assert.equal(cashbookCategoryForInventory('printer', 'expense'), 'printer_buy');
  assert.equal(cashbookCategoryForInventory('paper', 'income'), 'paper_sale');
  assert.equal(cashbookCategoryForInventory('accessory', 'expense'), 'accessory_buy');
  assert.equal(cashbookCategoryForInventory('other', 'income'), 'other_income');
});

test('retail qty defaults to 1; price/cost fall back to catalog', () => {
  assert.equal(resolveRetailQty(undefined), 1);
  assert.equal(resolveRetailQty(3), 3);
  assert.equal(resolveRetailUnitPrice(undefined, 150000), 150000);
  assert.equal(resolveRetailUnitPrice(120000, 150000), 120000);
  assert.equal(resolveRetailUnitCost(undefined, 80000), 80000);
  assert.equal(roundMoney(1.005 * 2), 2.01);
  assert.throws(() => resolveRetailQty(0));
  assert.throws(() => resolveRetailUnitPrice(undefined, null));
  assert.throws(() => resolveRetailUnitCost(undefined, undefined));
});
