import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:gogang/calls/call_bridge.dart';
import 'package:gogang/calls/call_logger.dart';
import 'package:gogang/calls/call_logic.dart';
import 'package:gogang/calls/call_settings_screen.dart';
import 'package:gogang/core/firebase_status.dart';
import 'package:gogang/data/models.dart';
import 'package:gogang/data/providers.dart';
import 'package:gogang/data/repository.dart';

/// 휴대폰 없이 통화 기능을 흉내 낸다.
class FakeBridge extends CallBridge {
  FakeBridge({
    this.text,
    this.found = true,
    this.aiError,
    this.prompt = 'downloadable',
  });

  final String prompt;

  final String? text;
  final bool found;
  final String? aiError;
  final removed = <String>[];
  final prompts = <String>[];
  List<Map<String, String>> contacts = [];

  @override
  bool get supported => true;

  @override
  Future<CallSetupStatus> status() async => CallSetupStatus(
    supported: true,
    enabled: true,
    permissions: {
      'phone': true,
      'callLog': true,
      'audio': false,
      'notify': true,
    },
    speech: 'available',
    prompt: prompt,
  );

  @override
  Future<void> syncContacts(List<Map<String, String>> c) async => contacts = c;

  @override
  Future<List<PendingCall>> pendingCalls() async => [
    if (!removed.contains('7'))
      PendingCall(
        id: '7',
        number: '01012345678',
        start: DateTime(2026, 12, 30, 10),
        durationSec: 185,
        clientId: 'c1',
        contactName: '김과장',
      ),
  ];

  @override
  Future<void> removePending(String id) async => removed.add(id);

  @override
  Future<TranscriptResult> transcribe(PendingCall c) async =>
      TranscriptResult(found: found, text: text);

  @override
  Future<String> generate(String prompt) async {
    prompts.add(prompt);
    if (aiError != null) throw AiError(aiError!);
    return '제목: 견적서 다시 보내기\n내용:\n- 단가 조정 요청\n- 금요일까지 회신';
  }
}

AppData _data() => AppData(
  settings: CompanySettings.initial.copyWith(userName: '서다경'),
  clients: [
    Client(
      id: 'c1',
      name: '바이오랩',
      createdAt: DateTime(2026),
      contacts: const [Contact(id: 'k', name: '김과장', phone: '010-1234-5678')],
    ),
  ],
  projects: [
    Project(
      id: 'p1',
      clientId: 'c1',
      name: '품질 컨설팅',
      createdAt: DateTime(2026),
    ),
  ],
  activities: const [],
);

Future<(MemoryRepository, FakeBridge)> _run(FakeBridge bridge) async {
  final repo = MemoryRepository(_data());
  final c = ProviderContainer(
    overrides: [
      repositoryProvider.overrideWithValue(repo),
      callBridgeProvider.overrideWithValue(bridge),
      firebaseReadyProvider.overrideWithValue(false),
    ],
  );
  addTearDown(c.dispose);
  c.listen(dataProvider, (_, _) {});
  await c.read(appDataProvider.future);
  await c.read(callLoggerProvider.notifier).run();
  return (repo, bridge);
}

void main() {
  test('고객 통화를 요약해서 바로 등록한다', () async {
    final (repo, bridge) = await _run(FakeBridge(text: '안녕하세요 견적 건으로 전화드렸어요'));
    final a = repo.data.activities.single;
    expect(a.id, 'call-7');
    expect(a.type, '전화');
    expect(a.projectId, 'p1');
    expect(a.title, '견적서 다시 보내기');
    expect(a.body, '- 단가 조정 요청\n- 금요일까지 회신\n(전화 3분 · 자동 기록)');
    expect(bridge.removed, ['7']);
    expect(bridge.contacts.single['number'], '01012345678');
  });

  test('녹음이 없으면 날짜·상대만 기록한다', () async {
    final (repo, _) = await _run(FakeBridge(found: false));
    expect(repo.data.activities.single.title, '김과장님과 전화 통화');
  });

  test('요약 AI가 없는 휴대폰은 받아쓰기를 그대로 남긴다', () async {
    final (repo, _) = await _run(
      FakeBridge(text: '샘플 두 개 보내 주세요', aiError: 'unavailable'),
    );
    expect(repo.data.activities.single.body, startsWith('받아쓰기: 샘플 두 개'));
  });

  test('AI가 준비 중이면 기다렸다가 다음에 정리한다', () async {
    final (repo, bridge) = await _run(
      FakeBridge(text: '내용', aiError: 'not_ready'),
    );
    expect(repo.data.activities, isEmpty);
    expect(bridge.removed, isEmpty);
  });

  test('긴 통화는 나눠서 요약한다', () async {
    final long = List.generate(300, (i) => '이야기 $i 입니다.').join(' ');
    final (repo, bridge) = await _run(FakeBridge(text: long));
    expect(bridge.prompts.length, greaterThan(2));
    expect(bridge.prompts.last, contains('부분별로 정리한 메모'));
    expect(repo.data.activities, hasLength(1));
  });

  testWidgets('설정 화면', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [callBridgeProvider.overrideWithValue(FakeBridge())],
        child: const MaterialApp(home: CallSettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('켜져 있어요'), findsOneWidget);
    expect(find.text('허용하기'), findsOneWidget);
    expect(find.text('내려받기'), findsOneWidget);
  });

  testWidgets('휴대폰 AI 앱이 빈 버전이면 업데이트 버튼', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          callBridgeProvider.overrideWithValue(
            FakeBridge(prompt: 'needs_update'),
          ),
        ],
        child: const MaterialApp(home: CallSettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Play 스토어에서 업데이트'), findsOneWidget);
    expect(find.textContaining('쓸 수 없어요'), findsNothing);
  });

  testWidgets('휴대폰 AI가 설정을 받는 중이면 준비 중이라고', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          callBridgeProvider.overrideWithValue(FakeBridge(prompt: 'preparing')),
        ],
        child: const MaterialApp(home: CallSettingsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('준비하는 중이에요'), findsOneWidget);
    expect(find.textContaining('쓸 수 없어요'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  test('휴대폰 AI 앱 업데이트가 필요하면 기다렸다가 다음에 정리한다', () async {
    final (repo, bridge) = await _run(
      FakeBridge(text: '내용', aiError: 'needs_update'),
    );
    expect(repo.data.activities, isEmpty);
    expect(bridge.removed, isEmpty);
  });
}
