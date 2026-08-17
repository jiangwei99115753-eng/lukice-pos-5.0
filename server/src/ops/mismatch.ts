import { config } from '../core/config';
import { getPool } from '../db/pool';

export interface CompanyMismatch {
  companyId: string;
  phone: string | null;
  displayName: string | null;
  activeUsers: number;
  approvedDevices: number;
  onlineDevices: number;
  pendingDevices: number;
  lockedDevices: number;
  maxDevicesAllowed: number;
  issues: string[];
}

export interface MismatchReport {
  onlineWindowHours: number;
  totals: {
    activeUsers: number;
    approvedDevices: number;
    onlineDevices: number;
    pendingDevices: number;
    lockedDevices: number;
  };
  companies: CompanyMismatch[];
}

export interface MismatchUserRow {
  id: string;
  phone: string | null;
  display_name: string | null;
  role?: string | null;
  user_status: string | null;
  owner_user_id: string | null;
  max_extra_devices: number | null;
}

export interface MismatchDeviceRow {
  id: string;
  user_id: string | null;
  owner_user_id: string | null;
  device_status: string | null;
  last_validated_at: string | null;
}

export const ONLINE_HOURS = 24;

function isSheetSuper(u: MismatchUserRow): boolean {
  return u.id === 'super-admin' || String(u.role || '').toLowerCase() === 'super_admin';
}

export function computeMismatch(
  users: MismatchUserRow[],
  devices: MismatchDeviceRow[],
  now = Date.now(),
  onlineHours = ONLINE_HOURS,
): MismatchReport {
  const companyOfUser = new Map<string, string>();
  for (const u of users) {
    if (isSheetSuper(u)) continue;
    const owner = String(u.owner_user_id || '').trim();
    companyOfUser.set(u.id, owner || u.id);
  }

  type Acc = {
    phone: string | null;
    displayName: string | null;
    extra: number;
    activeUsers: number;
    approved: number;
    online: number;
    pending: number;
    locked: number;
  };
  const byCompany = new Map<string, Acc>();
  const ensure = (cid: string): Acc => {
    let acc = byCompany.get(cid);
    if (!acc) {
      acc = {
        phone: null,
        displayName: null,
        extra: 0,
        activeUsers: 0,
        approved: 0,
        online: 0,
        pending: 0,
        locked: 0,
      };
      byCompany.set(cid, acc);
    }
    return acc;
  };

  for (const u of users) {
    if (isSheetSuper(u)) continue;
    const cid = companyOfUser.get(u.id) || u.id;
    const acc = ensure(cid);
    const status = String(u.user_status || 'active').toLowerCase();
    if (status === 'deleted') continue;
    if (u.id === cid) {
      acc.phone = u.phone;
      acc.displayName = u.display_name;
      acc.extra = Number(u.max_extra_devices || 0);
    }
    if (status !== 'disabled') acc.activeUsers += 1;
  }

  const onlineCut = now - onlineHours * 3600_000;
  for (const d of devices) {
    const uid = String(d.user_id || '').trim();
    const cid = (uid && companyOfUser.get(uid)) || String(d.owner_user_id || '').trim() || uid;
    if (!cid || (!byCompany.has(cid) && !companyOfUser.has(uid) && !companyOfUser.has(cid))) {
      continue;
    }
    const acc = ensure(cid);
    const st = String(d.device_status || '').toLowerCase();
    if (st === 'pending') acc.pending += 1;
    if (st === 'locked') acc.locked += 1;
    if (st === 'approved') {
      acc.approved += 1;
      const ts = d.last_validated_at ? new Date(d.last_validated_at).getTime() : 0;
      if (ts && ts >= onlineCut) acc.online += 1;
    }
  }

  const companies: CompanyMismatch[] = [];
  let totUsers = 0;
  let totApproved = 0;
  let totOnline = 0;
  let totPending = 0;
  let totLocked = 0;

  for (const [companyId, acc] of byCompany) {
    totUsers += acc.activeUsers;
    totApproved += acc.approved;
    totOnline += acc.online;
    totPending += acc.pending;
    totLocked += acc.locked;
    const maxAllowed = 1 + Math.max(0, acc.extra);
    const issues: string[] = [];
    // 用户数 ≠ 设备数不是故障：店员可共用一台机，多户也可能尚未登录。
    if (acc.approved > maxAllowed) {
      issues.push(`已批准设备 ${acc.approved} 超过配额 ${maxAllowed}`);
    }
    if (acc.pending > 0) issues.push(`${acc.pending} 台待批准（登录卡住）`);
    if (acc.locked > 0) issues.push(`${acc.locked} 台已锁定`);
    if (issues.length === 0) continue;
    companies.push({
      companyId,
      phone: acc.phone,
      displayName: acc.displayName,
      activeUsers: acc.activeUsers,
      approvedDevices: acc.approved,
      onlineDevices: acc.online,
      pendingDevices: acc.pending,
      lockedDevices: acc.locked,
      maxDevicesAllowed: maxAllowed,
      issues,
    });
  }

  companies.sort(
    (a, b) => b.issues.length - a.issues.length || (a.displayName || '').localeCompare(b.displayName || ''),
  );

  return {
    onlineWindowHours: onlineHours,
    totals: {
      activeUsers: totUsers,
      approvedDevices: totApproved,
      onlineDevices: totOnline,
      pendingDevices: totPending,
      lockedDevices: totLocked,
    },
    companies,
  };
}

export async function getMismatchReport(): Promise<MismatchReport> {
  const line = config.sheets.writeLine;
  const users = await getPool().query<MismatchUserRow>(
    `SELECT id, phone, display_name, role, user_status, owner_user_id, max_extra_devices
     FROM users WHERE COALESCE(pos_line, '5.0') = $1`,
    [line],
  );
  const devices = await getPool().query<MismatchDeviceRow>(
    `SELECT id, user_id, owner_user_id, device_status, last_validated_at
     FROM devices WHERE COALESCE(pos_line, '5.0') = $1`,
    [line],
  );
  return computeMismatch(users.rows, devices.rows);
}
