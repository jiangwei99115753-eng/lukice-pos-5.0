import { test } from 'node:test';
import assert from 'node:assert/strict';
import { POS_SYSTEM_MENU_SEED } from '../src/menu/posSystemMenuSeed';

test('built-in 5.0 menu seed matches 4.0 catalog size and codes', () => {
  assert.equal(POS_SYSTEM_MENU_SEED.length, 154);
  const codes = POS_SYSTEM_MENU_SEED.map((r) => r.code);
  assert.equal(new Set(codes).size, codes.length);
  assert.ok(codes.includes('a1000001'));
  assert.ok(codes.includes('a2000001'));
  assert.ok(codes.includes('d1000001'));
  assert.ok(codes.includes('j1000001'));
  assert.ok(codes.includes('k1000001'));
  assert.ok(codes.includes('l1000001'));
  const groups = new Set(POS_SYSTEM_MENU_SEED.map((r) => r.groupCode));
  assert.deepEqual([...groups].sort(), ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l']);
  for (const row of POS_SYSTEM_MENU_SEED) {
    assert.ok(row.name.includes('zh:'), row.code);
    assert.ok(row.name.includes('en:'), row.code);
    assert.ok(row.name.includes('lo:'), row.code);
  }
});
