import { readSheet } from './client';
import { getPool } from '../db/pool';
import { logger } from '../core/logger';
import { config } from '../core/config';
import { lineScopedId, type SheetSource } from '../core/legacyIsolation';
import {
  deriveIsTest,
  toBool,
  toDate,
  toInt,
  toJson,
  toNumber,
  toText,
  toTimestamp,
} from './mappers';
import { inferLedgerKind, isLedgerCashbook, isLedgerFx, isLedgerSale } from './ledgerKind';
import { isPlaceholderDeviceId } from '../ops/deviceList';

interface SyncResult {
  source: string;
  seen: number;
  upserted: number;
}

let ingestSource: SheetSource = {
  line: config.sheets.writeLine,
  spreadsheetId: config.sheets.spreadsheetId,
  writable: true,
};

function src(): SheetSource {
  return ingestSource;
}

function scoped(id: string): string {
  return lineScopedId(src().line, id, config.sheets.writeLine);
}

function posLine(): string {
  return src().line;
}

/** Map userId -> ownerUserId (self if none), for tagging ledger rows by shop. */
async function buildOwnerMap(): Promise<Map<string, string>> {
  const res = await getPool().query<{ id: string; owner_user_id: string | null }>(
    'SELECT id, owner_user_id FROM users WHERE pos_line = $1',
    [posLine()],
  );
  const map = new Map<string, string>();
  for (const r of res.rows) {
    map.set(r.id, r.owner_user_id && r.owner_user_id !== '' ? r.owner_user_id : r.id);
  }
  return map;
}

function ownerOf(map: Map<string, string>, userId: string | null): string | null {
  if (!userId) return null;
  const id = scoped(userId);
  return map.get(id) ?? id;
}

let ledgerCache: Record<string, string>[] | null = null;

async function tryReadSheet(name: string): Promise<Record<string, string>[]> {
  try {
    return (await readSheet(name, src().spreadsheetId)).rows;
  } catch {
    return [];
  }
}

/** Unified Ledger tab; also merges leftover legacy tabs until setup retires them. */
async function loadLedgerRows(): Promise<Record<string, string>[]> {
  if (ledgerCache) return ledgerCache;
  const byId = new Map<string, Record<string, string>>();
  for (const r of await tryReadSheet('Ledger')) {
    const id = toText(r.id) || `anon-${byId.size}`;
    byId.set(id, r);
  }
  const legacy: Array<[string, string]> = [
    ['SalesLedger', 'sale'],
    ['ExpenseLedger', 'expense'],
    ['SettlementObligation', 'settlement_obligation'],
    ['SettlementBatch', 'settlement'],
    ['SettlementLine', 'settlement_line'],
    ['FxExchangeLedger', 'fx'],
  ];
  for (const [name, fallbackKind] of legacy) {
    for (const r of await tryReadSheet(name)) {
      if (!r.kind) r.kind = fallbackKind;
      const id = toText(r.id);
      if (!id || byId.has(id)) continue;
      byId.set(id, r);
    }
  }
  ledgerCache = [...byId.values()];
  return ledgerCache;
}

async function recordSync(res: SyncResult, error?: string): Promise<void> {
  await getPool().query(
    `INSERT INTO sync_state (source, last_run_at, last_ok_at, rows_seen, rows_upserted, last_error)
     VALUES ($1, now(), $2, $3, $4, $5)
     ON CONFLICT (source) DO UPDATE SET
       last_run_at = now(),
       last_ok_at = COALESCE($2, sync_state.last_ok_at),
       rows_seen = $3,
       rows_upserted = $4,
       last_error = $5`,
    [res.source, error ? null : new Date().toISOString(), res.seen, res.upserted, error ?? null],
  );
}

