import 'package:flutter_test/flutter_test.dart';
import 'package:gogang/calls/call_logic.dart';
import 'package:gogang/data/models.dart';

void main() {
  final start = DateTime(2026, 12, 30, 14, 5);

  AppData data({
    List<Project>? projects,
    List<Activity> activities = const [],
  }) => AppData(
    settings: CompanySettings.initial.copyWith(userName: '서다경'),
    clients: [
      Client(
        id: 'c1',
        name: '바이오랩',
        createdAt: DateTime(2026),
        contacts: const [
          Contact(id: 'k1', name: '김과장', phone: '+82 10-1234-5678'),
          Contact(id: 'k2', name: '번호없음'),
        ],
      ),
    ],
    projects:
        projects ??
        [
          Project(
            id: 'p1',
            clientId: 'c1',
            name: 'FDA 허가지원',
            createdAt: DateTime(2026, 1),
          ),
        ],
    activities: activities,
  );

  final call = PendingCall(
    id: '42',
    number: '01012345678',
    start: start,
    durationSec: 312,
    clientId: 'c1',
    contactName: '김과장',
  );

  test('전화번호 정리', () {
    expect(normalizePhone('+82 10-1234-5678'), '01012345678');
    expect(normalizePhone('010.1234.5678'), '01012345678');
    expect(normalizePhone('02-123-4567'), '021234567');
  });

  test('번호가 있는 담당자만 휴대폰에 넘긴다', () {
    final idx = contactIndex(data());
    expect(idx, hasLength(1));
    expect(idx.first['number'], '01012345678');
    expect(idx.first['contactName'], '김과장');
  });

  test('진행 중 프로젝트가 하나면 그것', () {
    expect(chooseProject(data(), 'c1', start)?.id, 'p1');
  });

  test('여럿이면 AI가 고른 이름, 없으면 최근 기록한 프로젝트', () {
    final projects = [
      Project(
        id: 'p1',
        clientId: 'c1',
        name: 'FDA 허가지원',
        createdAt: DateTime(2026, 1),
      ),
      Project(
        id: 'p2',
        clientId: 'c1',
        name: '임상시험 지원',
        createdAt: DateTime(2026, 2),
      ),
      Project(
        id: 'p3',
        clientId: 'c1',
        name: '끝난 일',
        createdAt: DateTime(2026, 3),
        endDate: DateTime(2026, 6),
      ),
    ];
    final d = data(
      projects: projects,
      activities: [
        Activity(
          id: 'a',
          clientId: 'c1',
          projectId: 'p1',
          date: DateTime(2026, 12, 1),
          type: '전화',
          content: 'x',
        ),
      ],
    );
    expect(activeProjects(d, 'c1', start).map((p) => p.id), ['p2', 'p1']);
    expect(chooseProject(d, 'c1', start, aiPick: '임상시험지원')?.id, 'p2');
    expect(chooseProject(d, 'c1', start, aiPick: '모르는 것')?.id, 'p1');
    expect(chooseProject(d, 'c1', start)?.id, 'p1');
    expect(chooseProject(data(projects: []), 'c1', start), isNull);
  });

  test('긴 받아쓰기는 문장 끝에서 나눈다', () {
    final text = List.generate(200, (i) => '문장 $i 입니다.').join(' ');
    final parts = splitTranscript(text, size: 300);
    expect(parts.length, greaterThan(1));
    expect(parts.every((p) => p.length <= 300), isTrue);
    expect(parts.join(' ').replaceAll(' ', ''), text.replaceAll(' ', ''));
    expect(splitTranscript('  '), isEmpty);
  });

  test('AI 답 나누기', () {
    final s = CallSummary.parse(
      '**제목:** 샘플 성능시험 일정 조율\n'
      '프로젝트: 임상시험 지원\n'
      '내용:\n- 시험 기관 두 곳 비교\n- 1월 10일까지 견적 받기',
    );
    expect(s.title, '샘플 성능시험 일정 조율');
    expect(s.project, '임상시험 지원');
    expect(s.body, '- 시험 기관 두 곳 비교\n- 1월 10일까지 견적 받기');

    final loose = CallSummary.parse('- 견적 다시 보내기\n- 다음 주 통화');
    expect(loose.title, '견적 다시 보내기');
    expect(CallSummary.parse('프로젝트: 모름\n제목: 안부').project, isNull);
  });

  test('활동기록 만들기', () {
    final d = data();
    final a = callActivity(
      data: d,
      call: call,
      project: d.projects.first,
      content: callContent(
        call: call,
        summary: const CallSummary(title: '견적 문의', body: '- 견적 보내기'),
      ),
    );
    expect(a.id, 'call-42');
    expect(a.type, '전화');
    expect(a.date, start);
    expect(a.title, '견적 문의');
    expect(a.body, '- 견적 보내기\n(전화 5분 · 자동 기록)');
    expect(a.attendees, const [Person('김과장'), Person('서다경', staff: true)]);

    final empty = callContent(call: call, note: '(녹음 없음)');
    expect(empty, '김과장님과 전화 통화\n(녹음 없음)\n(전화 5분 · 자동 기록)');

    final long = callContent(
      call: call,
      summary: CallSummary(title: '긴 통화', body: 'ㄱ' * 2000),
    );
    expect(long.length, lessThanOrEqualTo(1000));
    expect(long.endsWith('(전화 5분 · 자동 기록)'), isTrue);
  });
}
