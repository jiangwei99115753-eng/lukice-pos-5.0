import { createHash, randomUUID } from 'node:crypto';

/** Must match GAS CONFIG.HASH_ROUNDS + hashPassword_ (sha256 hex, salt:password). */
export const MERCHANT_HASH_ROUNDS = 5000;

export function merchantSha256Hex(value: string): string {
  return createHash('sha256').update(value, 'utf8').digest('hex');
}

export function hashMerchantPassword(password: string, salt: string, rounds = MERCHANT_HASH_ROUNDS): string {
  let hash = `${salt}:${password}`;
  for (let i = 0; i < rounds; i += 1) {
    hash = merchantSha256Hex(hash);
  }
  return hash;
}

/** Same shape as GAS randomSecret_(): uuid.uuid */
export function newMerchantSalt(): string {
  return `${randomUUID()}.${randomUUID()}`;
}

export function newMerchantCredentials(password: string): { id: string; salt: string; hash: string } {
  const salt = newMerchantSalt();
  return { id: randomUUID(), salt, hash: hashMerchantPassword(password, salt) };
}
