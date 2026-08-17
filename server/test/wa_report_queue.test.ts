import { test } from 'node:test';
import assert from 'node:assert/strict';
import { zonedNowParts } from '../src/wa/reportQueue';

test('zonedNowParts 23:15 Asia/Vientiane', () => {
  const now = new Date('2026-08-08T16:15:00.000Z');
  const p = zonedNowParts('Asia/Vientiane', now);
  assert.equal(p.dateKey, '2026-08-08');
  assert.equal(p.monthKey, '2026-08');
  assert.equal(p.hour, 23);
  assert.equal(p.lastDayOfMonth, false);
});

test('zonedNowParts last day of August in Vientiane', () => {
  const now = new Date('2026-08-31T16:15:00.000Z');
  const p = zonedNowParts('Asia/Vientiane', now);
  assert.equal(p.dateKey, '2026-08-31');
  assert.equal(p.monthKey, '2026-08');
  assert.equal(p.hour, 23);
  assert.equal(p.lastDayOfMonth, true);
});

test('zonedNowParts midnight rolls to next day', () => {
  const now = new Date('2026-08-08T17:00:00.000Z');
  const p = zonedNowParts('Asia/Vientiane', now);
  assert.equal(p.dateKey, '2026-08-09');
  assert.equal(p.hour, 0);
  assert.equal(p.lastDayOfMonth, false);
});
