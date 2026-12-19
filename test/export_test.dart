import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gogang/data/models.dart';
import 'package:gogang/export/excel_export.dart';
import 'package:gogang/export/pdf_report.dart';

AppData sample() {
  final c = Client(
    id: 'c1',
    name: '태현엔지니어링',
    contacts: const [
      Contact(id: 'k1', name: '김지현', email: 'jh.kim@example.com'),
      Contact(id: 'k2', name: '박성우'),
    ],
    createdAt: DateTime(2025, 7, 1),
  );
  final p1 = Project(
    id: 'p1',
    clientId: 'c1',
    name: 'FDA 허가지원',
    startDate: DateTime(2025, 7, 20),
    createdAt: DateTime(2025, 7, 1),
  );
  final p2 = Project(
    id: 'p2',
    clientId: 'c1',
    name: '임상시험 지원',
    createdAt: DateTime(2025, 7, 2),
  );
  Activity a(String id, int d, String type, List<Person> who, String text) =>
      Activity(
        id: id,
        clientId: 'c1',
        projectId: 'p1',
        date: DateTime(2025, 7, d, 14),
        type: type,
        attendees: who,
        content: text,
      );
  return AppData(
    settings: CompanySettings.initial,
    clients: [c],
    projects: [p1, p2],
    activities: [
      a('a1', 20, '대면회의', const [
        Person('김지현'),
        Person('이수민', staff: true),
      ], '일정조율'),
      a('a2', 21, '비대면 회의', const [Person('박성우')], '품질문서 검토\n보완 항목 5건 공유.'),
      a('a3', 22, '이메일', const [Person('이소영')], '기술문서 작성 지원 ' * 20),
    ],
  );
}

void main() {
  test('엑셀: 두 시트', () {
    final bytes = buildClientListXlsx(sample(), now: DateTime(2026, 12, 19));
    expect(bytes.length, greaterThan(1000));
    final out = Platform.environment['GOGANG_OUT'];
    if (out != null) File('$out/clients.xlsx').writeAsBytesSync(bytes);
  });

  test('PDF 보고서', () async {
    ByteData font(String w) => ByteData.sublistView(
      File('assets/fonts/IBMPlexSansKR-$w.ttf').readAsBytesSync(),
    );
    final bytes = await buildActivityReportPdf(
      sample(),
      'c1',
      ReportFonts(regular: font('Regular'), bold: font('Bold')),
    );
    expect(bytes.length, greaterThan(1000));
    final out = Platform.environment['GOGANG_OUT'];
    if (out != null) File('$out/report.pdf').writeAsBytesSync(bytes);
  });
}