async function ingestUsers(): Promise<SyncResult> {
  const rows = await tryReadSheet('Users');
  let upserted = 0;
  for (const r of rows) {
    const id = scoped(toText(r.id) || '');
    if (!id) continue;
    const salt = toText(r.passwordSalt) || '';
    const hash = toText(r.passwordHash) || '';
    const owner = toText(r.ownerUserId) ? scoped(toText(r.ownerUserId) || '') : null;
    await getPool().query(
      `INSERT INTO users (id, phone, display_name, role, user_status, allowed_menu_prefixes,
        pos_mode, max_extra_devices, max_extra_staff, owner_user_id, job_title,
        password_salt, password_hash, password_updated_at, created_at, updated_at, synced_at, pos_line, ui_locale)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,
         NULLIF($14,''), NULLIF($15,''), CASE WHEN $15 <> '' THEN now() ELSE NULL END, $12,$13, now(), $16, COALESCE($17,''))
       ON CONFLICT (id) DO UPDATE SET
         phone=$2, display_name=$3, role=$4, user_status=$5, allowed_menu_prefixes=$6,
         pos_mode=$7, max_extra_devices=$8, max_extra_staff=$9, owner_user_id=$10, job_title=$11,
         password_salt=CASE WHEN $14 <> '' THEN $14 ELSE users.password_salt END,
         password_hash=CASE WHEN $15 <> '' THEN $15 ELSE users.password_hash END,
         password_updated_at=CASE WHEN $15 <> '' THEN now() ELSE users.password_updated_at END,
         created_at=$12, updated_at=$13, synced_at=now(), pos_line=$16,
         ui_locale=COALESCE(NULLIF($17,''), users.ui_locale)`,
      [
        id,
        toText(r.phone),
        toText(r.displayName),
        toText(r.role),
        toText(r.userStatus),
        toText(r.allowedMenuPrefixes),
        toText(r.posMode),
        toInt(r.maxExtraDevices),
        toInt(r.maxExtraStaff),
        owner,
        toText(r.jobTitle),
        toTimestamp(r.createdAt),
        toTimestamp(r.updatedAt),
        salt,
        hash,
        posLine(),
        toText(r.uiLocale) || '',
      ],
    );
    upserted += 1;
  }
  return { source: 'Users', seen: rows.length, upserted };
}

async function ingestDevices(): Promise<SyncResult> {
  const rows = await tryReadSheet('Devices');
  const ids: string[] = [];
  let upserted = 0;
  for (const r of rows) {
    const id = scoped(toText(r.id) || '');
    if (!id) continue;
    ids.push(id);
    await getPool().query(
      `INSERT INTO devices (id, user_id, phone, device_id, platform, manufacturer, model,
        app_version, p9_match, device_status, owner_user_id, machine_no, is_primary_device,
        last_validated_at, created_at, updated_at, synced_at, pos_line, lock_status, fail_count)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16, now(), $17,$18,$19)
       ON CONFLICT (id) DO UPDATE SET
         user_id=$2, phone=$3, device_id=$4, platform=$5, manufacturer=$6, model=$7,
         app_version=$8, p9_match=$9, device_status=$10, owner_user_id=$11, machine_no=$12,
         is_primary_device=$13, last_validated_at=$14, created_at=$15, updated_at=$16, synced_at=now(),
         pos_line=$17, lock_status=$18, fail_count=$19`,
      [
        id,
        toText(r.userId) ? scoped(toText(r.userId) || '') : null,
        toText(r.phone),
        toText(r.deviceId),
        toText(r.platform),
        toText(r.manufacturer),
        toText(r.model),
        toText(r.appVersion),
        toText(r.p9Match),
        toText(r.deviceStatus),
        toText(r.ownerUserId) ? scoped(toText(r.ownerUserId) || '') : null,
        toText(r.machineNo),
        toBool(r.isPrimaryDevice),
        toTimestamp(r.lastValidatedAt),
        toTimestamp(r.createdAt),
        toTimestamp(r.updatedAt),
        posLine(),
        toText(r.lockStatus),
        toInt(r.failCount),
      ],
    );
    upserted += 1;
  }
  if (src().writable && ids.length) {
    const del = await getPool().query(
      `DELETE FROM devices WHERE pos_line = $1 AND NOT (id = ANY($2::text[]))`,
      [posLine(), ids],
    );
    if (del.rowCount) {
      logger.info({ posLine: posLine(), pruned: del.rowCount }, 'devices ingest pruned stale pg rows');
    }
  }
  return { source: 'Devices', seen: rows.length, upserted };
}

