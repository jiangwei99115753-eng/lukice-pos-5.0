import { getPool } from '../db/pool';

export const BILLING_CONFIG_DEFAULTS: Record<string, string> = {
  BILLING_UNIT_AMOUNT: '100000',
  BILLING_UNIT_DAYS: '30',
  BILLING_MONTH_MONTHS: '6',
  BILLING_MONTH_AMOUNT: '600000',
  BILLING_YEAR_MONTHS: '12',
  BILLING_YEAR_AMOUNT: '1000000',
  BILLING_GRACE_DAYS: '3',
  BILLING_TRIAL_DAYS: '30',
  BILLING_LEGACY_GRANT_DAYS: '365',
  BILLING_EXEMPT_PHONES: '',
  BILLING_OPERATOR_PHONES: '',
};

export const BILLING_CONFIG_KEYS = Object.keys(BILLING_CONFIG_DEFAULTS);

export type RechargePlanKind = 'month' | 'year';

export type ResolvedRechargePlan = {
  plan: RechargePlanKind;
  months: number;
  amount: number;
  daysAdded: number;
  unitAmount: number;
  unitDays: number;
};

function num(raw: string | undefined, fallback: number): number {
  const n = Number(String(raw ?? '').trim());
  return Number.isFinite(n) && n > 0 ? n : fallback;
}

export function mergeBillingConfig(raw: Record<string, string> = {}): Record<string, string> {
  const out: Record<string, string> = { ...BILLING_CONFIG_DEFAULTS };
  for (const [k, v] of Object.entries(raw)) {
    if (!(k in BILLING_CONFIG_DEFAULTS)) continue;
    out[k] = String(v ?? '');
  }
  const unitAmount = num(out.BILLING_UNIT_AMOUNT, 100000);
  const monthMonths = num(out.BILLING_MONTH_MONTHS, 6);
  const yearMonths = num(out.BILLING_YEAR_MONTHS, 12);
  if (!String(out.BILLING_MONTH_AMOUNT || '').trim()) {
    out.BILLING_MONTH_AMOUNT = String(Math.round(unitAmount * monthMonths));
  }
  if (!String(out.BILLING_YEAR_AMOUNT || '').trim()) {
    out.BILLING_YEAR_AMOUNT = String(Math.round(unitAmount * yearMonths));
  }
  return out;
}

export function planPreview(cfg: Record<string, string>): {
  month: { months: number; amount: number; days: number };
  year: { months: number; amount: number; days: number };
} {
  const unitDays = num(cfg.BILLING_UNIT_DAYS, 30);
  const monthMonths = num(cfg.BILLING_MONTH_MONTHS, 6);
  const yearMonths = num(cfg.BILLING_YEAR_MONTHS, 12);
  const unitAmount = num(cfg.BILLING_UNIT_AMOUNT, 100000);
  const monthAmount = num(cfg.BILLING_MONTH_AMOUNT, unitAmount * monthMonths);
  const yearAmount = num(cfg.BILLING_YEAR_AMOUNT, unitAmount * yearMonths);
  return {
    month: { months: monthMonths, amount: monthAmount, days: Math.max(1, Math.round(monthMonths * unitDays)) },
    year: { months: yearMonths, amount: yearAmount, days: Math.max(1, Math.round(yearMonths * unitDays)) },
  };
}

/** Resolve recharge: month=6mo default, year=12mo. Explicit months/amount/days override. */
export function resolveRechargePlanFromConfig(
  cfg: Record<string, string>,
  input: { plan?: string; months?: number; amount?: number; days?: number },
): ResolvedRechargePlan {
  const merged = mergeBillingConfig(cfg);
  const preview = planPreview(merged);
  const plan: RechargePlanKind = String(input.plan || '').trim().toLowerCase() === 'year' ? 'year' : 'month';
  const base = plan === 'year' ? preview.year : preview.month;
  const unitAmount = num(merged.BILLING_UNIT_AMOUNT, 100000);
  const unitDays = num(merged.BILLING_UNIT_DAYS, 30);

  const monthsIn = Number(input.months);
  const amountIn = Number(input.amount);
  const daysIn = Number(input.days);

  const months = Number.isFinite(monthsIn) && monthsIn > 0 ? Math.floor(monthsIn) : base.months;
  const monthsOverridden = months !== base.months;
  const amountOverridden = Number.isFinite(amountIn) && amountIn > 0 && Math.round(amountIn) !== base.amount;

  let amount = base.amount;
  if (amountOverridden) amount = Math.round(amountIn);
  else if (monthsOverridden) amount = Math.round(unitAmount * months);

  const daysAdded =
    Number.isFinite(daysIn) && daysIn > 0 ? Math.floor(daysIn) : Math.max(1, Math.round(months * unitDays));

  return { plan, months, amount, daysAdded, unitAmount, unitDays };
}

export async function ensureBillingConfig(): Promise<Record<string, string>> {
  for (const [key, value] of Object.entries(BILLING_CONFIG_DEFAULTS)) {
    await getPool().query(
      `INSERT INTO billing_config (key, value, updated_at) VALUES ($1, $2, now())
       ON CONFLICT (key) DO NOTHING`,
      [key, value],
    );
  }
  return readBillingConfig();
}

export async function readBillingConfig(): Promise<Record<string, string>> {
  const res = await getPool().query<{ key: string; value: string }>('SELECT key, value FROM billing_config');
  const raw: Record<string, string> = {};
  for (const row of res.rows) raw[row.key] = row.value ?? '';
  return mergeBillingConfig(raw);
}

export async function writeBillingConfig(entries: Record<string, string>): Promise<Record<string, string>> {
  const next = mergeBillingConfig({ ...(await readBillingConfig()), ...entries });
  for (const key of BILLING_CONFIG_KEYS) {
    await getPool().query(
      `INSERT INTO billing_config (key, value, updated_at) VALUES ($1, $2, now())
       ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value, updated_at = now()`,
      [key, next[key] ?? ''],
    );
  }
  return readBillingConfig();
}
