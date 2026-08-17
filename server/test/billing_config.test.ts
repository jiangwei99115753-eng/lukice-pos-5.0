import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  BILLING_CONFIG_DEFAULTS,
  mergeBillingConfig,
  planPreview,
  resolveRechargePlanFromConfig,
} from '../src/billing/config';

test('default recharge is 6 months / 1 year with list prices', () => {
  const cfg = mergeBillingConfig({});
  assert.equal(cfg.BILLING_MONTH_MONTHS, '6');
  assert.equal(cfg.BILLING_MONTH_AMOUNT, '600000');
  assert.equal(cfg.BILLING_YEAR_MONTHS, '12');
  assert.equal(cfg.BILLING_YEAR_AMOUNT, '1000000');
  const plans = planPreview(cfg);
  assert.deepEqual(plans.month, { months: 6, amount: 600000, days: 180 });
  assert.deepEqual(plans.year, { months: 12, amount: 1000000, days: 360 });
});

test('month plan without overrides uses 6-month package', () => {
  const out = resolveRechargePlanFromConfig(BILLING_CONFIG_DEFAULTS, { plan: 'month' });
  assert.equal(out.plan, 'month');
  assert.equal(out.months, 6);
  assert.equal(out.amount, 600000);
  assert.equal(out.daysAdded, 180);
});

test('year plan without overrides uses 12-month package', () => {
  const out = resolveRechargePlanFromConfig(BILLING_CONFIG_DEFAULTS, { plan: 'year' });
  assert.equal(out.plan, 'year');
  assert.equal(out.months, 12);
  assert.equal(out.amount, 1000000);
  assert.equal(out.daysAdded, 360);
});

test('explicit months/amount override defaults', () => {
  const out = resolveRechargePlanFromConfig(BILLING_CONFIG_DEFAULTS, {
    plan: 'month',
    months: 8,
    amount: 700000,
  });
  assert.equal(out.months, 8);
  assert.equal(out.amount, 700000);
  assert.equal(out.daysAdded, 240);
});

test('changing months only reprices from unit amount', () => {
  const out = resolveRechargePlanFromConfig(BILLING_CONFIG_DEFAULTS, { plan: 'month', months: 3 });
  assert.equal(out.months, 3);
  assert.equal(out.amount, 300000);
  assert.equal(out.daysAdded, 90);
});

test('stale default amount with new months still reprices', () => {
  const out = resolveRechargePlanFromConfig(BILLING_CONFIG_DEFAULTS, {
    plan: 'month',
    months: 8,
    amount: 600000,
  });
  assert.equal(out.months, 8);
  assert.equal(out.amount, 800000);
});

test('empty month amount falls back to unit × months', () => {
  const cfg = mergeBillingConfig({
    BILLING_UNIT_AMOUNT: '150000',
    BILLING_MONTH_MONTHS: '6',
    BILLING_MONTH_AMOUNT: '',
  });
  assert.equal(cfg.BILLING_MONTH_AMOUNT, '900000');
  const out = resolveRechargePlanFromConfig(cfg, { plan: 'month' });
  assert.equal(out.amount, 900000);
});
