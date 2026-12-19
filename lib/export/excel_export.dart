import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../core/format.dart';
import '../data/models.dart';

const xlsxMime =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// 고객목록 엑셀: "고객사 목록", "활동기록" 두 시트. 남색 머리행.
Uint8List buildClientListXlsx(AppData data, {DateTime? now}) {
  now ??= DateTime.now();
  final excel = Excel.createExcel();
  final first = excel.getDefaultSheet()!;
  excel.rename(first, '고객사 목록');
  final clients = excel['고객사 목록'];
  final log = excel['활동기록'];
  excel.setDefaultSheet('고객사 목록');

  final staffLabel = '${data.settings.companyName} 참석자';

  // ---- 고객사 목록
  _title(clients, '고갱 · 고객사 목록 · ${isoDate(now)} 출력');
  _header(clients, [
    '고객사명',
    '주소',
    '홈페이지',
    '담당자명',
    '이메일',
    '전화번호',
    '프로젝트',
    '최근 활동일',
  ]);
  var r = 3;
  for (final c in data.clientsByRecent) {
    final projects = data.projectsOf(c.id);
    final projectText = projects.isEmpty
        ? ''
        : projects.length == 1
        ? projects.first.name
        : '${projects.first.name} 외 ${projects.length - 1}';
    final last = data.lastActivityOf(c.id);
    final contacts = c.contacts.isEmpty ? [null] : c.contacts;
    for (var i = 0; i < contacts.length; i++) {
      final ct = contacts[i];
      _row(clients, r++, [
        c.name,
        c.address,
        c.homepage,
        ct?.name ?? '',
        ct?.email ?? '',
        ct?.phone ?? '',
        i == 0 ? projectText : '',
        i == 0 ? (last == null ? '기록 없음' : isoDate(last)) : '',
      ]);
    }
  }
  _widths(clients, [18, 30, 26, 12, 26, 16, 20, 14]);

  // ---- 활동기록
  _title(log, '고갱 · 활동기록 · ${isoDate(now)} 출력');
  _header(log, [
    '날짜',
    '시간',
    '고객사',
    '프로젝트',
    '유형',
    '고객사 참석자',
    staffLabel,
    '제목',
    '내용',
  ]);
  r = 3;
  final acts = [...data.activities]..sort((a, b) => b.date.compareTo(a.date));
  for (final a in acts) {
    _row(log, r++, [
      isoDate(a.date),
      a.hasTime ? shortTime(a.date) : '',
      data.client(a.clientId)?.name ?? '',
      data.project(a.projectId)?.name ?? '',
      a.type,
      a.attendees.where((p) => !p.staff).map((p) => p.name).join(', '),
      a.attendees.where((p) => p.staff).map((p) => p.name).join(', '),
      a.title,
      a.body,
    ]);
  }
  _widths(log, [13, 11, 16, 16, 12, 14, 14, 18, 60]);

  return Uint8List.fromList(excel.encode()!);
}

final _navy = ExcelColor.fromHexString('#1F3A68');
final _muted = ExcelColor.fromHexString('#5B6472');
final _rowBg = ExcelColor.fromHexString('#F1F3F7');
final _line = ExcelColor.fromHexString('#DDE2EA');
const _font = 'IBM Plex Sans KR';

void _title(Sheet s, String text) {
  final c = s.cell(CellIndex.indexByString('A1'));
  c.value = TextCellValue(text);
  c.cellStyle = CellStyle(
    fontColorHex: _muted,
    fontSize: 10,
    fontFamily: _font,
  );
}

void _header(Sheet s, List<String> labels) {
  for (var i = 0; i < labels.length; i++) {
    final c = s.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 2));
    c.value = TextCellValue(labels[i]);
    c.cellStyle = CellStyle(
      bold: true,
      fontSize: 11,
      fontFamily: _font,
      fontColorHex: ExcelColor.white,
      backgroundColorHex: _navy,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );
  }
  s.setRowHeight(2, 26);
}

void _row(Sheet s, int row, List<String> values) {
  final b = Border(borderStyle: BorderStyle.Thin, borderColorHex: _line);
  for (var i = 0; i < values.length; i++) {
    final c = s.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: row));
    c.value = TextCellValue(values[i]);
    c.cellStyle = CellStyle(
      fontSize: 11,
      fontFamily: _font,
      backgroundColorHex: _rowBg,
      textWrapping: TextWrapping.WrapText,
      verticalAlign: VerticalAlign.Top,
      bottomBorder: b,
      topBorder: b,
      leftBorder: b,
      rightBorder: b,
    );
  }
}

void _widths(Sheet s, List<double> widths) {
  for (var i = 0; i < widths.length; i++) {
    s.setColumnWidth(i, widths[i]);
  }
}