async function ingestSales(owners: Map<string, string>): Promise<SyncResult> {
  const all = await loadLedgerRows();
  const rows = all.filter((r) => isLedgerSale(inferLedgerKind(r)));
  let upserted = 0;
  for (const r of rows) {
    const id = scoped(toText(r.id) || '');
    if (!id) continue;
    const isTest = deriveIsTest(r);
    if (isTest && !config.sync.ingestIncludeTest) continue;
    const kind = inferLedgerKind(r);
    await getPool().query(
      `INSERT INTO sales_ledger (id, event_type, original_sale_id, device_id, user_id, owner_user_id,
        local_id, order_no, items_json, quantity, subtotal, discount_type, discount_value, discount,
        total, payment_method, received_amount, change_amount, vip_user_id, vip_number, note, reason,
        created_by, created_at, uploaded_at, machine_no, is_test, synced_at, pos_line)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21,$22,$23,$24,$25,$26,$27, now(), $28)
       ON CONFLICT (id) DO UPDATE SET
         event_type=$2, original_sale_id=$3, device_id=$4, user_id=$5, owner_user_id=$6, local_id=$7,
         order_no=$8, items_json=$9, quantity=$10, subtotal=$11, discount_type=$12, discount_value=$13,
         discount=$14, total=$15, payment_method=$16, received_amount=$17, change_amount=$18,
         vip_user_id=$19, vip_number=$20, note=$21, reason=$22, created_by=$23, created_at=$24,
         uploaded_at=$25, machine_no=$26, is_test=$27, synced_at=now(), pos_line=$28`,
      [
        id,
        toText(r.eventType) || (kind === 'refund' ? 'refund' : 'sale'),
        toText(r.originalSaleId) ? scoped(toText(r.originalSaleId) || '') : null,
        toText(r.deviceId) ? scoped(toText(r.deviceId) || '') : null,
        toText(r.userId) ? scoped(toText(r.userId) || '') : null,
        ownerOf(owners, toText(r.userId)),
        toText(r.localId),
        toText(r.orderNo),
        JSON.stringify(toJson(r.itemsJson) ?? null),
        toNumber(r.quantity),
        toNumber(r.subtotal),
        toText(r.discountType),
        toNumber(r.discountValue),
        toNumber(r.discount),
        toNumber(r.total) ?? toNumber(r.income) ?? toNumber(r.expense),
        toText(r.paymentMethod),
        toNumber(r.receivedAmount),
        toNumber(r.changeAmount),
        toText(r.vipUserId),
        toText(r.vipNumber),
        toText(r.note),
        toText(r.reason),
        toText(r.createdBy) || toText(r.recipient),
        toTimestamp(r.createdAt),
        toTimestamp(r.uploadedAt),
        toText(r.machineNo),
        isTest,
        posLine(),
      ],
    );
    upserted += 1;
  }
  return { source: 'SalesLedger', seen: rows.length, upserted };
}

async function ingestExpenses(owners: Map<string, string>): Promise<SyncResult> {
  const all = await loadLedgerRows();
  const rows = all.filter((r) => isLedgerCashbook(inferLedgerKind(r)));
  let upserted = 0;
  for (const r of rows) {
    const id = scoped(toText(r.id) || '');
    if (!id) continue;
    const isTest = deriveIsTest(r);
    if (isTest && !config.sync.ingestIncludeTest) continue;
    const kind = inferLedgerKind(r);
    const source =
      toText(r.source) || (kind === 'settlement' ? 'supplier_settlement' : null);
    const type =
      toText(r.type) || (kind === 'settlement' ? 'supplier_settlement' : null);
    const { currency, amount } = resolveExpenseCurrencyAmount(r, kind);
    const cashKind = kind === 'income' ? 'income' : kind === 'settlement' ? 'expense' : kind;
    await getPool().query(
      `INSERT INTO expense_ledger (id, device_id, user_id, owner_user_id, business_date, type,
        category, amount, payment_method, note, source, source_id, supplier_name, created_by,
        created_at, uploaded_at, machine_no, is_test, synced_at, pos_line, currency, kind)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18, now(), $19, $20, $21)
       ON CONFLICT (id) DO UPDATE SET
         device_id=$2, user_id=$3, owner_user_id=$4, business_date=$5, type=$6, category=$7,
         amount=$8, payment_method=$9, note=$10, source=$11, source_id=$12, supplier_name=$13,
         created_by=$14, created_at=$15, uploaded_at=$16, machine_no=$17, is_test=$18, synced_at=now(),
         pos_line=$19, currency=$20, kind=$21`,
      [
        id,
        toText(r.deviceId) ? scoped(toText(r.deviceId) || '') : null,
        toText(r.userId) ? scoped(toText(r.userId) || '') : null,
        ownerOf(owners, toText(r.userId)),
        toDate(r.date) || toDate(r.settleDate) || toDate(r.createdAt),
        type,
        toText(r.category) || toText(r.supplierName) || toText(r.title),
        amount,
        toText(r.paymentMethod),
        toText(r.note),
        source,
        toText(r.sourceId) ? scoped(toText(r.sourceId) || '') : kind === 'settlement' ? id : null,
        toText(r.supplierName),
        toText(r.createdBy) || toText(r.recipient),
        toTimestamp(r.createdAt),
        toTimestamp(r.uploadedAt),
        toText(r.machineNo),
        isTest,
        posLine(),
        currency,
        cashKind === 'income' ? 'income' : 'expense',
      ],
    );
    upserted += 1;
  }
  return { source: 'ExpenseLedger', seen: rows.length, upserted };
}

