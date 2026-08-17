/**
 * Upload 5.0 merchant artifacts to Drive LukicePOS-Releases-5.0
 * and write AdminConfig P9_UPDATE_* on the 5.0 test sheet.
 */
import fs from 'node:fs';
import path from 'node:path';
import { google } from 'googleapis';

const WS = path.resolve(import.meta.dirname, '../..');
const SA_PATH = path.resolve(
  import.meta.dirname,
  '../secrets/sheets-sa.json',
);
const SPREADSHEET_ID = '1RG6kucN03ackBblT-rlyz3FF2S6AmoGh3VRYWFYXCGc';
const FOLDER_NAME = 'LukicePOS-Releases-5.0';
const LEGACY_40 = '1gWAQrQ3K_WQZQ0s_2Yh0KB9DwILk5jrU';

// 备用 SA 直传：设 UPLOAD_LOCAL 等，或编辑 FILES。路径须在 app_60/ 或 releases/ 下。
const FILES = [
  {
    local: process.env.UPLOAD_LOCAL || path.join(WS, 'app_60/build/app/outputs/flutter-apk/lukice_pos-p9-5.0-EXAMPLE.apk'),
    name: process.env.UPLOAD_NAME || 'lukice_pos-p9-5.0-EXAMPLE.apk',
    mime: 'application/vnd.android.package-archive',
    channel: process.env.UPLOAD_CHANNEL || 'p9',
    versionName: process.env.UPLOAD_VERSION_NAME || '5.0.YYMMDD',
    versionCode: Number(process.env.UPLOAD_VERSION_CODE || '51000000'),
  },
];

function authClient() {
  const sa = JSON.parse(fs.readFileSync(SA_PATH, 'utf8'));
  return new google.auth.GoogleAuth({
    credentials: sa,
    scopes: [
      'https://www.googleapis.com/auth/drive',
      'https://www.googleapis.com/auth/spreadsheets',
    ],
  });
}

async function ensureFolder(drive, ownerEmail) {
  const listed = await drive.files.list({
    q: `name='${FOLDER_NAME}' and mimeType='application/vnd.google-apps.folder' and trashed=false`,
    fields: 'files(id,name,owners)',
    pageSize: 20,
    supportsAllDrives: true,
    includeItemsFromAllDrives: true,
  });
  let folderId = (listed.data.files || []).find((f) => f.id !== LEGACY_40)?.id;
  if (!folderId) {
    const created = await drive.files.create({
      requestBody: {
        name: FOLDER_NAME,
        mimeType: 'application/vnd.google-apps.folder',
      },
      fields: 'id,name,webViewLink',
    });
    folderId = created.data.id;
    console.log('created folder', folderId);
  } else {
    console.log('reuse folder', folderId);
  }

  const perms = await drive.permissions.list({
    fileId: folderId,
    fields: 'permissions(id,type,role,emailAddress)',
  });
  const have = perms.data.permissions || [];
  if (!have.some((p) => p.type === 'anyone')) {
    await drive.permissions.create({
      fileId: folderId,
      requestBody: { type: 'anyone', role: 'reader' },
    });
  }
  if (ownerEmail && !have.some((p) => (p.emailAddress || '').toLowerCase() === ownerEmail.toLowerCase())) {
    try {
      await drive.permissions.create({
        fileId: folderId,
        requestBody: { type: 'user', role: 'writer', emailAddress: ownerEmail },
        sendNotificationEmail: false,
      });
    } catch (e) {
      console.warn('share folder with sheet owner failed:', e.message);
    }
  }
  return folderId;
}

async function uploadOne(drive, folderId, spec) {
  if (!fs.existsSync(spec.local)) {
    throw new Error(`missing ${spec.local}`);
  }
  const existing = await drive.files.list({
    q: `'${folderId}' in parents and name='${spec.name}' and trashed=false`,
    fields: 'files(id,name)',
    pageSize: 10,
  });
  const media = {
    mimeType: spec.mime,
    body: fs.createReadStream(spec.local),
  };
  let fileId = existing.data.files?.[0]?.id;
  if (fileId) {
    const updated = await drive.files.update({
      fileId,
      media,
      fields: 'id,name,size,webViewLink',
    });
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
  try {
    await drive.permissions.create({
      fileId,
      requestBody: { type: 'anyone', role: 'reader' },
    });
  } catch (e) {
    if (!String(e.message || '').includes('already')) {
      console.warn('share file failed:', spec.name, e.message);
    }
  }
  return fileId;
}

async function upsertAdminConfig(sheets, rows) {
  const got = await sheets.spreadsheets.values.get({
    spreadsheetId: SPREADSHEET_ID,
    range: 'AdminConfig!A:D',
  });
  const values = got.data.values || [];
  const header = values[0] || ['key', 'value', 'description', 'updatedAt'];
  const now = new Date().toISOString();
  const byKey = new Map();
  for (let i = 1; i < values.length; i += 1) {
    const k = String(values[i][0] || '').trim();
    if (k) byKey.set(k, i + 1); // 1-based sheet row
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
  return header;
}

async function main() {
  const auth = authClient();
  const drive = google.drive({ version: 'v3', auth });
  const sheets = google.sheets({ version: 'v4', auth });

  const sheetMeta = await drive.files.get({
    fileId: SPREADSHEET_ID,
    fields: 'id,name,owners,permissions',
  });
  const ownerEmail = sheetMeta.data.owners?.[0]?.emailAddress || '';
  console.log('sheet', sheetMeta.data.name, 'owner', ownerEmail);

  const folderId = await ensureFolder(drive, ownerEmail);
  if (folderId === LEGACY_40) {
    throw new Error('refusing 4.0 update folder');
  }

  const uploaded = {};
  for (const spec of FILES) {
    uploaded[spec.channel] = {
      ...spec,
      driveFileId: await uploadOne(drive, folderId, spec),
    };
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
