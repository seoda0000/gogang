import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:gogang/app.dart';
import 'package:gogang/data/models.dart';
import 'package:gogang/data/providers.dart';
import 'package:gogang/data/repository.dart';

void main() {
  testWidgets('고객사·프로젝트를 만들고 기록을 남긴다', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final repo = MemoryRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [repositoryProvider.overrideWithValue(repo)],
        child: const GogangApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('오늘 활동 기록하기'), findsOneWidget);
    await tester.tap(find.text('오늘 활동 기록하기'));
    await tester.pumpAndSettle();

    // 고객사 추가
    await tester.tap(find.text('+ 고객사 추가'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '태현엔지니어링');
    await tester.pump();
    await tester.tap(find.text('고객사 만들기'));
    await tester.pumpAndSettle();
    expect(repo.data.clients.single.name, '태현엔지니어링');

    // 프로젝트 추가(자주 쓰는 이름 칩)
    await tester.tap(find.text('+ 프로젝트 추가'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FDA 허가지원'));
    await tester.pump();
    await tester.tap(find.text('프로젝트 만들기'));
    await tester.pumpAndSettle();
    expect(repo.data.projects.single.name, 'FDA 허가지원');

    // 기록 남기기
    await tester.tap(find.text('+ 오늘 기록 남기기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이메일'));
    await tester.tap(find.text('서다경'));
    await tester.enterText(find.byType(TextField).last, '기술문서 작성 지원');
    await tester.pump();
    await tester.tap(find.text('저장하기'));
    await tester.pumpAndSettle();

    final a = repo.data.activities.single;
    expect(a.type, '이메일');
    expect(a.attendees, [const Person('서다경', staff: true)]);
    expect(find.text('기술문서 작성 지원'), findsOneWidget);
  });

  test('백업 JSON을 다시 읽으면 같은 데이터가 나온다', () {
    final d = AppData(
      settings: CompanySettings.initial,
      clients: [Client(id: 'c', name: '젠바디', createdAt: DateTime(2025))],
      projects: [
        Project(id: 'p', clientId: 'c', name: '교육', createdAt: DateTime(2025)),
      ],
      activities: [
        Activity(
          id: 'a',
          clientId: 'c',
          projectId: 'p',
          date: DateTime(2025, 7, 4, 14),
          type: '전화',
          content: '일정 확인',
        ),
      ],
    );
    final back = AppData.fromJson(d.toJson());
    expect(back.clients.single.name, '젠바디');
    expect(back.activities.single.date, DateTime(2025, 7, 4, 14));
  });
}
