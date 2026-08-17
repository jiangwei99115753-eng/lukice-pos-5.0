import { Router } from 'express';
import { getPool } from '../db/pool';
import { config } from '../core/config';
import { requirePermission } from '../middleware/auth';
import { dedupeDevicesForAdmin, type AdminDeviceRow } from '../ops/deviceList';
import {
  BILLING_DATE_SQL,
  DEVICE_SHOP_SELECT_SQL,
  deviceShopJoinSql,
  shopBillingLateral,
} from '../ops/shopBillingSql';
import { computeShopQuotaMap, shopOwnerId, type ShopQuotaFields } from '../ops/shopQuota';

export const accountsRouter = Router();

/** Read-only merchant mirror ingested from Sheet. POS admin identity is unrelated. */
accountsRouter.get('/accounts', requirePermission('merchants'), async (req, res, next) => {
  try {
    const q = typeof req.query.q === 'string' ? req.query.q.trim() : '';
    const result = await getPool().query(
      `SELECT u.id, u.phone, u.display_name, u.role, u.job_title, u.owner_user_id,
              u.max_extra_devices, u.max_extra_staff, u.user_status,
              u.allowed_menu_prefixes, u.pos_mode, u.pos_line,
              COALESCE(NULLIF(u.owner_user_id, ''), u.id) AS shop_owner_id,
              o.phone AS shop_owner_phone,
              o.display_name AS shop_owner_name,
              COALESCE(o.max_extra_devices, 0)::int AS shop_max_extra_devices,
              COALESCE(o.max_extra_staff, 0)::int AS shop_max_extra_staff,
              b.expires_at, b.plan_status,
              ${BILLING_DATE_SQL},
              COALESCE(NULLIF(t.whatsapp_to, ''), u.phone) AS whatsapp_to,
              t.send_expiry, t.send_recharge, t.send_security, t.send_onboard,
              t.send_daily, t.send_monthly
       FROM users u
       LEFT JOIN users o ON o.id = COALESCE(NULLIF(u.owner_user_id, ''), u.id)
       ${shopBillingLateral({
         userIdSql: 'u.id',
         phoneSql: 'u.phone',
         ownerIdSql: `COALESCE(NULLIF(u.owner_user_id, ''), u.id)`,
         ownerPhoneSql: 'o.phone',
       })}
       LEFT JOIN LATERAL (
         SELECT whatsapp_to, send_expiry, send_recharge, send_security, send_onboard,
                send_daily, send_monthly
         FROM wa_targets
         WHERE shop_key IN (u.id, COALESCE(u.phone, ''))
         ORDER BY CASE WHEN shop_key = u.id THEN 0 ELSE 1 END
         LIMIT 1
       ) t ON true
       WHERE COALESCE(u.pos_line, '5.0') = $2
         AND ($1::text = '' OR COALESCE(u.phone,'') ILIKE '%' || $1 || '%'
              OR COALESCE(u.display_name,'') ILIKE '%' || $1 || '%'
              OR COALESCE(u.user_status,'') ILIKE '%' || $1 || '%'
              OR COALESCE(u.pos_mode,'') ILIKE '%' || $1 || '%'
              OR COALESCE(u.job_title,'') ILIKE '%' || $1 || '%'
              OR COALESCE(u.id,'') ILIKE '%' || $1 || '%')
       ORDER BY u.owner_user_id NULLS FIRST, u.role, u.display_name`,
      [q, config.sheets.writeLine],
    );
    const line = config.sheets.writeLine;
    const shopIds = [
      ...new Set(result.rows.map((r) => shopOwnerId({ id: String(r.id), owner_user_id: r.owner_user_id as string })).filter(Boolean)),
    ];
    const emptyQuota: ShopQuotaFields = {
      max_devices_allowed: 1,
      devices_used: 0,
      devices_remaining: 1,
      max_staff_allowed: 0,
      staff_used: 0,
      staff_remaining: 0,
    };
    let quotaByShop = new Map<string, ShopQuotaFields>();
    if (shopIds.length) {
      const [users, devices, staff] = await Promise.all([
        getPool().query<{ id: string; owner_user_id: string | null; max_extra_devices: number; max_extra_staff: number }>(
          `SELECT id, owner_user_id,
                  COALESCE(max_extra_devices, 0)::int AS max_extra_devices,
                  COALESCE(max_extra_staff, 0)::int AS max_extra_staff
           FROM users WHERE COALESCE(pos_line, '5.0') = $1`,
          [line],
        ),
        getPool().query<AdminDeviceRow>(
          `SELECT id, user_id, phone, device_id, machine_no, model, platform,
                  app_version, device_status, is_primary_device, last_validated_at, owner_user_id
           FROM devices WHERE COALESCE(pos_line, '5.0') = $1`,
          [line],
        ),
        getPool().query<{ id: string; owner_user_id: string | null; user_status: string | null }>(
          `SELECT id, owner_user_id, user_status
           FROM users
           WHERE COALESCE(pos_line, '5.0') = $1
             AND NULLIF(owner_user_id, '') IS NOT NULL`,
          [line],
        ),
      ]);
      const userShopId = new Map<string, string>();
      const owners: Array<{ id: string; max_extra_devices: number; max_extra_staff: number }> = [];
      for (const u of users.rows) {
        const shop = shopOwnerId(u);
        userShopId.set(u.id, shop);
        if (shop === u.id) owners.push(u);
      }
      for (const id of shopIds) {
        if (!owners.some((o) => o.id === id)) {
          const row = users.rows.find((u) => u.id === id);
          owners.push({
            id,
            max_extra_devices: row?.max_extra_devices ?? 0,
            max_extra_staff: row?.max_extra_staff ?? 0,
          });
        }
      }
      quotaByShop = computeShopQuotaMap({
        owners,
        userShopId,
        devices: devices.rows,
        staff: staff.rows,
      });
    }
    const accounts = result.rows.map((r) => {
      const shopId = String(r.shop_owner_id || shopOwnerId({ id: String(r.id), owner_user_id: r.owner_user_id as string }));
      const qn = quotaByShop.get(shopId) || {
        ...emptyQuota,
        max_devices_allowed: 1 + Math.max(0, Number(r.shop_max_extra_devices) || 0),
        max_staff_allowed: Math.max(0, Number(r.shop_max_extra_staff) || 0),
        devices_remaining: 1 + Math.max(0, Number(r.shop_max_extra_devices) || 0),
        staff_remaining: Math.max(0, Number(r.shop_max_extra_staff) || 0),
      };
      return { ...r, ...qn };
    });
    res.json({ ok: true, accounts });
  } catch (err) {
    next(err);
  }
});

