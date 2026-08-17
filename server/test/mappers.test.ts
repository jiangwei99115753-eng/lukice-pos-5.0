import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  deriveIsTest,
  toBool,
  toDate,
  toInt,
  toJson,
  toNumber,
  toText,
  toTimestamp,
} from '../src/sheets/mappers';

test('toText trims and nullifies empties', () => {
  assert.equal(toText('  hi '), 'hi');
  assert.equal(toText(''), null);
  assert.equal(toText('   '), null);
  assert.equal(toText(undefined), null);
});

test('toNumber parses numbers and commas', () => {
  assert.equal(toNumber('1,234.5'), 1234.5);
  assert.equal(toNumber(''), null);
  assert.equal(toNumber('abc'), null);
});

test('toInt truncates with fallback', () => {
  assert.equal(toInt('3.9'), 3);
  assert.equal(toInt('', 7), 7);
});

test('toBool understands common truthy strings', () => {
  assert.equal(toBool('TRUE'), true);
  assert.equal(toBool('1'), true);
  assert.equal(toBool('no'), false);
  assert.equal(toBool(''), false);
});

test('toTimestamp/toDate parse both ISO and sheet formats', () => {
  assert.equal(toTimestamp('2026-01-02 03:04:05')?.slice(0, 4), '2026');
  assert.equal(toDate('2026-01-02T03:04:05Z'), '2026-01-02');
  assert.equal(toTimestamp('not-a-date'), null);
});

test('toJson parses valid json, null otherwise', () => {
  assert.deepEqual(toJson('[1,2]'), [1, 2]);
  assert.equal(toJson('oops'), null);
  assert.equal(toJson(''), null);
});

test('deriveIsTest uses explicit column then super-admin heuristic', () => {
  assert.equal(deriveIsTest({ isTest: 'TRUE' }), true);
  assert.equal(deriveIsTest({ isTest: 'FALSE' }), false);
  assert.equal(deriveIsTest({ createdBy: 'super-admin' }), true);
  assert.equal(deriveIsTest({ userId: 'u_normal' }), false);
});
