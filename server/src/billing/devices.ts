/** Split recharge targets. Empty string = account seat (one write, no machine). */
export function normalizeRechargeDeviceIds(input: {
  deviceId?: string;
  deviceIds?: unknown;
}): string[] {
  const fromList: string[] = [];
  if (Array.isArray(input.deviceIds)) {
    for (const v of input.deviceIds) {
      const id = String(v ?? '').trim();
      if (id) fromList.push(id);
    }
  } else if (typeof input.deviceIds === 'string' && input.deviceIds.trim()) {
    for (const part of input.deviceIds.split(/[,;\s]+/)) {
      if (part) fromList.push(part);
    }
  }
  if (fromList.length) return [...new Set(fromList)];
  const one = String(input.deviceId || '').trim();
  if (!one) return [''];
  if (/[,;]/.test(one)) {
    const parts = one
      .split(/[,;]+/)
      .map((s) => s.trim())
      .filter(Boolean);
    return parts.length ? [...new Set(parts)] : [''];
  }
  return [one];
}
