import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

String mapsToCsv(List<Map<String, dynamic>> rows) {
  if (rows.isEmpty) return '';
  final keys = <String>[];
  for (final r in rows) {
    for (final k in r.keys) {
      if (!keys.contains(k)) keys.add(k);
    }
  }
  final buf = StringBuffer();
  buf.writeln(keys.map(_csvCell).join(','));
  for (final r in rows) {
    buf.writeln(keys.map((k) => _csvCell(r[k])).join(','));
  }
  return buf.toString();
}

String _csvCell(Object? v) {
  final s = '${v ?? ''}'.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  if (s.contains(',') || s.contains('"') || s.contains('\n')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

String _xmlEsc(Object? v) => '${v ?? ''}'
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

/// SpreadsheetML 2003 XML — Excel opens this as `.xls` without extra packages.
String mapsToExcelXml(List<Map<String, dynamic>> rows) {
  final keys = <String>[];
  for (final r in rows) {
    for (final k in r.keys) {
      if (!keys.contains(k)) keys.add(k);
    }
  }
  final buf = StringBuffer()
    ..writeln('<?xml version="1.0"?>')
    ..writeln('<?mso-application progid="Excel.Sheet"?>')
    ..writeln(
      '<Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet" '
      'xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet"><Worksheet ss:Name="Sheet1"><Table>',
    );
  if (keys.isNotEmpty) {
    buf.write('<Row>');
    for (final k in keys) {
      buf.write('<Cell><Data ss:Type="String">${_xmlEsc(k)}</Data></Cell>');
    }
    buf.writeln('</Row>');
  }
  for (final r in rows) {
    buf.write('<Row>');
    for (final k in keys) {
      final v = r[k];
      if (v is num) {
        buf.write('<Cell><Data ss:Type="Number">$v</Data></Cell>');
      } else {
        buf.write('<Cell><Data ss:Type="String">${_xmlEsc(v)}</Data></Cell>');
      }
    }
    buf.writeln('</Row>');
  }
  buf.writeln('</Table></Worksheet></Workbook>');
  return buf.toString();
}

Future<String> _writeDownload(String fileName, String body) async {
  await Clipboard.setData(ClipboardData(text: body));
  try {
    final home = Platform.environment['HOME'] ?? Directory.systemTemp.path;
    final downloads = Directory('$home/Downloads');
    final dest = downloads.existsSync() ? downloads : Directory.systemTemp;
    final file = File('${dest.path}/$fileName');
    await file.writeAsString(body, encoding: utf8);
    return file.path;
  } catch (_) {
    return '';
  }
}

/// Copy CSV to clipboard and try to write `~/Downloads/{name}.csv`.
Future<String> exportCsvFile(String name, String csv) async {
  final safe = name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final fileName = safe.endsWith('.csv') ? safe : '$safe.csv';
  return _writeDownload(fileName, csv);
}

Future<String> exportExcelFile(String name, List<Map<String, dynamic>> rows) async {
  final safe = name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final fileName = safe.endsWith('.xls') ? safe : '$safe.xls';
  return _writeDownload(fileName, mapsToExcelXml(rows));
}
