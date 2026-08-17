import { test } from 'node:test';
import assert from 'node:assert/strict';
import { hashPassword, verifyPassword } from '../src/auth/password';

test('scrypt hash round-trip', async () => {
  const stored = await hashPassword('admin23');
  assert.equal(stored.startsWith('scrypt$'), true);
  assert.equal(await verifyPassword('admin23', stored), true);
  assert.equal(await verifyPassword('wrong', stored), false);
});
