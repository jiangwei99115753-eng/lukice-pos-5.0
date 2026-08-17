import jsQR from 'jsqr';
import jpeg from 'jpeg-js';
import { PNG } from 'pngjs';

export type ApproveQrPayload = {
  phone: string;
  deviceId: string;
  registrationId: string;
};

/** Laos-ish digits: drop 856 / leading 0. */
export function waDigits(phone: string): string {
  let d = String(phone || '').replace(/\D/g, '');
  if (d.startsWith('856')) d = d.slice(3);
  if (d.startsWith('0')) d = d.slice(1);
  return d;
}

export function phonesMatchWa(a: string, b: string): boolean {
  const da = waDigits(a);
  const db = waDigits(b);
  if (!da || !db) return false;
  if (da === db) return true;
  if (da.length >= 8 && db.length >= 8) return da.endsWith(db) || db.endsWith(da);
  return false;
}

/** Extract phone digits from a WhatsApp JID. Groups / LID return ''. */
export function jidToPhone(jid: string): string {
  const s = String(jid || '').trim();
  if (!s || /@g\.us$/i.test(s) || /@lid$/i.test(s) || /status@broadcast/i.test(s)) return '';
  const user = (s.split('@')[0] || '').split(':')[0] || '';
  return user.replace(/\D/g, '');
}

export function buildApproveQrText(p: ApproveQrPayload): string {
  return JSON.stringify({
    v: 1,
    k: 'a',
    p: String(p.phone || '').trim(),
    d: String(p.deviceId || '').trim(),
    r: String(p.registrationId || '').trim(),
  });
}

/**
 * Accept JSON `{v,k,p,d,r}` or compact `L5A1|phone|deviceId|registrationId`.
 * Also scan a larger caption for an embedded payload.
 */
export function parseApproveQrText(raw: string): ApproveQrPayload | null {
  const text = String(raw || '').trim();
  if (!text) return null;
  const direct = parseOneApproveQr(text);
  if (direct) return direct;
  const jsonMatch = text.match(/\{[\s\S]{8,800}\}/);
  if (jsonMatch) {
    const nested = parseOneApproveQr(jsonMatch[0]);
    if (nested) return nested;
  }
  const line = text.match(/L5A1[|:;\s][^\n]{8,400}/i);
  if (line) return parseOneApproveQr(line[0].trim());
  return null;
}

function parseOneApproveQr(text: string): ApproveQrPayload | null {
  const s = String(text || '').trim();
  if (!s) return null;
  if (s.startsWith('{')) {
    try {
      const j = JSON.parse(s) as Record<string, unknown>;
      const k = String(j.k || j.kind || '').trim().toLowerCase();
      if (k && k !== 'a' && k !== 'approve' && k !== 'device') return null;
      const phone = String(j.p || j.phone || '').trim();
      const deviceId = String(j.d || j.deviceId || '').trim();
      const registrationId = String(j.r || j.registrationId || j.rid || '').trim();
      if (phone.length >= 6 && deviceId.length >= 8) {
        return { phone, deviceId, registrationId };
      }
    } catch {
      return null;
    }
    return null;
  }
  const compact = s.replace(/^L5A1\s*[|:;]\s*/i, '');
  if (compact !== s || /^L5A1[|:;]/i.test(s)) {
    const parts = compact.split(/[|:;]/).map((p) => p.trim()).filter(Boolean);
    if (parts.length >= 2) {
      const phone = parts[0];
      const deviceId = parts[1];
      const registrationId = parts[2] || '';
      if (phone.length >= 6 && deviceId.length >= 8) {
        return { phone, deviceId, registrationId };
      }
    }
  }
  return null;
}

export type InboundQrScan =
  | { status: 'no_input' }
  | { status: 'not_image' }
  | { status: 'no_qr' }
  | { status: 'qr_other' }
  | { status: 'ok'; payload: ApproveQrPayload };

type RgbaImage = { data: Uint8ClampedArray; width: number; height: number };

