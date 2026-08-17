import { test } from 'node:test';
import assert from 'node:assert/strict';
import { normalizeRechargeDeviceIds } from '../src/billing/devices';

test('no device id means one account-seat recharge', () => {
  assert.deepEqual(normalizeRechargeDeviceIds({}), ['']);
  assert.deepEqual(normalizeRechargeDeviceIds({ deviceId: '  ' }), ['']);
});

test('single deviceId is kept', () => {
  assert.deepEqual(normalizeRechargeDeviceIds({ deviceId: 'abc' }), ['abc']);
});

test('deviceIds array dedupes', () => {
  assert.deepEqual(normalizeRechargeDeviceIds({ deviceIds: ['a', 'b', 'a', ''] }), ['a', 'b']);
});

test('comma-separated deviceId splits', () => {
  assert.deepEqual(normalizeRechargeDeviceIds({ deviceId: 'a, b; c' }), ['a', 'b', 'c']);
});

test('deviceIds wins over deviceId', () => {
  assert.deepEqual(normalizeRechargeDeviceIds({ deviceId: 'x', deviceIds: ['a', 'b'] }), ['a', 'b']);
});
