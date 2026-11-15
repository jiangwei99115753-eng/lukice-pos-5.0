/**
 * Lukice WhatsApp bridge (personal number via Baileys) for Cloud Run.
 *
 * Endpoints (header X-Bridge-Token required when BRIDGE_TOKEN is set):
 *   GET  /health
 *   GET  /qr          HTML page with QR to link WhatsApp
 *   GET  /status      JSON ready state
 *   POST /send        { "to": "85620…", "text": "…" }
 *
 * Delivery pipe only. 2.0/4.0 Sheet midnight + 5.0 Server build the text
 * and POST /send. This process does NOT schedule or build daily/monthly reports.
 *
 * Cloud Run: use --min-instances=1 --no-cpu-throttling so the WA socket stays up.
 */
import express from 'express';
import makeWASocket, {
  DisconnectReason,
  downloadMediaMessage,
  fetchLatestBaileysVersion,
  useMultiFileAuthState,
} from '@whiskeysockets/baileys';
import qrcode from 'qrcode';
import pino from 'pino';
import fs from 'fs';
import path from 'path';

const PORT = Number(process.env.PORT || 8080);
const BRIDGE_TOKEN = String(process.env.BRIDGE_TOKEN || '').trim();
const AUTH_DIR = process.env.AUTH_DIR || path.join(process.cwd(), 'auth_info');
const MAX_CHUNK = Number(process.env.MAX_CHUNK || 3500);
/** 5.0 Server inbound QR approve. Empty = do not listen (4.0 行为不变). */
const INBOUND_WEBHOOK = String(process.env.WA_INBOUND_WEBHOOK || '').trim();
const INBOUND_SECRET = String(process.env.WA_INBOUND_SECRET || BRIDGE_TOKEN || '').trim();

fs.mkdirSync(AUTH_DIR, { recursive: true });

// --- Repetitive Error Deduplication & Rate Limiter (防刷聚合器: 1000次合并为1次) ---
const _origConsoleError = console.error;
const _origConsoleWarn = console.warn;
const suppressedErrorCounts = new Map();

function deduplicatedLog(origFn, prefix, args) {
  const fullText = args
    .map((a) => (typeof a === 'string' ? a : a?.stack || a?.message || JSON.stringify(a)))
    .join(' ');
  const isRepetitivePattern = /Bad MAC|MessageCounterError|Failed to decrypt message/i.test(fullText);
  if (!isRepetitivePattern) {
    return origFn.apply(console, args);
  }

  const fpMatch = fullText.match(/(Bad MAC|MessageCounterError|Failed to decrypt message[^\n]*)/i);
  const fp = fpMatch ? fpMatch[1].trim() : fullText.slice(0, 80);

  const now = Date.now();
  let entry = suppressedErrorCounts.get(fp);
  if (!entry || now - entry.startTime > 60000) {
    if (entry && entry.count > 1) {
      console.log(`[WA-THROTTLE] Previous "${fp}" repeated ${entry.count} times in last 60s.`);
    }
    suppressedErrorCounts.set(fp, { count: 1, startTime: now });
    return origFn.apply(console, [`${prefix} [1st occurrence]:`, ...args]);
  } else {
    entry.count += 1;
  }
}

setInterval(() => {
  const now = Date.now();
  for (const [fp, entry] of suppressedErrorCounts.entries()) {
    if (entry.count > 1 && now - entry.startTime >= 55000) {
      console.log(`[WA-THROTTLE] Error "${fp}" repeated ${entry.count} times in last 60s.`);
      suppressedErrorCounts.delete(fp);
    }
  }
}, 30000);

console.error = function (...args) {
  deduplicatedLog(_origConsoleError, '[ERROR]', args);
};
console.warn = function (...args) {
  deduplicatedLog(_origConsoleWarn, '[WARN]', args);
};

