import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  parseWaCreateMerchantText,
  passwordFromPhoneTail,
  resolveMerchantType,
  formatCreateSuccessReply,
} from '../src/wa/inboundMerchantParse';

test('parseWaCreateMerchantText simplified', () => {
  const p = parseWaCreateMerchantText('开户&Luckie Tour&2094184265&旅游');
  assert.ok(p);
  assert.equal(p!.displayName, 'Luckie Tour');
  assert.equal(p!.phone, '2094184265');
  assert.equal(p!.profile.posMode, 'retail');
  assert.equal(p!.profile.prefixes, 'c');
  assert.equal(passwordFromPhoneTail(p!.phone), '184265');
  assert.equal(formatCreateSuccessReply(p!.useTraditional), '开户成功');
});

test('parseWaCreateMerchantText traditional', () => {
  const p = parseWaCreateMerchantText('開戶&Saysana&2059725770&餐飲');
  assert.ok(p);
  assert.equal(p!.profile.posMode, 'restaurant');
  assert.equal(p!.profile.prefixes, 'l+j');
  assert.equal(p!.useTraditional, true);
  assert.equal(formatCreateSuccessReply(p!.useTraditional), '開戶成功');
});

test('parseWaCreateMerchantText massage', () => {
  const p = parseWaCreateMerchantText('开户&万荣SPA&02099115753&按摩');
  assert.ok(p);
  assert.equal(p!.profile.prefixes, 'p');
  assert.equal(passwordFromPhoneTail('02099115753'), '115753');
});

test('parseWaCreateMerchantText rejects wrong segment count', () => {
  assert.equal(parseWaCreateMerchantText('开户&Only&Two'), null);
  assert.equal(parseWaCreateMerchantText('充值&A&B&C'), null);
});

test('resolveMerchantType accepts prefix shorthand', () => {
  const p = resolveMerchantType('p');
  assert.ok(p);
  assert.equal(p!.prefixes, 'p');
});
