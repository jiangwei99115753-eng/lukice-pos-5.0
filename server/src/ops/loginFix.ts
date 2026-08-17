import { logger } from '../core/logger';
import { callGasAdmin } from '../gas/adminClient';
import { runIngest } from '../sheets/ingest';
import { attachMerchantCredentials, syncMerchantAfterGas } from './merchantPg';
import { resolvePhonesInGasPayload } from './resolveMerchantPhone';

async function refreshUsersDevices(): Promise<void> {
  await runIngest(['Users', 'Devices', 'MerchantBilling']);
}

export async function enableDeviceLogin(
  phone: string,
  deviceId: string,
  admin?: { userId: string; role: string; isSuper: boolean },
): Promise<{ unlock: unknown; approve: unknown }> {
  const a = actor(admin);
  const unlock = await callGasAdmin({ action: 'unlockDevice', ...a, payload: { phone, deviceId: deviceId || '' } });
  const approve = await callGasAdmin({
    action: 'approveDevice',
    ...a,
    payload: { phone, deviceId: deviceId || '' },
  });
  await refreshUsersDevices();
  return { unlock: unlock.data, approve: approve.data };
}

function actor(reqAdmin?: { userId: string; role: string; isSuper: boolean }) {
  return {
    actorId: reqAdmin?.isSuper ? 'super-admin' : reqAdmin?.userId || 'super-admin',
    actorRole: reqAdmin?.isSuper ? 'super_admin' : reqAdmin?.role || 'admin',
  };
}

export async function gasLoginAction<T = unknown>(
  action: string,
  payload: Record<string, unknown>,
  admin?: { userId: string; role: string; isSuper: boolean },
): Promise<T> {
  const resolved = await resolvePhonesInGasPayload(action, payload);
  const withCreds = attachMerchantCredentials(action, resolved);
  const res = await callGasAdmin<T>(
    {
      action,
      ...actor(admin),
      payload: withCreds,
    },
    { timeoutMs: 45_000 },
  );
  try {
    await syncMerchantAfterGas(action, withCreds, res.data);
  } catch (err) {
    logger.warn({ err, action }, 'syncMerchantAfterGas failed');
  }
  // Don't block the admin HTTP response on full Sheet ingest (~10–15s).
  void refreshUsersDevices().catch((err) => {
    logger.warn({ err, action }, 'post-write ingest failed');
  });
  return (res.data ?? (res as unknown as T)) as T;
}
