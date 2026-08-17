import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  LEGACY_IDS,
  LINE_50_SHEET_ID,
  SHARED_40_DB_NAME,
  DEFAULT_50_DB_NAME,
  assertAllowedGasWebAppUrl,
  assertAllowedUpdateFolder,
  assertLineIsolation,
  assertWriteSpreadsheet,
  buildSheetSources,
  databaseNameFromUrl,
  isForbiddenGasUrl,
  isForbiddenUpdateFolder,
  isLive40WaGateway,
  isLiveProductionSpreadsheet,
  lineScopedId,
  normalizeResourceId,
  parseSheetReadSources,
} from '../src/core/legacyIsolation';

test('write target: 5.0 ok; live 2.0/4.0 blocked unless allowLiveWrite', () => {
  assert.equal(isLiveProductionSpreadsheet(LINE_50_SHEET_ID), false);
  assert.equal(isLiveProductionSpreadsheet(LEGACY_IDS.sheet40), true);
  assert.equal(isLiveProductionSpreadsheet(LEGACY_IDS.sheet20), true);
  assert.doesNotThrow(() => assertWriteSpreadsheet(LINE_50_SHEET_ID, false));
  assert.throws(() => assertWriteSpreadsheet(LEGACY_IDS.sheet40, false), /现网表/);
  assert.doesNotThrow(() => assertWriteSpreadsheet(LEGACY_IDS.sheet40, true));
  assert.doesNotThrow(() => assertWriteSpreadsheet('', false));
});

test('2.0/4.0 GAS deployments stay forbidden (write bridge)', () => {
  const gas40 = `https://script.google.com/macros/s/${LEGACY_IDS.gas40}/exec`;
  const gas20 = `https://script.google.com/macros/s/${LEGACY_IDS.gas20Prefix}abcdef/exec`;
  const gas50 =
    'https://script.google.com/macros/s/AKfycbwSWrFl-FVCztcJqzvcnjPEZilqUezBsSVGbwvIa0zH9IkF4YRZvq9LTSgu8Y46TX8Izg/exec';
  assert.equal(isForbiddenGasUrl(gas40), true);
  assert.equal(isForbiddenGasUrl(gas20), true);
  assert.equal(isForbiddenGasUrl(gas50), false);
  assert.throws(() => assertAllowedGasWebAppUrl(gas40));
  assert.doesNotThrow(() => assertAllowedGasWebAppUrl(gas50));
});

test('4.0 update folder is forbidden', () => {
  assert.equal(isForbiddenUpdateFolder(LEGACY_IDS.updateFolder40), true);
  assert.throws(() => assertAllowedUpdateFolder(LEGACY_IDS.updateFolder40));
});

test('live 4.0 WA bridge host is detected', () => {
  assert.equal(isLive40WaGateway('http://34.143.144.52:8080'), true);
  assert.equal(isLive40WaGateway('http://127.0.0.1:8080'), false);
});

test('lineScopedId prefixes non-write lines only', () => {
  assert.equal(lineScopedId('5.0', 'abc', '5.0'), 'abc');
  assert.equal(lineScopedId('4.0', 'abc', '5.0'), '4.0:abc');
  assert.equal(lineScopedId('2.0', '2.0:abc', '5.0'), '2.0:abc');
  assert.equal(lineScopedId('4.0', '', '5.0'), '');
});

test('parse SHEETS_READ_SOURCES labels and known ids', () => {
  const labeled = parseSheetReadSources('4.0,2.0');
  assert.equal(labeled.length, 2);
  assert.equal(labeled[0]?.line, '4.0');
  assert.equal(labeled[0]?.spreadsheetId, LEGACY_IDS.sheet40);
  assert.equal(labeled[1]?.line, '2.0');
  assert.equal(labeled[1]?.spreadsheetId, LEGACY_IDS.sheet20);
  const explicit = parseSheetReadSources(`4.0:${LEGACY_IDS.sheet40}`);
  assert.equal(explicit[0]?.spreadsheetId, LEGACY_IDS.sheet40);
});

test('buildSheetSources: 5.0 write + optional read-only legacy', () => {
  const sources = buildSheetSources({
    writeSpreadsheetId: LINE_50_SHEET_ID,
    writeLine: '5.0',
    readSourcesRaw: '4.0,2.0',
  });
  assert.equal(sources.length, 3);
  assert.deepEqual(
    sources.map((s) => ({ line: s.line, writable: s.writable })),
    [
      { line: '5.0', writable: true },
      { line: '4.0', writable: false },
      { line: '2.0', writable: false },
    ],
  );
});

test('database name parse + 5.0 default vs shared 4.0 name', () => {
  assert.equal(databaseNameFromUrl('postgres://lukice:x@127.0.0.1:5432/lukice_pos_50'), DEFAULT_50_DB_NAME);
  assert.equal(databaseNameFromUrl('postgres://lukice:x@db:5432/lukice_pos'), SHARED_40_DB_NAME);
  assert.equal(
    normalizeResourceId(`https://docs.google.com/spreadsheets/d/${LINE_50_SHEET_ID}/edit#gid=0`),
    LINE_50_SHEET_ID,
  );
});

test('assertLineIsolation: 5.0 write ok; live write without flag fails', () => {
  assert.doesNotThrow(() =>
    assertLineIsolation({
      spreadsheetId: LINE_50_SHEET_ID,
      gasWebAppUrl:
        'https://script.google.com/macros/s/AKfycbwSWrFl-FVCztcJqzvcnjPEZilqUezBsSVGbwvIa0zH9IkF4YRZvq9LTSgu8Y46TX8Izg/exec',
      updateFolderId: '',
      allowLiveWrite: false,
    }),
  );
  assert.throws(() =>
    assertLineIsolation({
      spreadsheetId: LEGACY_IDS.sheet40,
      gasWebAppUrl: '',
      updateFolderId: '',
      allowLiveWrite: false,
    }),
  );
  assert.doesNotThrow(() =>
    assertLineIsolation({
      spreadsheetId: LEGACY_IDS.sheet40,
      gasWebAppUrl: '',
      updateFolderId: '',
      allowLiveWrite: true,
    }),
  );
});
