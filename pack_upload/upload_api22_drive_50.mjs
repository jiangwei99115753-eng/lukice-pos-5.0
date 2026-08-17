import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { google } from 'googleapis';

const ROOT = path.resolve(import.meta.dirname, '../server');
const WS = path.resolve(import.meta.dirname, '..');
const SA_PATH = path.join(ROOT, 'secrets/sheets-sa.json');
const SPREADSHEET_ID = '1RG6kucN03ackBblT-rlyz3FF2S6AmoGh3VRYWFYXCGc';
const FOLDER_NAME = 'LukicePOS-Releases-5.0';
const LEGACY_40 = '1gWAQrQ3K_WQZQ0s_2Yh0KB9DwILk5jrU';
const SA_FOLDER_EMPTY = '1fp5apD_5WBrOrNBvlUqZC0KSsldo3g3A';
const SA_EMAIL = 'lukice-pos-sheets@deft-idiom-361411.iam.gserviceaccount.com';

const APK = process.env.API22_APK || '';
const NAME = process.env.API22_NAME || (APK ? path.basename(APK) : '');
const VERSION_NAME = process.env.API22_VERSION_NAME || '';
const VERSION_CODE = Number(process.env.API22_VERSION_CODE || '0');

if (!APK || !fs.existsSync(APK)) {
  console.error(
    'Set API22_APK=…/lukice_pos-api22-5.0-{code}.apk (under merchant/build or releases/api22)',
  );
  process.exit(1);
}
if (!NAME || !VERSION_NAME || !VERSION_CODE) {
  console.error('Also set API22_NAME, API22_VERSION_NAME, API22_VERSION_CODE');
  process.exit(1);
}

function userAuth() {
  const token = execFileSync('gcloud', ['auth', 'print-access-token'], { encoding: 'utf8' }).trim();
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
  if (!folderId) throw new Error('LukicePOS-Releases-5.0 folder not found under user Drive');
  console.log('folder', folderId);
  await ensureAnyone(drive, folderId);
  await ensureUser(drive, folderId, SA_EMAIL, 'writer');
  return folderId;
}

async function uploadOne(drive, folderId) {
  if (!fs.existsSync(APK)) throw new Error(`missing ${APK}`);
  const existing = await drive.files.list({
    q: `'${folderId}' in parents and name='${NAME}' and trashed=false`,
    fields: 'files(id,name)',
    pageSize: 10,
  });
  const media = {
    mimeType: 'application/vnd.android.package-archive',
    body: fs.createReadStream(APK),
  };
  let fileId = existing.data.files?.[0]?.id;
  if (fileId) {
    const updated = await drive.files.update({ fileId, media, fields: 'id,name,size,webViewLink' });
    fileId = updated.data.id;
    console.log('updated', NAME, fileId, updated.data.size);
  } else {
    const created = await drive.files.create({
      requestBody: { name: NAME, parents: [folderId] },
      media,
      fields: 'id,name,size,webViewLink',
    });
    fileId = created.data.id;
    console.log('uploaded', NAME, fileId, created.data.size);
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

  const fileId = await uploadOne(userDrive, folderId);

  const sheets = google.sheets({ version: 'v4', auth: saAuth() });
  await upsertAdminConfig(sheets, [
    ['P9_UPDATE_FOLDER_ID', folderId, 'Drive folder LukicePOS-Releases-5.0 (lukice_pos-{channel}-5.0-*)'],
    ['API22_UPDATE_VERSION_NAME', VERSION_NAME, 'Auto from api22 Drive upload'],
    ['API22_UPDATE_VERSION_CODE', String(VERSION_CODE), 'Auto from api22 Drive upload'],
    ['API22_UPDATE_DRIVE_FILE_ID', fileId, 'Auto from api22 Drive upload'],
    ['API22_UPDATE_NOTES', `Auto: ${NAME}`, 'api22 / V1 release notes'],
  ]);

  const out = {
    folderId,
    folderUrl: `https://drive.google.com/drive/folders/${folderId}`,
    api22FileId: fileId,
    api22Url: `https://drive.google.com/file/d/${fileId}/view?usp=sharing`,
    api22Download: `https://drive.usercontent.google.com/download?id=${encodeURIComponent(fileId)}&export=download&confirm=t`,
    versionName: VERSION_NAME,
    versionCode: VERSION_CODE,
    name: NAME,
  };
  fs.writeFileSync('/tmp/lukice50_api22_drive_release.json', JSON.stringify(out, null, 2));
  console.log(JSON.stringify(out, null, 2));
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
