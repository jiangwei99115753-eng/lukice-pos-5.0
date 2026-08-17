import { isPlaceholderDeviceId } from './deviceList';

export type RepairAction = 'unlock' | 'revoke' | 'approve';
export type RepairKind = 'pin_lock' | 'placeholder' | 'pending';

export type LoginRepairRow = {
  device_id?: string | null;
  user_id?: string | null;
  phone?: string | null;
  display_name?: string | null;
  device_status?: string | null;
  lock_status?: string | null;
  fail_count?: number | string | null;
  model?: string | null;
  machine_no?: string | null;
};

export type LoginRepairCandidate = {
  deviceId: string;
  phone: string;
  shopName: string;
  model: string;
  machineNo: string;
  kind: RepairKind;
  action: RepairAction;
  defaultSelected: boolean;
  label: string;
};

const KIND_RANK: Record<RepairKind, number> = {
  pin_lock: 0,
  placeholder: 1,
  pending: 2,
};

/** Classify one device for the login-repair workbench. Admin locks are excluded. */
export function classifyLoginRepair(row: LoginRepairRow): LoginRepairCandidate | null {
  const deviceId = String(row.device_id || '').trim();
  if (!deviceId) return null;
  const status = String(row.device_status || '')
    .trim()
    .toLowerCase();
  if (status === 'locked') return null;
  if (status === 'revoked' || status === 'rejected' || status === 'disabled') return null;

  const phone = String(row.phone || '').trim();
  const shopName = String(row.display_name || '').trim();
  const model = String(row.model || '').trim();
  const machineNo = String(row.machine_no || '').trim();
  const lock = String(row.lock_status || '')
    .trim()
    .toLowerCase();
  const fail = Number(row.fail_count || 0);
  const placeholder = isPlaceholderDeviceId(deviceId);

  if (placeholder && (status === 'approved' || status === 'pending')) {
    return {
      deviceId,
      phone,
      shopName,
      model,
      machineNo,
      kind: 'placeholder',
      action: 'revoke',
      defaultSelected: status === 'approved',
      label: status === 'approved' ? '占位占席' : '占位待批',
    };
  }

  if (lock === 'locked' || fail > 0) {
    return {
      deviceId,
      phone,
      shopName,
      model,
      machineNo,
      kind: 'pin_lock',
      action: 'unlock',
      defaultSelected: true,
      label: fail > 0 ? `输错锁 failCount=${fail}` : '输错锁',
    };
  }

  if (status === 'pending' && !placeholder) {
    return {
      deviceId,
      phone,
      shopName,
      model,
      machineNo,
      kind: 'pending',
      action: 'approve',
      defaultSelected: false,
      label: '待批准真机',
    };
  }

  return null;
}

export function classifyLoginRepairList(rows: LoginRepairRow[]): LoginRepairCandidate[] {
  const byId = new Map<string, LoginRepairCandidate>();
  for (const row of rows) {
    const item = classifyLoginRepair(row);
    if (!item) continue;
    const prev = byId.get(item.deviceId);
    if (!prev || KIND_RANK[item.kind] < KIND_RANK[prev.kind]) {
      byId.set(item.deviceId, item);
    }
  }
  return [...byId.values()].sort((a, b) => {
    const phoneCmp = a.phone.localeCompare(b.phone);
    if (phoneCmp !== 0) return phoneCmp;
    const kindCmp = KIND_RANK[a.kind] - KIND_RANK[b.kind];
    if (kindCmp !== 0) return kindCmp;
    return a.deviceId.localeCompare(b.deviceId);
  });
}

export type RepairRequestItem = {
  deviceId: string;
  phone?: string;
  action: string;
};

/** Keep only rows whose requested action matches current classification. */
export function filterValidRepairs(
  requested: RepairRequestItem[],
  candidates: LoginRepairCandidate[],
): { repairs: Array<{ deviceId: string; phone: string; action: RepairAction }>; skipped: Array<{ deviceId: string; reason: string }> } {
  const byId = new Map(candidates.map((c) => [c.deviceId, c]));
  const repairs: Array<{ deviceId: string; phone: string; action: RepairAction }> = [];
  const skipped: Array<{ deviceId: string; reason: string }> = [];
  const seen = new Set<string>();
  for (const item of requested) {
    const deviceId = String(item.deviceId || '').trim();
    if (!deviceId) {
      skipped.push({ deviceId: '', reason: 'missing deviceId' });
      continue;
    }
    if (seen.has(deviceId)) continue;
    seen.add(deviceId);
    const candidate = byId.get(deviceId);
    if (!candidate) {
      skipped.push({ deviceId, reason: 'not a repair candidate (admin lock / already ok)' });
      continue;
    }
    const action = String(item.action || '')
      .trim()
      .toLowerCase();
    if (action !== candidate.action) {
      skipped.push({ deviceId, reason: `action ${action || '(empty)'} ≠ ${candidate.action}` });
      continue;
    }
    repairs.push({
      deviceId,
      phone: String(item.phone || candidate.phone || '').trim(),
      action: candidate.action,
    });
  }
  return { repairs, skipped };
}