let sock = null;
let lastQrDataUrl = null;
let waReady = false;
let lastError = '';
let starting = false;
/** 401 logged out: stay up so a human can scan. Do not exit-loop. */
let loggedOut = false;
let notReadySince = 0;
/** Stuck with creds still on disk and no QR. systemd Restart=always brings it back. */
const STUCK_EXIT_MS = 90_000;

function credsExist() {
  try {
    return fs.existsSync(path.join(AUTH_DIR, 'creds.json'));
  } catch (_e) {
    return false;
  }
}

setInterval(() => {
  if (waReady || lastQrDataUrl || loggedOut || !credsExist()) {
    notReadySince = 0;
    return;
  }
  if (!notReadySince) {
    notReadySince = Date.now();
    return;
  }
  if (Date.now() - notReadySince < STUCK_EXIT_MS) return;
  console.log('WhatsApp stuck not-ready without QR, exit for systemd restart');
  process.exit(1);
}, 15_000);

function authOk(req) {
  if (!BRIDGE_TOKEN) return true;
  const h = String(req.get('X-Bridge-Token') || req.query.token || '').trim();
  return h === BRIDGE_TOKEN;
}

function requireAuth(req, res, next) {
  if (!authOk(req)) {
    res.status(401).json({ ok: false, error: 'unauthorized' });
    return;
  }
  next();
}

/**
 * Accept:
 *   - personal: 85620… / +85620… / 020… / 99115753
 *   - group: 1203630…@g.us  (must include @g.us)
 */
function normalizeTo(to) {
  let s = String(to || '').trim();
  if (!s) return '';
  // Full JID already
  if (/@(s\.whatsapp\.net|g\.us|lid)$/i.test(s)) {
    return s;
  }
  // Group marked without full domain
  if (/@g\.us/i.test(s) || /\bg\.us\b/i.test(s)) {
    const digits = s.replace(/\D/g, '');
    return digits ? `${digits}@g.us` : '';
  }
  // Personal phone → international digits
  let phone = s.replace(/\D/g, '');
  if (!phone) return '';
  if (phone.indexOf('856') === 0) {
    // ok
  } else if (phone.indexOf('020') === 0) {
    phone = '856' + phone.substring(1);
  } else if (phone.indexOf('20') === 0 && phone.length >= 10) {
    phone = '856' + phone;
  } else if (phone.length === 8) {
    phone = '85620' + phone;
  }
  return `${phone}@s.whatsapp.net`;
}

function chunkText(text, size) {
  const t = String(text || '');
  if (t.length <= size) return [t];
  const parts = [];
  for (let i = 0; i < t.length; i += size) {
    parts.push(t.slice(i, i + size));
  }
  return parts;
}

function extractImageMessage(msg) {
  const m = msg?.message || {};
  const inner =
    m.viewOnceMessage?.message ||
    m.viewOnceMessageV2?.message ||
    m.ephemeralMessage?.message ||
    m;
  if (inner?.imageMessage) return inner.imageMessage;
  const doc = inner?.documentMessage;
  if (doc && String(doc.mimetype || '').startsWith('image/')) return doc;
  return null;
}

function inboundImageAllowed(img) {
  if (!img) return false;
  const mime = String(img.mimetype || '').toLowerCase();
  if (!mime) return true;
  return mime.includes('jpeg') || mime.includes('jpg') || mime.includes('png');
}

function inboundSenderJid(msg) {
  if (msg?.key?.participant) return msg.key.participant;
  if (msg?.key?.fromMe) return sock?.user?.id || '';
  return msg?.key?.remoteJid || '';
}

