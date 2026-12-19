import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../data/models.dart';
import '../widgets/common.dart';
import 'excel_export.dart';
import 'file_output.dart';
import 'pdf_report.dart';

String _safe(String s) => s.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

/// 고객목록 엑셀 내보내기.
Future<void> exportClientList(BuildContext context, AppData data) async {
  try {
    final bytes = buildClientListXlsx(data);
    await deliverFile(
      bytes,
      '고갱_고객목록_${isoDate(DateTime.now())}.xlsx',
      xlsxMime,
    );
  } catch (e) {
    if (context.mounted) toast(context, '엑셀을 만들지 못했어요: $e');
  }
}

/// 고객사 활동 보고서 PDF 내보내기.
Future<void> exportReport(
  BuildContext context,
  AppData data,
  String clientId,
) async {
  final client = data.client(clientId);
  if (client == null) return;
  try {
    final fonts = ReportFonts(
      regular: await rootBundle.load('assets/fonts/IBMPlexSansKR-Regular.ttf'),
      bold: await rootBundle.load('assets/fonts/IBMPlexSansKR-Bold.ttf'),
    );
    final bytes = await buildActivityReportPdf(data, clientId, fonts);
    await deliverFile(
      bytes,
      '${_safe(client.name)}_활동보고서_${isoDate(DateTime.now())}.pdf',
      'application/pdf',
    );
  } catch (e) {
    if (context.mounted) toast(context, '보고서를 만들지 못했어요: $e');
  }
}

/// 전체 백업 파일(JSON) 내려받기.
Future<void> exportBackup(BuildContext context, AppData data) async {
  final text = const JsonEncoder.withIndent(
    ' ',
  ).convert({...data.toJson(), 'exportedAt': DateTime.now().toIso8601String()});
  await deliverFile(
    Uint8List.fromList(utf8.encode(text)),
    '고갱_백업_${isoDate(DateTime.now())}.json',
    'application/json',
  );
}

/// 백업 파일을 읽는다. 고갱 백업이 아니면 예외.
AppData parseBackup(Uint8List bytes) {
  final j = jsonDecode(utf8.decode(bytes));
  if (j is! Map || j['app'] != 'gogang') {
    throw const FormatException('고갱 백업 파일이 아니에요');
  }
  return AppData.fromJson(j.cast<String, Object?>());
}