/** Prefer explicit currency; else infer from usd/thb/cny/hkd/usdt columns. */
function resolveExpenseCurrencyAmount(
  r: Record<string, string>,
  kind: string,
): { currency: string; amount: number | null } {
  const explicit = (toText(r.currency) || '').toUpperCase();
  for (const key of ['usd', 'thb', 'cny', 'hkd', 'usdt'] as const) {
    const n = toNumber(r[key]);
    if (n != null && n !== 0) {
      return { currency: key.toUpperCase(), amount: n };
    }
  }
  const lakAmount =
    kind === 'income'
      ? toNumber(r.income) ?? toNumber(r.amount) ?? toNumber(r.totalAmount)
      : toNumber(r.expense) ?? toNumber(r.amount) ?? toNumber(r.totalAmount);
  if (explicit && ['LAK', 'CNY', 'HKD', 'USD', 'USDT', 'THB'].includes(explicit)) {
    return { currency: explicit, amount: lakAmount };
  }
  return { currency: 'LAK', amount: lakAmount };
}

async function ingestFx(owners: Map<string, string>): Promise<SyncResult> {
  const rows = (await loadLedgerRows()).filter((r) => isLedgerFx(inferLedgerKind(r)));
  let upserted = 0;
  for (const r of rows) {
    const id = scoped(toText(r.id) || '');
    if (!id) continue;
    const isTest = deriveIsTest(r);
    if (isTest && !config.sync.ingestIncludeTest) continue;
    await getPool().query(
      `INSERT INTO fx_exchange_ledger (id, event_type, original_exchange_id, device_id, user_id,
        owner_user_id, business_date, from_currency, from_amount, to_currency, to_amount,
        from_rate_to_lak, to_rate_to_lak, rate_source, note, reason, created_by, created_at,
        uploaded_at, machine_no, is_test, synced_at, pos_line)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21, now(), $22)
       ON CONFLICT (id) DO UPDATE SET
         event_type=$2, original_exchange_id=$3, device_id=$4, user_id=$5, owner_user_id=$6,
         business_date=$7, from_currency=$8, from_amount=$9, to_currency=$10, to_amount=$11,
         from_rate_to_lak=$12, to_rate_to_lak=$13, rate_source=$14, note=$15, reason=$16,
         created_by=$17, created_at=$18, uploaded_at=$19, machine_no=$20, is_test=$21, synced_at=now(),
         pos_line=$22`,
      [
        id,
        toText(r.eventType),
        toText(r.originalExchangeId) ? scoped(toText(r.originalExchangeId) || '') : null,
        toText(r.deviceId) ? scoped(toText(r.deviceId) || '') : null,
        toText(r.userId) ? scoped(toText(r.userId) || '') : null,
        ownerOf(owners, toText(r.userId)),
        toDate(r.businessDate) || toDate(r.date),
        toText(r.fromCurrency),
        toNumber(r.fromAmount),
        toText(r.toCurrency),
        toNumber(r.toAmount),
        toNumber(r.fromRateToLak),
        toNumber(r.toRateToLak),
        toText(r.rateSource),
        toText(r.note),
        toText(r.reason),
        toText(r.createdBy) || toText(r.recipient),
        toTimestamp(r.createdAt),
        toTimestamp(r.uploadedAt),
        toText(r.machineNo),
        isTest,
        posLine(),
      ],
    );
    upserted += 1;
  }
  return { source: 'FxExchangeLedger', seen: rows.length, upserted };
}