async function forwardInbound(msg) {
  if (!INBOUND_WEBHOOK || !sock) return;
  const remote = String(msg.key?.remoteJid || '');
  if (remote === 'status@broadcast') return;
  const img = extractImageMessage(msg);
  if (!inboundImageAllowed(img)) return;
  const caption = String(img.caption || '').trim();
  const mimetype = String(img.mimetype || '');

  let imageBase64 = '';
  try {
    const buf = await downloadMediaMessage(
      msg,
      'buffer',
      {},
      {
        logger: pino({ level: 'silent' }),
        reuploadRequest: sock.updateMediaMessage.bind(sock),
      },
    );
    if (buf && Buffer.isBuffer(buf)) imageBase64 = buf.toString('base64');
  } catch (e) {
    console.warn('inbound download failed', e);
  }
  if (!imageBase64) return;

  try {
    const res = await fetch(INBOUND_WEBHOOK, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Wa-Inbound-Secret': INBOUND_SECRET,
        'X-Bridge-Token': BRIDGE_TOKEN,
      },
      body: JSON.stringify({
        from: inboundSenderJid(msg),
        fromMe: Boolean(msg.key?.fromMe),
        chatId: remote,
        caption,
        text: caption,
        mimetype,
        imageBase64,
      }),
    });
    const json = await res.json().catch(() => ({}));
    const reply = json && typeof json.reply === 'string' ? json.reply.trim() : '';
    if (!reply) return;
    const to = msg.key?.participant || remote;
    if (!to || to === 'status@broadcast') return;
    const inboundSent = await sock.sendMessage(to, { text: reply }).catch(() => null);
    rememberSentMessage(inboundSent?.key?.id, reply);
  } catch (e) {
    console.warn('inbound webhook failed', e);
  }
}

const lidCache = new Map();
/** Last 256 outgoing texts. Baileys retries after a prekey reset need the original body. */
const recentMessages = new Map();
const RECENT_MSG_MAX = 256;

function rememberSentMessage(id, text) {
  if (!id) return;
  recentMessages.set(String(id), { conversation: String(text || '') });
  while (recentMessages.size > RECENT_MSG_MAX) {
    recentMessages.delete(recentMessages.keys().next().value);
  }
}

async function getRecentMessage(key) {
  const id = key && key.id ? String(key.id) : '';
  if (!id) return undefined;
  return recentMessages.get(id);
}

async function rememberLidMapping(pnJid, lid) {
  try {
    const map = sock?.signalRepository?.lidMapping;
    if (map?.storeLIDPNMappings) {
      await map.storeLIDPNMappings([{ lid, pn: pnJid }]);
    } else if (map?.storeLIDPNMapping) {
      await map.storeLIDPNMapping(lid, pnJid);
    }
  } catch (_e) {}
}

async function resolveSendJid(toRaw) {
  const jid = normalizeTo(toRaw);
  if (!jid) return '';
  if (/@(g\.us|lid)$/i.test(jid)) return jid;
  if (!/@s\.whatsapp\.net$/i.test(jid)) return jid;
  if (lidCache.has(jid)) return lidCache.get(jid);
  try {
    let lid = '';
    try {
      const mapped = await sock.signalRepository?.lidMapping?.getLIDForPN?.(jid);
      if (mapped) lid = String(mapped).trim();
    } catch (_e) {}
    if (!lid) {
      const info = await sock.onWhatsApp(jid);
      lid = info && info[0] && info[0].lid ? String(info[0].lid).trim() : '';
    }
    const out = lid ? (lid.includes('@') ? lid : `${lid}@lid`) : jid;
    if (out.endsWith('@lid')) await rememberLidMapping(jid, out);
    lidCache.set(jid, out);
    return out;
  } catch (e) {
    console.warn('lid resolve failed', String(e));
    return jid;
  }
}