/** Caption/text already looks like an approve payload — skip image decode. */
export function looksLikeApproveQrText(raw: string): boolean {
  const s = String(raw || '').trim();
  if (!s) return false;
  if (/L5A1[|:;\s]/i.test(s) || /^L5A1[|:;]/i.test(s)) return true;
  if (/\{[\s\S]{8,800}\}/.test(s) && /"k"\s*:\s*"(a|approve|device)"/i.test(s)) return true;
  return false;
}

export function bufferLooksLikeJpegOrPng(buf: Buffer, mimetype = ''): boolean {
  if (!buf || buf.length < 8) return false;
  const mime = String(mimetype || '').toLowerCase();
  if (mime.startsWith('image/') && !/jpeg|jpg|png/.test(mime)) return false;
  if (buf[0] === 0x89 && buf[1] === 0x50 && buf[2] === 0x4e && buf[3] === 0x47) return true;
  if (buf[0] === 0xff && buf[1] === 0xd8) return true;
  return /png|jpeg|jpg/.test(mime);
}

export function formatApproveQrSuccessReply(phone: string): string {
  const p = String(phone || '').trim();
  return [
    'Lukice POS',
    `ສຳເລັດ: ອະນຸມັດອຸປະກອນແລ້ວ (${p})`,
    `成功：设备已批准（${p}）`,
    `Success: device approved (${p})`,
  ].join('\n');
}

function decodeRgba(buf: Buffer, mimetype = ''): RgbaImage | null {
  const mime = String(mimetype || '').toLowerCase();
  const looksPng = mime.includes('png') || buf[0] === 0x89;
  const looksJpeg = mime.includes('jpeg') || mime.includes('jpg') || buf[0] === 0xff;
  try {
    if (looksPng) {
      const png = PNG.sync.read(buf);
      return { data: Uint8ClampedArray.from(png.data), width: png.width, height: png.height };
    }
    if (looksJpeg || !looksPng) {
      const decoded = jpeg.decode(buf, { useTArray: true, maxMemoryUsageInMB: 96 });
      const src = decoded.data;
      const data =
        src instanceof Uint8ClampedArray
          ? src
          : new Uint8ClampedArray(src.buffer, src.byteOffset, src.byteLength);
      return { data, width: decoded.width, height: decoded.height };
    }
  } catch {
    return null;
  }
  return null;
}

function downscaleRgba(img: RgbaImage, maxSide: number): RgbaImage {
  const scale = Math.min(1, maxSide / Math.max(img.width, img.height, 1));
  if (scale >= 0.999) return img;
  const width = Math.max(1, Math.round(img.width * scale));
  const height = Math.max(1, Math.round(img.height * scale));
  const data = new Uint8ClampedArray(width * height * 4);
  for (let y = 0; y < height; y++) {
    const sy = Math.min(img.height - 1, Math.floor(y / scale));
    for (let x = 0; x < width; x++) {
      const sx = Math.min(img.width - 1, Math.floor(x / scale));
      const si = (sy * img.width + sx) * 4;
      const di = (y * width + x) * 4;
      data[di] = img.data[si];
      data[di + 1] = img.data[si + 1];
      data[di + 2] = img.data[si + 2];
      data[di + 3] = img.data[si + 3];
    }
  }
  return { data, width, height };
}

function rgbaToGray(data: Uint8ClampedArray, width: number, height: number): Uint8Array {
  const gray = new Uint8Array(width * height);
  for (let i = 0, p = 0; i < gray.length; i++, p += 4) {
    gray[i] = (data[p] * 77 + data[p + 1] * 150 + data[p + 2] * 29) >> 8;
  }
  return gray;
}

function finderRatioOk(a: number, b: number, c: number, d: number, e: number): boolean {
  const total = a + b + c + d + e;
  if (total < 7) return false;
  const unit = total / 7;
  const loose = unit * 0.6;
  return (
    Math.abs(a - unit) < loose &&
    Math.abs(b - unit) < loose &&
    Math.abs(c - 3 * unit) < unit * 1.2 &&
    Math.abs(d - unit) < loose &&
    Math.abs(e - unit) < loose
  );
}

