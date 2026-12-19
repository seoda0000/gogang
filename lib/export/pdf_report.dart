import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/format.dart';
import '../data/models.dart';

/// 보고서에 쓰는 글꼴(IBM Plex Sans KR). 앱에서는 rootBundle에서 읽어 넘긴다.
class ReportFonts {
  const ReportFonts({required this.regular, required this.bold});

  final ByteData regular;
  final ByteData bold;
}

/// 프로젝트 활동 보고서 PDF. pptx 5쪽 양식 그대로:
/// 제목 → 고객사명 표 → 프로젝트마다 (프로젝트명/시작일/종료일 표 +
/// 날짜/활동유형/참석자/활동내용 표), 프로젝트 사이 가로줄, 흑백.
Future<Uint8List> buildActivityReportPdf(
  AppData data,
  String clientId,
  ReportFonts fonts, {
  String? projectId,
}) async {
  final client = data.client(clientId);
  final regular = pw.Font.ttf(fonts.regular);
  final bold = pw.Font.ttf(fonts.bold);
  final theme = pw.ThemeData.withFont(base: regular, bold: bold);

  final projects = projectId == null
      ? data.projectsOf(clientId)
      : [?data.project(projectId)];

  const solid = pw.BorderSide(color: PdfColors.black, width: 0.8);
  const dashed = pw.BorderSide(
    color: PdfColors.black,
    width: 0.6,
    style: pw.BorderStyle.dashed,
  );
  const dashedAll = pw.TableBorder(
    left: dashed,
    top: dashed,
    right: dashed,
    bottom: dashed,
    horizontalInside: dashed,
    verticalInside: dashed,
  );

  pw.Widget cell(
    String text, {
    bool head = false,
    pw.TextAlign align = pw.TextAlign.left,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: 9.5,
        font: head ? bold : regular,
        lineSpacing: 2,
      ),
    ),
  );

  final content = <pw.Widget>[
    pw.Text('프로젝트 활동 보고서', style: pw.TextStyle(font: bold, fontSize: 18)),
    pw.SizedBox(height: 18),
    pw.Table(
      border: const pw.TableBorder(
        left: solid,
        top: solid,
        right: solid,
        bottom: solid,
        verticalInside: solid,
      ),
      columnWidths: const {0: pw.FlexColumnWidth(1), 1: pw.FlexColumnWidth(1)},
      children: [
        pw.TableRow(
          children: [
            cell('고객사명', head: true, align: pw.TextAlign.center),
            cell(client?.name ?? '', align: pw.TextAlign.center),
          ],
        ),
      ],
    ),
  ];

  for (var i = 0; i < projects.length; i++) {
    final p = projects[i];
    final acts = data.activitiesOfProject(p.id).reversed.toList();
    content.addAll([
      pw.SizedBox(height: 18),
      pw.Table(
        border: dashedAll,
        columnWidths: const {
          0: pw.FlexColumnWidth(0.6),
          1: pw.FlexColumnWidth(1),
        },
        children: [
          for (final (label, value) in [
            ('프로젝트명', p.name),
            ('시작일', isoDate(p.startDate)),
            ('종료일', isoDate(p.endDate)),
          ])
            pw.TableRow(children: [cell(label, head: true), cell(value)]),
        ],
      ),
      pw.SizedBox(height: 14),
      pw.Table(
        border: dashedAll,
        columnWidths: const {
          0: pw.FlexColumnWidth(0.95),
          1: pw.FlexColumnWidth(0.85),
          2: pw.FlexColumnWidth(1.05),
          3: pw.FlexColumnWidth(2.15),
        },
        children: [
          pw.TableRow(
            repeat: true,
            children: [
              for (final h in ['날짜', '활동유형', '참석자', '활동내용'])
                cell(h, head: true, align: pw.TextAlign.center),
            ],
          ),
          if (acts.isEmpty)
            pw.TableRow(children: [for (var k = 0; k < 4; k++) cell(' ')]),
          for (final a in acts)
            pw.TableRow(
              children: [
                cell(isoDate(a.date)),
                cell(a.type),
                cell(a.attendees.map((e) => e.name).join(', ')),
                cell(a.content.trim()),
              ],
            ),
        ],
      ),
      if (i < projects.length - 1) ...[
        pw.SizedBox(height: 22),
        pw.Divider(thickness: 0.8, color: PdfColors.black, height: 1),
      ],
    ]);
  }

  final doc = pw.Document(
    theme: theme,
    title: '${client?.name ?? ''} 프로젝트 활동 보고서',
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(48, 52, 48, 48),
      build: (context) => content,
    ),
  );
  return doc.save();
}