async function sendText(toRaw, text) {
  if (!waReady || !sock) {
    const error = new Error('whatsapp_not_ready');
    error.status = 503;
    throw error;
  }
  const jid = await resolveSendJid(toRaw);
  if (!jid) {
    const error = new Error('invalid_recipient');
    error.status = 400;
    throw error;
  }
  const chunks = chunkText(String(text), MAX_CHUNK);
  const results = [];
  for (let i = 0; i < chunks.length; i++) {
    const body =
      chunks.length > 1 ? `[${i + 1}/${chunks.length}]\n${chunks[i]}` : chunks[i];
    const sent = await sock.sendMessage(jid, { text: body });
    rememberSentMessage(sent?.key?.id, body);
    results.push({ i: i + 1, id: sent?.key?.id || null, jid });
    if (i < chunks.length - 1) {
      await new Promise((resolve) => setTimeout(resolve, 800));
    }
  }
  return { chunks: chunks.length, results };
}

async function startWa() {
  if (starting) return;
  starting = true;
  try {
    const { state, saveCreds } = await useMultiFileAuthState(AUTH_DIR);
    const { version } = await fetchLatestBaileysVersion();
    sock = makeWASocket({
      version,
      auth: state,
      // Baileys warning logs can include verbose Signal session internals.
      // Application-level connection errors are tracked separately below.
      logger: pino({ level: 'silent' }),
      printQRInTerminal: false,
      syncFullHistory: false,
      markOnlineOnConnect: false,
      getMessage: getRecentMessage,
    });

    sock.ev.on('creds.update', saveCreds);

    sock.ev.on('messages.upsert', async ({ messages, type }) => {
      if (!INBOUND_WEBHOOK) return;
      if (type !== 'notify') return;
      for (const msg of messages || []) {
        if (!msg?.message) continue;
        try {
          await forwardInbound(msg);
        } catch (e) {
          console.warn('inbound handle', e);
        }
      }
    });

    sock.ev.on('connection.update', async (update) => {
      const { connection, lastDisconnect, qr } = update;
      if (qr) {
        try {
          lastQrDataUrl = await qrcode.toDataURL(qr);
        } catch (e) {
          lastError = String(e);
        }
        waReady = false;
      }
      if (connection === 'open') {
        waReady = true;
        loggedOut = false;
        notReadySince = 0;
        lastQrDataUrl = null;
        lastError = '';
        console.log('WhatsApp connected');
      }
      if (connection === 'close') {
        waReady = false;
        const code = lastDisconnect?.error?.output?.statusCode;
        loggedOut = code === DisconnectReason.loggedOut;
        lastError = `closed code=${code}`;
        console.log('WhatsApp closed', lastError, 'reconnect=', !loggedOut);
        if (!loggedOut) {
          setTimeout(() => {
            starting = false;
            startWa().catch((e) => {
              lastError = String(e);
              starting = false;
            });
          }, 2000);
        } else {
          starting = false;
        }
      }
    });
  } catch (e) {
    lastError = String(e);
    console.error('startWa failed', e);
  } finally {
    // allow reconnect path to set starting=false on close; if open stays true until close
    if (!sock) starting = false;
  }
}

const app = express();
app.use(express.json({ limit: '1mb' }));

app.get('/health', (_req, res) => {
  res.json({
    ok: true,
    waReady,
    hasQr: Boolean(lastQrDataUrl),
    lastError: lastError || null,
    reportScheduler: false,
  });
});

app.get('/status', requireAuth, (_req, res) => {
  res.json({
    ok: true,
    waReady,
    hasQr: Boolean(lastQrDataUrl),
    lastError: lastError || null,
    reportScheduler: false,
  });
});

app.get('/qr', requireAuth, (_req, res) => {
  if (waReady) {
    res.type('html').send(
      '<html><body style="font-family:sans-serif;padding:24px"><h1>Already linked</h1><p>WhatsApp session is ready.</p></body></html>',
    );
    return;
  }
  if (!lastQrDataUrl) {
    res
      .type('html')
      .send(
        '<html><body style="font-family:sans-serif;padding:24px"><h1>Waiting for QR…</h1><p>Refresh in a few seconds. If stuck, redeploy or clear auth_info.</p><script>setTimeout(()=>location.reload(),3000)</script></body></html>',
      );
    return;
  }
  res.type('html').send(
    `<html><body style="font-family:sans-serif;padding:24px;text-align:center">
      <h1>Scan with WhatsApp</h1>
      <p>WhatsApp → Linked devices → Link a device</p>
      <img src="${lastQrDataUrl}" alt="qr" style="width:280px;height:280px"/>
      <p style="color:#666">Page auto-refreshes</p>
      <script>setTimeout(()=>location.reload(),5000)</script>
    </body></html>`,
  );
});