function lineHasFinder(black: boolean[]): boolean {
  if (black.length < 7) return false;
  const runs: number[] = [];
  let color = black[0];
  let n = 1;
  for (let i = 1; i < black.length; i++) {
    if (black[i] === color) n++;
    else {
      runs.push(n);
      n = 1;
      color = black[i];
    }
  }
  runs.push(n);
  const start = black[0] ? 0 : 1;
  for (let i = start; i + 4 < runs.length; i += 2) {
    if (finderRatioOk(runs[i], runs[i + 1], runs[i + 2], runs[i + 3], runs[i + 4])) return true;
  }
  return false;
}

/** Cheap QR locator hint (1:1:3:1:1). No jsQR. */
export function hasQrFinderHint(gray: Uint8Array, width: number, height: number): boolean {
  if (width < 16 || height < 16 || gray.length < width * height) return false;
  let sum = 0;
  for (let i = 0; i < width * height; i++) sum += gray[i];
  const threshold = sum / (width * height);
  const step = Math.max(1, Math.floor(Math.min(width, height) / 60));
  for (let y = 0; y < height; y += step) {
    const row: boolean[] = new Array(width);
    const off = y * width;
    for (let x = 0; x < width; x++) row[x] = gray[off + x] < threshold;
    if (lineHasFinder(row)) return true;
  }
  for (let x = 0; x < width; x += step) {
    const col: boolean[] = new Array(height);
    for (let y = 0; y < height; y++) col[y] = gray[y * width + x] < threshold;
    if (lineHasFinder(col)) return true;
  }
  return false;
}

function jsQrText(img: RgbaImage): string | null {
  if (!img?.data || img.width < 21 || img.height < 21) return null;
  try {
    const first = jsQR(img.data, img.width, img.height, { inversionAttempts: 'dontInvert' });
    if (first?.data?.trim()) return first.data.trim();
    const inv = jsQR(img.data, img.width, img.height, { inversionAttempts: 'onlyInvert' });
    return inv?.data?.trim() || null;
  } catch {
    return null;
  }
}

export function decodeQrFromImageBuffer(buf: Buffer, mimetype = ''): string | null {
  const img = decodeRgba(buf, mimetype);
  if (!img) return null;
  return jsQrText(downscaleRgba(img, 1000));
}

/** Filter + decode inbound WA image/text. No QR → no jsQR when hint fails. */
export function scanInboundApproveQr(input: {
  text?: string;
  caption?: string;
  imageBase64?: string;
  mimetype?: string;
}): InboundQrScan {
  const caption = String(input.caption || '').trim();
  const text = String(input.text || '').trim();
  if (looksLikeApproveQrText(caption) || looksLikeApproveQrText(text)) {
    const payload = parseApproveQrText(caption) || parseApproveQrText(text);
    if (payload) return { status: 'ok', payload };
  }

  const b64 = String(input.imageBase64 || '').trim();
  if (!b64) return { status: 'no_input' };
  let buf: Buffer;
  try {
    buf = Buffer.from(b64, 'base64');
  } catch {
    return { status: 'not_image' };
  }
  if (!bufferLooksLikeJpegOrPng(buf, input.mimetype || '')) return { status: 'not_image' };

  const rgba = decodeRgba(buf, input.mimetype || '');
  if (!rgba) return { status: 'not_image' };

  const hintImg = downscaleRgba(rgba, 320);
  const gray = rgbaToGray(hintImg.data, hintImg.width, hintImg.height);
  if (!hasQrFinderHint(gray, hintImg.width, hintImg.height)) {
    return { status: 'no_qr' };
  }

  const qrText = jsQrText(downscaleRgba(rgba, 1000));
  if (!qrText) return { status: 'no_qr' };
  const payload = parseApproveQrText(qrText);
  if (!payload) return { status: 'qr_other' };
  return { status: 'ok', payload };
}

export function parseApproveQrFromInbound(input: {
  text?: string;
  caption?: string;
  imageBase64?: string;
  mimetype?: string;
}): ApproveQrPayload | null {
  const scan = scanInboundApproveQr(input);
  return scan.status === 'ok' ? scan.payload : null;
}
