import { test } from 'node:test';
import assert from 'node:assert/strict';
import { computeMismatch } from '../src/ops/mismatch';

const now = Date.parse('2026-08-08T08:00:00.000Z');

test('matched company has no alert rows', () => {
  const report = computeMismatch(
    [{ id: 'u1', phone: '205111', display_name: 'A', user_status: 'active', owner_user_id: null, max_extra_devices: 0 }],
    [
      {
        id: 'd1',
        user_id: 'u1',
        owner_user_id: 'u1',
        device_status: 'approved',
        last_validated_at: '2026-08-08T07:00:00.000Z',
      },
    ],
    now,
  );
  assert.equal(report.totals.activeUsers, 1);
  assert.equal(report.totals.approvedDevices, 1);
  assert.equal(report.totals.onlineDevices, 1);
  assert.equal(report.companies.length, 0);
});

test('users without devices is not an alert (staff share one POS / not logged in yet)', () => {
  const report = computeMismatch(
    [
      { id: 'u1', phone: '205111', display_name: 'A', user_status: 'active', owner_user_id: null, max_extra_devices: 0 },
      { id: 'u2', phone: '205222', display_name: 'Staff', user_status: 'active', owner_user_id: 'u1', max_extra_devices: 0 },
    ],
    [
      {
        id: 'd1',
        user_id: 'u1',
        owner_user_id: 'u1',
        device_status: 'approved',
        last_validated_at: '2026-08-08T07:00:00.000Z',
      },
    ],
    now,
  );
  assert.equal(report.totals.activeUsers, 2);
  assert.equal(report.totals.approvedDevices, 1);
  assert.equal(report.companies.length, 0);
});

test('never-logged-in shop is not an alert', () => {
  const report = computeMismatch(
    [{ id: 'u1', phone: '205111', display_name: 'A', user_status: 'active', owner_user_id: null, max_extra_devices: 0 }],
    [],
    now,
  );
  assert.equal(report.companies.length, 0);
});

test('pending and locked devices alarm', () => {
  const report = computeMismatch(
    [{ id: 'u1', phone: '205111', display_name: 'A', user_status: 'active', owner_user_id: null, max_extra_devices: 1 }],
    [
      {
        id: 'd1',
        user_id: 'u1',
        owner_user_id: 'u1',
        device_status: 'approved',
        last_validated_at: '2026-08-08T07:00:00.000Z',
      },
      {
        id: 'd2',
        user_id: 'u1',
        owner_user_id: 'u1',
        device_status: 'pending',
        last_validated_at: null,
      },
      {
        id: 'd3',
        user_id: 'u1',
        owner_user_id: 'u1',
        device_status: 'locked',
        last_validated_at: null,
      },
    ],
    now,
  );
  assert.equal(report.totals.pendingDevices, 1);
  assert.equal(report.totals.lockedDevices, 1);
  assert.ok(report.companies[0]!.issues.some((i) => i.includes('待批准')));
  assert.ok(report.companies[0]!.issues.some((i) => i.includes('已锁定')));
});

test('sheet super-admin is ignored', () => {
  const report = computeMismatch(
    [
      {
        id: 'super-admin',
        phone: '99115753',
        display_name: 'Super',
        role: 'super_admin',
        user_status: 'active',
        owner_user_id: null,
        max_extra_devices: 0,
      },
    ],
    [],
    now,
  );
  assert.equal(report.totals.activeUsers, 0);
  assert.equal(report.companies.length, 0);
});
