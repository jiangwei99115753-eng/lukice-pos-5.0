import { test } from 'node:test';
import assert from 'node:assert/strict';
import { nextMenuCode } from '../src/menu/codes';

test('assigns a1000001 for empty a1', () => {
  assert.equal(nextMenuCode('a1', []), 'a1000001');
});

test('increments j1 after j1000003', () => {
  assert.equal(nextMenuCode('j1', ['j1000001', 'j1000003', 'k1000009']), 'j1000004');
});

test('ignores codes from other categories', () => {
  assert.equal(nextMenuCode('d1', ['a1000009', 'd1000002']), 'd1000003');
});