async function ingestPosAudit(): Promise<SyncResult> {
  let rows = await tryReadSheet('_PosAudit');
  if (!rows.length) rows = await tryReadSheet('AuditLog');
  let upserted = 0;
  for (const r of rows) {
    const rawId = toText(r.id);
    if (!rawId) continue;
    const id = scoped(rawId);
    const exists = await getPool().query(
      `SELECT 1 FROM error_events WHERE source = 'gas' AND pos_line = $2 AND context->>'id' = $1 LIMIT 1`,
      [id, posLine()],
    );
    if (exists.rows[0]) continue;
    const ts = toTimestamp(r.ts) || toTimestamp(r.createdAt);
    const action = toText(r.action) || toText(r.op);
    const code = toText(r.code);
    const message = `${action || 'pos'} ${toText(r.result) || toText(r.message) || 'fail'} ${code || ''}`.trim();
    if (!message || message === 'pos fail') continue;
    await getPool().query(
      `INSERT INTO error_events (source, level, owner_user_id, device_id, code, message, context, pos_line)
       VALUES ('gas', 'warn', $1, $2, $3, $4, $5::jsonb, $6)`,
      [
        toText(r.userId) ? scoped(toText(r.userId) || '') : null,
        toText(r.deviceId) ? scoped(toText(r.deviceId) || '') : null,
        code || null,
        message.slice(0, 2000),
        JSON.stringify({
          id,
          ts,
          phone: toText(r.phone),
          detail: toText(r.detail) || toText(r.message),
          action,
        }),
        posLine(),
      ],
    );
    upserted += 1;
  }
  return { source: '_PosAudit', seen: rows.length, upserted };
}

async function ingestMerchantBilling(): Promise<SyncResult> {
  let rows = await tryReadSheet('Devices');
  const hasBilling = rows.some((r) => toText(r.planStatus) || toText(r.expiresAt));
  if (!hasBilling) {
    const legacy = await tryReadSheet('MerchantBilling');
    if (legacy.length) rows = legacy;
  } else {
    rows = rows.filter((r) => toText(r.userId) && toText(r.deviceId));
  }
  let upserted = 0;
  const keepDeviceIds: string[] = [];
  for (const r of rows) {
    const userId = scoped(toText(r.userId) || '');
    const deviceId = toText(r.deviceId) || '';
    if (!userId) continue;
    if (deviceId && isPlaceholderDeviceId(deviceId)) continue;
    if (!toText(r.expiresAt) && !toText(r.planStatus)) continue;
    if (deviceId) keepDeviceIds.push(deviceId);
    await getPool().query(
      `INSERT INTO merchant_billing (
         user_id, phone, display_name, plan_status, expires_at,
         last_recharge_at, last_recharge_amount, total_paid, device_id, machine_no, synced_at, pos_line)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10, now(), $11)
       ON CONFLICT (user_id, device_id) DO UPDATE SET
         phone=$2, display_name=$3, plan_status=$4, expires_at=$5,
         last_recharge_at=$6, last_recharge_amount=$7, total_paid=$8,
         machine_no=$10, synced_at=now(), pos_line=$11`,
      [
        userId,
        toText(r.phone),
        toText(r.displayName) || toText(r.phone),
        toText(r.planStatus),
        toTimestamp(r.expiresAt),
        toTimestamp(r.lastRechargeAt),
        toNumber(r.lastRechargeAmount),
        toNumber(r.totalPaid),
        deviceId,
        toText(r.machineNo),
        posLine(),
      ],
    );
    upserted += 1;
  }
  if (src().writable) {
    await getPool().query(
      `DELETE FROM merchant_billing
        WHERE pos_line = $1
          AND COALESCE(device_id, '') <> ''
          AND device_id ~* '^(diag|test|fake|placeholder)([-_]|$)'`,
      [posLine()],
    );
    if (keepDeviceIds.length) {
      await getPool().query(
        `DELETE FROM merchant_billing
          WHERE pos_line = $1
            AND COALESCE(device_id, '') <> ''
            AND NOT (device_id = ANY($2::text[]))`,
        [posLine(), keepDeviceIds],
      );
    }
  }
  return { source: 'MerchantBilling', seen: rows.length, upserted };
}