accountsRouter.get('/accounts/:id/devices', requirePermission('devices'), async (req, res, next) => {
  try {
    const result = await getPool().query(
      `SELECT d.id, d.user_id, d.phone, d.device_id, d.machine_no, d.model, d.platform,
              d.app_version, d.device_status, d.is_primary_device, d.last_validated_at,
              ${DEVICE_SHOP_SELECT_SQL},
              b.expires_at, b.plan_status,
              ${BILLING_DATE_SQL}
       FROM devices d
       ${deviceShopJoinSql('$2')}
       ${shopBillingLateral({
         userIdSql: 'd.user_id',
         phoneSql: `COALESCE(NULLIF(d.phone, ''), u.phone)`,
         ownerIdSql: `COALESCE(NULLIF(u.owner_user_id, ''), u.id)`,
         ownerPhoneSql: 'o.phone',
       })}
       WHERE COALESCE(d.pos_line, '5.0') = $2
         AND (d.owner_user_id = $1
          OR d.user_id = $1
          OR d.user_id IN (SELECT id FROM users WHERE owner_user_id = $1 AND COALESCE(pos_line, '5.0') = $2))
       ORDER BY d.is_primary_device DESC NULLS LAST, d.machine_no`,
      [req.params.id, config.sheets.writeLine],
    );
    res.json({ ok: true, devices: dedupeDevicesForAdmin(result.rows) });
  } catch (err) {
    next(err);
  }
});
