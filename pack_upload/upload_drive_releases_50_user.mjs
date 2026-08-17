/**
 * Upload 5.0 artifacts with the user's gcloud OAuth (SA has no Drive quota),
 * then write AdminConfig via Sheets SA.
 */
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { google } from 'googleapis';

const WS = path.resolve(import.meta.dirname, '..');
const SA_PATH = path.resolve(import.meta.dirname, '../server/secrets/sheets-sa.json');
const SPREADSHEET_ID = '1RG6kucN03ackBblT-rlyz3FF2S6AmoGh3VRYWFYXCGc';
const FOLDER_NAME = 'LukicePOS-Releases-5.0';
const LEGACY_40 = '1gWAQrQ3K_WQZQ0s_2Yh0KB9DwILk5jrU';
const SA_FOLDER_EMPTY = '1fp5apD_5WBrOrNBvlUqZC0KSsldo3g3A';
const SA_EMAIL = 'lukice-pos-sheets@deft-idiom-361411.iam.gserviceaccount.com';

// 备用直传：编辑 FILES 或使用环境变量 UPLOAD_LOCAL / UPLOAD_NAME / …
// 路径相对 WS（apps_script_5.0），勿写 4.0 monorepo 根 build/。
const FILES = [
  {
    local: process.env.UPLOAD_LOCAL || path.join(WS, 'merchant/build/app/outputs/flutter-apk/lukice_pos-p9-5.0-EXAMPLE.apk'),
    name: process.env.UPLOAD_NAME || 'lukice_pos-p9-5.0-EXAMPLE.apk',
    mime: 'application/vnd.android.package-archive',
    channel: process.env.UPLOAD_CHANNEL || 'p9',
    versionName: process.env.UPLOAD_VERSION_NAME || '5.0.YYMMDD',
    versionCode: Number(process.env.UPLOAD_VERSION_CODE || '51000000'),
  },
];

function userAuth() {
  const token = execFileSync('gcloud', ['auth', 'print-access-token'], {
    encoding: 'utf8',
  }).trim();
  const oauth = new google.auth.OAuth2();
  oauth.setCredentials({ access_token: token });
  return oauth;
}

function saAuth() {
  const sa = JSON.parse(fs.readFileSync(SA_PATH, 'utf8'));
  return new google.auth.GoogleAuth({
    credentials: sa,
    scopes: ['https://www.googleapis.com/auth/spreadsheets', 'https://www.googleapis.com/auth/drive'],
  });
}

async function ensureAnyone(drive, fileId) {
  try {
    await drive.permissions.create({
      fileId,
      requestBody: { type: 'anyone', role: 'reader' },
    });
  } catch (e) {
    if (!String(e.message || '').includes('already')) {
      console.warn('anyone share failed', fileId, e.message);
    }
  }
}

async function ensureUser(drive, fileId, email, role) {
  try {
    await drive.permissions.create({
      fileId,
      requestBody: { type: 'user', role, emailAddress: email },
      sendNotificationEmail: false,
    });
  } catch (e) {
    console.warn('user share failed', email, e.message);
  }
}

async function ensureFolder(drive) {
  const listed = await drive.files.list({
    q: `name='${FOLDER_NAME}' and mimeType='application/vnd.google-apps.folder' and trashed=false`,
    fields: 'files(id,name,owners)',
    pageSize: 20,
    spaces: 'drive',
  });
  const mine = (listed.data.files || []).filter((f) => f.id !== LEGACY_40 && f.id !== SA_FOLDER_EMPTY);
  let folderId = mine[0]?.id;
  if (!folderId) {
    const created = await drive.files.create({
      requestBody: { name: FOLDER_NAME, mimeType: 'application/vnd.google-apps.folder' },
      fields: 'id,name,webViewLink',
    });
    folderId = created.data.id;
    console.log('created user folder', folderId);
  } else {
    console.log('reuse user folder', folderId);
  }
  await ensureAnyone(drive, folderId);
  await ensureUser(drive, folderId, SA_EMAIL, 'writer');
  return folderId;
}