async function ingestRechargeLog(): Promise<SyncResult> {
  const rows = await tryReadSheet('RechargeLog');
  let upserted = 0;
  for (const r of rows) {
    const id = scoped(toText(r.id) || '');
    if (!id) continue;
    await getPool().query(
      `INSERT INTO recharge_log (
         id, user_id, phone, display_name, amount, days_added,
         expires_at_before, expires_at_after, operator_phone, operator_user_id,
         note, created_at, device_id, machine_no, ops_fee_amount, op_type, synced_at, pos_line)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16, now(), $17)
       ON CONFLICT (id) DO UPDATE SET
         user_id=$2, phone=$3, display_name=$4, amount=$5, days_added=$6,
         expires_at_before=$7, expires_at_after=$8, operator_phone=$9, operator_user_id=$10,
         note=$11, created_at=$12, device_id=$13, machine_no=$14, ops_fee_amount=$15, op_type=$16,
         synced_at=now(), pos_line=$17`,
      [
        id,
        toText(r.userId) ? scoped(toText(r.userId) || '') : null,
        toText(r.phone),
        toText(r.displayName),
        toNumber(r.amount),
        toNumber(r.daysAdded),
        toTimestamp(r.expiresAtBefore),
        toTimestamp(r.expiresAtAfter),
        toText(r.operatorPhone),
        toText(r.operatorUserId),
        toText(r.note),
        toTimestamp(r.createdAt),
        toText(r.deviceId),
        toText(r.machineNo),
        toNumber(r.opsFeeAmount),
        toText(r.opType),
        posLine(),
      ],
    );
    upserted += 1;
  }
  return { source: 'RechargeLog', seen: rows.length, upserted };
}

async function ingestSettlementObligations(owners: Map<string, string>): Promise<SyncResult> {
  const rows = (await loadLedgerRows()).filter((r) => inferLedgerKind(r) === 'settlement_obligation');
  let upserted = 0;
  for (const r of rows) {
    const id = scoped(toText(r.id) || '');
    if (!id) continue;
    await getPool().query(
      `INSERT INTO settlement_obligation (
         id, sale_id, sale_item_id, order_no, product_id, product_name, qty, sold_at,
         supplier_name, default_cost, settled_qty, status, user_id, owner_user_id, device_id,
         created_at, updated_at, synced_at, pos_line)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17, now(), $18)
       ON CONFLICT (id) DO UPDATE SET
         sale_id=$2, sale_item_id=$3, order_no=$4, product_id=$5, product_name=$6, qty=$7, sold_at=$8,
         supplier_name=$9, default_cost=$10, settled_qty=$11, status=$12, user_id=$13, owner_user_id=$14,
         device_id=$15, created_at=$16, updated_at=$17, synced_at=now(), pos_line=$18`,
      [
        id,
        toText(r.saleId) ? scoped(toText(r.saleId) || '') : null,
        toText(r.saleItemId),
        toText(r.orderNo),
        toText(r.productId),
        toText(r.productName),
        toNumber(r.qty),
        toTimestamp(r.soldAt),
        toText(r.supplierName),
        toNumber(r.defaultCost),
        toNumber(r.settledQty),
        toText(r.status),
        toText(r.userId) ? scoped(toText(r.userId) || '') : null,
        ownerOf(owners, toText(r.userId)),
        toText(r.deviceId) ? scoped(toText(r.deviceId) || '') : null,
        toTimestamp(r.createdAt),
        toTimestamp(r.updatedAt),
        posLine(),
      ],
    );
    upserted += 1;
  }
  return { source: 'SettlementObligation', seen: rows.length, upserted };
}

