import { config } from '../core/config';
import { LEGACY_IDS } from '../core/legacyIsolation';

export const P9_UPDATE_LABEL = '商户 POS P9（32 位，非管理端）';
export const ANDROID_UPDATE_LABEL = '商户 POS 安卓手机（64 位，非管理端）';

const CHANNELS = [
  {
    channel: 'p9',
    label: P9_UPDATE_LABEL,
    prefix: 'lukice_pos-p9-5.0',
    ext: 'apk',
    fileId: () => String(config.updates.p9FileId || '').trim(),
  },
  {
    channel: 'android',
    label: ANDROID_UPDATE_LABEL,
    prefix: 'lukice_pos-android-5.0',
    ext: 'apk',
    fileId: () => String(config.updates.androidFileId || '').trim(),
  },
  { channel: 'linux', label: 'Ubuntu / Linux', prefix: 'lukice_pos-linux-5.0', ext: 'zip', fileId: () => config.updates.linuxFileId },
  { channel: 'win', label: 'Windows', prefix: 'lukice_pos-win-5.0', ext: 'zip', fileId: () => config.updates.winFileId },
] as const;

function parseDriveId(raw: string): string {
  const s = String(raw || '').trim();
  if (!s) return '';
  const folder = s.match(/\/folders\/([a-zA-Z0-9_-]+)/);
  if (folder) return folder[1];
  const file = s.match(/\/file\/d\/([a-zA-Z0-9_-]+)/);
  if (file) return file[1];
  const download = s.match(/[?&]id=([a-zA-Z0-9_-]+)/);
  if (download) return download[1];
  if (/^[a-zA-Z0-9_-]+$/.test(s)) return s;
  return '';
}

function folderUrlFrom(id: string, explicitUrl: string): string {
  const url = explicitUrl.trim();
  if (url) return url;
  return id ? `https://drive.google.com/drive/folders/${id}` : '';
}

function fileViewUrl(id: string): string {
  return id ? `https://drive.google.com/file/d/${id}/view?usp=sharing` : '';
}

function fileDownloadUrl(id: string): string {
  return id
    ? `https://drive.usercontent.google.com/download?id=${encodeURIComponent(id)}&export=download&confirm=t`
    : '';
}

export function getAppUpdateLinks() {
  const folderName = config.updates.folderName.trim() || 'LukicePOS-Releases-5.0';
  let folderId = parseDriveId(config.updates.folderId) || parseDriveId(config.updates.folderUrl);
  if (folderId === LEGACY_IDS.updateFolder40) {
    folderId = '';
  }
  const folderUrl = folderUrlFrom(folderId, config.updates.folderUrl);
  const configured = !!folderId || !!folderUrl;
  const releases = CHANNELS.map((c) => {
    const driveFileId = parseDriveId(c.fileId());
    return {
      channel: c.channel,
      label: c.label,
      prefix: c.prefix,
      ext: c.ext,
      found: !!driveFileId,
      versionName: '',
      versionCode: 0,
      fileName: driveFileId ? `${c.prefix}-*.${c.ext}` : '',
      fileSize: 0,
      driveFileId,
      driveFileUrl: fileViewUrl(driveFileId),
      downloadUrl: fileDownloadUrl(driveFileId),
    };
  });
  return {
    folderId,
    folderName,
    folderUrl,
    configured,
    hint: configured
      ? ''
      : '尚未配置。在 server .env 填 UPDATE_DRIVE_FOLDER_ID 或 UPDATE_DRIVE_FOLDER_URL。可选各平台 FILE_ID 以便复制直链。',
    releases,
  };
}