async function uploadOne(drive, folderId, spec) {
  if (!fs.existsSync(spec.local)) throw new Error(`missing ${spec.local}`);
  const existing = await drive.files.list({
    q: `'${folderId}' in parents and name='${spec.name}' and trashed=false`,
    fields: 'files(id,name)',
    pageSize: 10,
  });
  const media = { mimeType: spec.mime, body: fs.createReadStream(spec.local) };
  let fileId = existing.data.files?.[0]?.id;
  if (fileId) {
    const updated = await drive.files.update({ fileId, media, fields: 'id,name,size,webViewLink' });
    fileId = updated.data.id;
    console.log('updated', spec.name, fileId, updated.data.size);
  } else {
    const created = await drive.files.create({
      requestBody: { name: spec.name, parents: [folderId] },
      media,
      fields: 'id,name,size,webViewLink',
    });
    fileId = created.data.id;
    console.log('uploaded', spec.name, fileId, created.data.size);
  }
  await ensureAnyone(drive, fileId);
  return fileId;
}

async function upsertAdminConfig(sheets, rows) {
  const got = await sheets.spreadsheets.values.get({
    spreadsheetId: SPREADSHEET_ID,
    range: 'AdminConfig!A:D',
  });
  const values = got.data.values || [];
  const now = new Date().toISOString();
  const byKey = new Map();
  for (let i = 1; i < values.length; i += 1) {
    const k = String(values[i][0] || '').trim();
    if (k) byKey.set(k, i + 1);
  }
  for (const [key, value, description] of rows) {
    const row = byKey.get(key);
    const line = [key, value, description, now];
    if (row) {
      await sheets.spreadsheets.values.update({
        spreadsheetId: SPREADSHEET_ID,
        range: `AdminConfig!A${row}:D${row}`,
        valueInputOption: 'RAW',
        requestBody: { values: [line] },
      });
    } else {
      await sheets.spreadsheets.values.append({
        spreadsheetId: SPREADSHEET_ID,
        range: 'AdminConfig!A:D',
        valueInputOption: 'RAW',
        insertDataOption: 'INSERT_ROWS',
        requestBody: { values: [line] },
      });
    }
    console.log('AdminConfig', key, '=', value);
  }
}

async function main() {
  const userDrive = google.drive({ version: 'v3', auth: userAuth() });
  const about = await userDrive.about.get({ fields: 'user(emailAddress,displayName)' });
  console.log('user', about.data.user);

  const folderId = await ensureFolder(userDrive);
  if (folderId === LEGACY_40) throw new Error('refusing 4.0 folder');

  const uploaded = {};
  for (const spec of FILES) {
    uploaded[spec.channel] = { ...spec, driveFileId: await uploadOne(userDrive, folderId, spec) };
  }

  const sa = saAuth();
  const sheets = google.sheets({ version: 'v4', auth: sa });
  const saDrive = google.drive({ version: 'v3', auth: sa });
  try {
    await saDrive.files.update({ fileId: SA_FOLDER_EMPTY, requestBody: { trashed: true } });
    console.log('trashed empty SA folder', SA_FOLDER_EMPTY);
  } catch (e) {
    console.warn('trash SA folder:', e.message);
  }

  const p9 = uploaded.p9;
  await upsertAdminConfig(sheets, [
    ['P9_UPDATE_FOLDER_ID', folderId, 'Drive folder LukicePOS-Releases-5.0 (lukice_pos-{channel}-5.0-*)'],
    ['P9_UPDATE_VERSION_NAME', p9.versionName, 'Auto from Drive upload'],
    ['P9_UPDATE_VERSION_CODE', String(p9.versionCode), 'Auto from Drive upload'],
    ['P9_UPDATE_DRIVE_FILE_ID', p9.driveFileId, 'Auto from Drive upload'],
    ['P9_UPDATE_NOTES', `Auto: ${p9.name}`, 'Release notes (optional; auto-filled if empty)'],
    ['P9_UPDATE_FORCE', 'false', 'If true, P9 must update before POS (use carefully)'],
  ]);

  const out = {
    folderId,
    folderUrl: `https://drive.google.com/drive/folders/${folderId}`,
    p9FileId: uploaded.p9.driveFileId,
    linuxFileId: uploaded.linux.driveFileId,
    p9Url: `https://drive.google.com/file/d/${uploaded.p9.driveFileId}/view?usp=sharing`,
    linuxUrl: `https://drive.google.com/file/d/${uploaded.linux.driveFileId}/view?usp=sharing`,
    p9Download: `https://drive.usercontent.google.com/download?id=${encodeURIComponent(uploaded.p9.driveFileId)}&export=download&confirm=t`,
    linuxDownload: `https://drive.usercontent.google.com/download?id=${encodeURIComponent(uploaded.linux.driveFileId)}&export=download&confirm=t`,
  };
  fs.writeFileSync('/tmp/lukice50_drive_release.json', JSON.stringify(out, null, 2));
  console.log(JSON.stringify(out, null, 2));
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