async function ingestSettlementBatches(owners: Map<string, string>): Promise<SyncResult> {
  const rows = (await loadLedgerRows()).filter((r) => inferLedgerKind(r) === 'settlement');
  let upserted = 0;
  for (const r of rows) {
    const id = scoped(toText(r.id) || '');
    if (!id) continue;
    await getPool().query(
      `INSERT INTO settlement_batch (
         id, user_id, owner_user_id, device_id, supplier_name, settle_date, payment_method,
         status, total_amount, expense_id, note, created_by, created_at, uploaded_at, synced_at, pos_line)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14, now(), $15)
       ON CONFLICT (id) DO UPDATE SET
         user_id=$2, owner_user_id=$3, device_id=$4, supplier_name=$5, settle_date=$6, payment_method=$7,
         status=$8, total_amount=$9, expense_id=$10, note=$11, created_by=$12, created_at=$13,
         uploaded_at=$14, synced_at=now(), pos_line=$15`,
      [
        id,
        toText(r.userId) ? scoped(toText(r.userId) || '') : null,
        ownerOf(owners, toText(r.userId)),
        toText(r.deviceId) ? scoped(toText(r.deviceId) || '') : null,
        toText(r.supplierName) || toText(r.recipient),
        toDate(r.settleDate) || toDate(r.date),
        toText(r.paymentMethod),
        toText(r.status) || 'posted',
        toNumber(r.totalAmount) ?? toNumber(r.amount) ?? toNumber(r.expense),
        toText(r.expenseId) ? scoped(toText(r.expenseId) || '') : id,
        toText(r.note),
        toText(r.createdBy) || toText(r.recipient),
        toTimestamp(r.createdAt),
        toTimestamp(r.uploadedAt),
        posLine(),
      ],
    );
    upserted += 1;
  }
  return { source: 'SettlementBatch', seen: rows.length, upserted };
}

async function ingestSettlementLines(owners: Map<string, string>): Promise<SyncResult> {
  const rows = (await loadLedgerRows()).filter((r) => inferLedgerKind(r) === 'settlement_line');
  let upserted = 0;
  for (const r of rows) {
    const id = scoped(toText(r.id) || '');
    if (!id) continue;
    await getPool().query(
      `INSERT INTO settlement_line (
         id, batch_id, obligation_id, sale_id, sale_item_id, product_id, product_name,
         settle_qty, settle_unit_price, settle_amount, supplier_name, user_id, owner_user_id,
         status, created_at, uploaded_at, synced_at, pos_line)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16, now(), $17)
       ON CONFLICT (id) DO UPDATE SET
         batch_id=$2, obligation_id=$3, sale_id=$4, sale_item_id=$5, product_id=$6, product_name=$7,
         settle_qty=$8, settle_unit_price=$9, settle_amount=$10, supplier_name=$11, user_id=$12,
         owner_user_id=$13, status=$14, created_at=$15, uploaded_at=$16, synced_at=now(), pos_line=$17`,
      [
        id,
        toText(r.batchId) ? scoped(toText(r.batchId) || '') : null,
        toText(r.obligationId) ? scoped(toText(r.obligationId) || '') : null,
        toText(r.saleId) ? scoped(toText(r.saleId) || '') : null,
        toText(r.saleItemId),
        toText(r.productId),
        toText(r.productName),
        toNumber(r.settleQty),
        toNumber(r.settleUnitPrice),
        toNumber(r.settleAmount),
        toText(r.supplierName),
        toText(r.userId) ? scoped(toText(r.userId) || '') : null,
        ownerOf(owners, toText(r.userId)),
        toText(r.status),
        toTimestamp(r.createdAt),
        toTimestamp(r.uploadedAt),
        posLine(),
      ],
    );
    upserted += 1;
  }
  return { source: 'SettlementLine', seen: rows.length, upserted };
}