/** Resolve personal number → WhatsApp JID / LID (no group, no logout). */
app.get('/lookup', requireAuth, async (req, res) => {
  if (!waReady || !sock) {
    res.status(503).json({ ok: false, error: 'whatsapp_not_ready' });
    return;
  }
  const phone = String(req.query.phone || '').replace(/\D/g, '');
  if (!phone) {
    res.status(400).json({ ok: false, error: 'phone required' });
    return;
  }
  try {
    const pnJid = `${phone}@s.whatsapp.net`;
    const info = await sock.onWhatsApp(pnJid);
    let lid = null;
    try {
      lid =
        (await sock.signalRepository?.lidMapping?.getLIDForPN?.(pnJid)) ||
        null;
    } catch (_e) {}
    res.json({ ok: true, phone, pnJid, lid, info: info || [] });
  } catch (e) {
    res.status(500).json({ ok: false, error: String(e) });
  }
});

/** List groups known to this linked WhatsApp (copy id into _WhatsAppTargets.whatsappTo). */
app.get('/groups', requireAuth, async (_req, res) => {
  if (!waReady || !sock) {
    res.status(503).json({ ok: false, error: 'whatsapp_not_ready' });
    return;
  }
  try {
    const groups = await sock.groupFetchAllParticipating();
    const list = Object.values(groups || {}).map((g) => ({
      id: g.id,
      subject: g.subject || '',
      size: Array.isArray(g.participants) ? g.participants.length : undefined,
    }));
    list.sort((a, b) => String(a.subject).localeCompare(String(b.subject)));
    res.json({ ok: true, count: list.length, groups: list });
  } catch (e) {
    res.status(500).json({ ok: false, error: String(e) });
  }
});

app.post('/send', requireAuth, async (req, res) => {
  const toRaw = req.body?.to;
  const text = req.body?.text;
  if (!toRaw || text == null || text === '') {
    res.status(400).json({ ok: false, error: 'to and text required' });
    return;
  }
  try {
    const result = await sendText(toRaw, text);
    console.log(
      'WA send ok',
      'to=' + String(toRaw).slice(0, 24),
      'jid=' + String(result.results?.[0]?.jid || '').slice(0, 40),
      'kind=' + String(req.body?.kind || ''),
      'shop=' + String(req.body?.shop || ''),
      'bytes=' + String(text).length,
      'chunks=' + (result.chunks || 1),
    );
    res.json({ ok: true, ...result });
  } catch (e) {
    lastError = String(e);
    res.status(e?.status || 500).json({
      ok: false,
      error: String(e),
      hasQr: Boolean(lastQrDataUrl),
    });
  }
});

app.post('/reports/daily', requireAuth, (_req, res) => {
  res.status(410).json({
    ok: false,
    error: 'bridge_reports_removed',
    hint: '2.0/4.0 use Sheet midnight + POST /send; 5.0 Server builds reports itself',
  });
});

app.post('/reports/monthly', requireAuth, (_req, res) => {
  res.status(410).json({
    ok: false,
    error: 'bridge_reports_removed',
    hint: '2.0/4.0 use Sheet midnight + POST /send; 5.0 Server builds reports itself',
  });
});

app.listen(PORT, () => {
  console.log(`lukice-whatsapp-bridge on :${PORT}`);
  startWa().catch((e) => {
    lastError = String(e);
    console.error(e);
  });
});
