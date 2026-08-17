import { test } from 'node:test';
import assert from 'node:assert/strict';
import { parseWaHealthJson, parseWaQrResponse } from '../src/wa/gateway';

test('parseWaHealthJson reads CE /health', () => {
  const h = parseWaHealthJson({
    ok: true,
    waReady: true,
    hasQr: false,
    lastError: null,
    reportScheduler: true,
    reportTimeZone: 'Asia/Vientiane',
  });
  assert.equal(h.ok, true);
  assert.equal(h.waReady, true);
  assert.equal(h.hasQr, false);
  assert.equal(h.lastError, null);
  assert.equal(h.reportTimeZone, 'Asia/Vientiane');
});

test('parseWaQrResponse detects already linked HTML', () => {
  const html = Buffer.from(
    '<html><body style="font-family:sans-serif;padding:24px"><h1>Already linked</h1><p>WhatsApp session is ready.</p></body></html>',
  );
  const qr = parseWaQrResponse('text/html; charset=utf-8', html);
  assert.equal(qr.alreadyLinked, true);
  assert.equal(qr.dataUrl, undefined);
});

test('parseWaQrResponse extracts data URL from HTML img', () => {
  const html = Buffer.from('<html><img src="data:image/png;base64,AAA="></html>');
  const qr = parseWaQrResponse('text/html', html);
  assert.equal(qr.alreadyLinked, false);
  assert.equal(qr.dataUrl, 'data:image/png;base64,AAA=');
  assert.equal(qr.mime, 'image/png');
});

test('parseWaQrResponse wraps raw PNG', () => {
  const png = Buffer.from([0x89, 0x50, 0x4e, 0x47]);
  const qr = parseWaQrResponse('image/png', png);
  assert.equal(qr.alreadyLinked, false);
  assert.equal(qr.mime, 'image/png');
  assert.equal(qr.dataUrl?.startsWith('data:image/png;base64,'), true);
});