async function ingestWaTargets(): Promise<SyncResult> {
  const rows = await tryReadSheet('_WhatsAppTargets');
  let upserted = 0;
  const is50 = posLine() === '5.0';
  const enabledDefault = !is50;
  for (const r of rows) {
    const shopKey = scoped(toText(r.shopKey) || '');
    if (!shopKey) continue;
    const enabled = toText(r.enabled) == null ? enabledDefault : toBool(r.enabled);
    const sendDaily = is50
      ? false
      : r.sendDaily == null || toText(r.sendDaily) == null
        ? true
        : toBool(r.sendDaily);
    const sendMonthly = is50
      ? false
      : r.sendMonthly == null || toText(r.sendMonthly) == null
        ? true
        : toBool(r.sendMonthly);
    const reportScope = String(toText(r.reportScope) || '').trim().toLowerCase();
    const machineNo = r.machineNo == null || toText(r.machineNo) == null ? '' : String(r.machineNo).trim();
    if (is50) {
      await getPool().query(
        `INSERT INTO wa_targets (shop_key, display_name, whatsapp_to, enabled, send_daily, send_monthly, report_scope, machine_no, synced_at, pos_line)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8, now(), $9)
         ON CONFLICT (shop_key) DO UPDATE SET
           display_name=$2, whatsapp_to=$3, synced_at=now(),
           pos_line=COALESCE(wa_targets.pos_line, $9)`,
        [shopKey, toText(r.displayName), toText(r.whatsappTo), enabled, sendDaily, sendMonthly, reportScope, machineNo, posLine()],
      );
    } else {
      await getPool().query(
        `INSERT INTO wa_targets (shop_key, display_name, whatsapp_to, enabled, send_daily, send_monthly, report_scope, machine_no, synced_at, pos_line)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8, now(), $9)
         ON CONFLICT (shop_key) DO UPDATE SET
           display_name=$2, whatsapp_to=$3, enabled=$4, send_daily=$5, send_monthly=$6,
           report_scope=$7, machine_no=$8, synced_at=now(), pos_line=$9`,
        [shopKey, toText(r.displayName), toText(r.whatsappTo), enabled, sendDaily, sendMonthly, reportScope, machineNo, posLine()],
      );
    }
    upserted += 1;
  }
  return { source: '_WhatsAppTargets', seen: rows.length, upserted };
}

const LEDGER_INGEST_SOURCES = [
  'SalesLedger',
  'ExpenseLedger',
  'SettlementObligation',
  'SettlementBatch',
  'SettlementLine',
  'FxExchangeLedger',
];

async function runIngestOne(only?: string[]): Promise<SyncResult[]> {
  ledgerCache = null;
  const results: SyncResult[] = [];
  const allow = only && only.length > 0 ? new Set(only) : null;
  if (allow && allow.has('Ledger')) {
    LEDGER_INGEST_SOURCES.forEach((n) => allow.add(n));
  }
  const steps: Array<{ name: string; fn: (owners: Map<string, string>) => Promise<SyncResult> }> = [
    { name: 'Users', fn: () => ingestUsers() },
    { name: 'Devices', fn: () => ingestDevices() },
    { name: 'MerchantBilling', fn: () => ingestMerchantBilling() },
    ...(src().writable
      ? []
      : [
          { name: 'RechargeLog', fn: () => ingestRechargeLog() },
          { name: '_WhatsAppTargets', fn: () => ingestWaTargets() },
        ]),
    { name: '_PosAudit', fn: () => ingestPosAudit() },
    { name: 'SalesLedger', fn: (o) => ingestSales(o) },
    { name: 'ExpenseLedger', fn: (o) => ingestExpenses(o) },
    { name: 'FxExchangeLedger', fn: (o) => ingestFx(o) },
    { name: 'SettlementObligation', fn: (o) => ingestSettlementObligations(o) },
    { name: 'SettlementBatch', fn: (o) => ingestSettlementBatches(o) },
    { name: 'SettlementLine', fn: (o) => ingestSettlementLines(o) },
  ];

  let owners = new Map<string, string>();
  for (const step of steps) {
    if (allow && !allow.has(step.name)) continue;
    const labeled = `${src().line}:${step.name}`;
    try {
      const res = await step.fn(owners);
      const tagged = { ...res, source: labeled };
      await recordSync(tagged);
      results.push(tagged);
      if (step.name === 'Devices') owners = await buildOwnerMap();
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      logger.error({ err, source: labeled }, 'ingest step failed');
      await recordSync({ source: labeled, seen: 0, upserted: 0 }, message);
      results.push({ source: labeled, seen: 0, upserted: 0 });
    }
  }
  return results;
}

/** Full ingest: write line + optional 2.0/4.0 read-only sources. */
export async function runIngest(only?: string[]): Promise<SyncResult[]> {
  const sources = config.sheets.sources.length
    ? config.sheets.sources
    : [
        {
          line: config.sheets.writeLine,
          spreadsheetId: config.sheets.spreadsheetId,
          writable: true,
        },
      ];
  const results: SyncResult[] = [];
  for (const source of sources) {
    if (!source.spreadsheetId) continue;
    ingestSource = source;
    logger.info({ line: source.line, writable: source.writable }, 'ingest line');
    results.push(...(await runIngestOne(only)));
  }
  ingestSource = {
    line: config.sheets.writeLine,
    spreadsheetId: config.sheets.spreadsheetId,
    writable: true,
  };
  return results;
}
