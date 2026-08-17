import { test } from 'node:test';
import assert from 'node:assert/strict';
import { POS_SYSTEM_MENU_SEED } from '../src/menu/posSystemMenuSeed';

test('built-in 5.0 menu seed matches catalog size and codes', () => {
  assert.equal(POS_SYSTEM_MENU_SEED.length, 183);
  const codes = POS_SYSTEM_MENU_SEED.map((r) => r.code);
  assert.equal(new Set(codes).size, codes.length);
  assert.ok(codes.includes('a1000001'));
  assert.ok(codes.includes('a2000001'));
  assert.ok(codes.includes('d1000001'));
  assert.ok(codes.includes('j1000001'));
  assert.ok(codes.includes('k1000001'));
  assert.ok(codes.includes('l1000001'));
  assert.ok(codes.includes('p1000001'));
  assert.ok(codes.includes('p1000027'));
  const groups = new Set(POS_SYSTEM_MENU_SEED.map((r) => r.groupCode));
  assert.deepEqual([...groups].sort(), ['a', 'b', 'c', 'g', 'i', 'j', 'p']);
  const tour = POS_SYSTEM_MENU_SEED.filter((r) => r.groupCode === 'c');
  assert.equal(tour.length, 55);
  assert.equal(new Set(tour.map((r) => r.categoryCode)).size, 6);
  assert.deepEqual(
    [...new Set(tour.map((r) => r.categoryCode))].sort(),
    ['c1', 'c2', 'c3', 'c4', 'c5', 'c6'],
  );
  assert.ok(tour.every((r) => r.group.includes('旅游票务') || r.group.includes('Tourism & Tickets')));
  const fb = POS_SYSTEM_MENU_SEED.filter((r) => r.groupCode === 'j');
  assert.equal(fb.length, 73);
  assert.equal(new Set(fb.map((r) => r.categoryCode)).size, 5);
  assert.deepEqual(
    [...new Set(fb.map((r) => r.categoryCode))].sort(),
    ['j1', 'j2', 'j3', 'j4', 'j5'],
  );
  assert.ok(fb.every((r) => r.group.includes('餐饮') || r.group.includes('Food & Beverage')));
  const massage = POS_SYSTEM_MENU_SEED.filter((r) => r.groupCode === 'p');
  assert.equal(massage.length, 27);
  assert.deepEqual(
    [...new Set(massage.map((r) => r.categoryCode))].sort(),
    ['p1', 'p2', 'p3'],
  );
  for (const row of POS_SYSTEM_MENU_SEED) {
    assert.ok(row.name.includes('zh:'), row.code);
    assert.ok(row.name.includes('en:'), row.code);
    assert.ok(row.name.includes('lo:'), row.code);
  }
});
