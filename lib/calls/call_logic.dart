import '../core/constants.dart';
import '../data/models.dart';

/// 통화 자동 기록에서 쓰는 순수 로직(화면·기기와 상관없어서 테스트하기 쉽다).
///
/// 흐름: 통화가 끝나면 휴대폰(Kotlin)이 고객 연락처와의 통화만 골라 쌓아 두고,
/// 고갱을 열면 여기서 받아쓰기를 요약해 활동기록(유형 "전화")으로 만든다.

/// 전화번호를 숫자만 남기고 국가번호(+82)는 0으로 바꾼다. Kotlin 쪽과 규칙이 같아야 한다.
/// 예) "+82 10-1234-5678" → "01012345678"
String normalizePhone(String raw) {
  var d = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('82') && d.length >= 11) d = '0${d.substring(2)}';
  return d;
}

/// 휴대폰(Kotlin)에 넘겨 줄 고객 연락처 목록. 번호가 없거나 너무 짧은 연락처는 뺀다.
List<Map<String, String>> contactIndex(AppData data) => [
  for (final c in data.clients)
    for (final p in c.contacts)
      if (normalizePhone(p.phone).length >= 7)
        {
          'number': normalizePhone(p.phone),
          'clientId': c.id,
          'clientName': c.name,
          'contactName': p.name,
        },
];

/// 휴대폰이 쌓아 둔 통화 한 건.
class PendingCall {
  const PendingCall({
    required this.id,
    required this.number,
    required this.start,
    required this.durationSec,
    required this.clientId,
    required this.contactName,
  });

  final String id;
  final String number;
  final DateTime start;
  final int durationSec;
  final String clientId;
  final String contactName;

  factory PendingCall.fromMap(Map<Object?, Object?> m) => PendingCall(
    id: '${m['id']}',
    number: m['number'] as String? ?? '',
    start: DateTime.fromMillisecondsSinceEpoch((m['start'] as num).toInt()),
    durationSec: (m['duration'] as num?)?.toInt() ?? 0,
    clientId: m['clientId'] as String? ?? '',
    contactName: m['contactName'] as String? ?? '',
  );

  /// "5분", 1분이 안 되면 "40초".
  String get durationLabel =>
      durationSec < 60 ? '$durationSec초' : '${(durationSec / 60).round()}분';
}

/// 진행 중인 프로젝트(끝난 날이 없거나 아직 안 지난 것). 최근에 만든 것이 앞.
List<Project> activeProjects(AppData data, String clientId, DateTime when) {
  final list = data.projectsOf(clientId).where((p) {
    final end = p.endDate;
    return end == null ||
        !DateTime(end.year, end.month, end.day + 1).isBefore(when);
  }).toList();
  return list.reversed.toList();
}

/// 이 통화를 넣을 프로젝트를 고른다.
/// [aiPick]은 AI가 답한 프로젝트 이름(없으면 null).
/// 진행 중인 것이 하나면 그것, 여럿이면 AI가 고른 것, 아니면 가장 최근에 기록한 것.
Project? chooseProject(
  AppData data,
  String clientId,
  DateTime when, {
  String? aiPick,
}) {
  final all = data.projectsOf(clientId);
  if (all.isEmpty) return null;
  final active = activeProjects(data, clientId, when);
  final pool = active.isEmpty ? all : active;
  if (pool.length == 1) return pool.first;
  if (aiPick != null) {
    final pick = aiPick.replaceAll(RegExp(r'\s'), '');
    for (final p in pool) {
      if (p.name.replaceAll(RegExp(r'\s'), '') == pick) return p;
    }
    for (final p in pool) {
      final n = p.name.replaceAll(RegExp(r'\s'), '');
      if (n.isNotEmpty && (pick.contains(n) || n.contains(pick))) return p;
    }
  }
  final recent = data.activitiesOfClient(clientId);
  for (final a in recent) {
    final p = pool.where((p) => p.id == a.projectId).firstOrNull;
    if (p != null) return p;
  }
  return pool.first;
}

/// 휴대폰 AI(Gemini Nano)는 한 번에 받는 글이 짧아서(약 4,000토큰) 받아쓰기를 나눈다.
const transcriptChunkChars = 1500;

/// 받아쓰기를 문장 경계에서 [size]자 안팎으로 나눈다.
List<String> splitTranscript(String text, {int size = transcriptChunkChars}) {
  final t = text.trim();
  if (t.length <= size) return t.isEmpty ? const [] : [t];
  final out = <String>[];
  var i = 0;
  while (i < t.length) {
    var end = i + size;
    if (end >= t.length) {
      out.add(t.substring(i).trim());
      break;
    }
    // 끝에서 가까운 문장 끝(. ? ! 줄바꿈 공백)을 찾는다.
    var cut = -1;
    for (var j = end; j > i + size ~/ 2; j--) {
      final ch = t[j - 1];
      if ('.?!\n'.contains(ch)) {
        cut = j;
        break;
      }
    }
    if (cut < 0) {
      final sp = t.lastIndexOf(' ', end);
      cut = sp > i + size ~/ 2 ? sp : end;
    }
    out.add(t.substring(i, cut).trim());
    i = cut;
  }
  return out.where((s) => s.isNotEmpty).toList();
}

/// 긴 통화의 한 부분을 짧게 줄이는 요청.
String chunkPrompt(String chunk) =>
    '다음은 업무 전화 통화를 기계로 받아쓴 글의 일부입니다. 받아쓰기에는 틀린 글자가 있을 수 있습니다.\n'
    '논의한 일, 정한 것, 다음에 할 일, 날짜와 숫자만 한국어로 짧게 정리하세요.\n'
    '3~5줄, 각 줄은 "- "로 시작하세요. 다른 말은 쓰지 마세요.\n\n'
    '[통화 내용]\n$chunk';

/// 마지막 요약 요청. [projects]가 둘 이상이면 어느 프로젝트인지도 고르게 한다.
String finalPrompt({
  required String clientName,
  required String contactName,
  required List<String> projects,
  required String content,
  required bool isNotes,
}) {
  final pick = projects.length > 1;
  return '아래는 ${clientName.isEmpty ? '고객사' : clientName}의 '
      '${contactName.isEmpty ? '담당자' : '$contactName님'}과 한 업무 전화 통화'
      '${isNotes ? '를 부분별로 정리한 메모' : '를 기계로 받아쓴 글'}입니다. '
      '받아쓰기에는 틀린 글자가 있을 수 있습니다.\n'
      '${pick ? '진행 중인 프로젝트: ${projects.join(', ')}\n' : ''}'
      '활동 일지에 남길 수 있게 아래 형식 그대로 한국어로 쓰세요. 다른 말은 쓰지 마세요.\n'
      '제목: (무슨 일로 통화했는지 20자 안의 한 줄)\n'
      '${pick ? '프로젝트: (위 목록 중 하나를 그대로. 모르면 모름)\n' : ''}'
      '내용:\n'
      '- (논의한 일)\n'
      '- (정한 것)\n'
      '- (다음에 할 일과 날짜)\n\n'
      '[통화 내용]\n$content';
}

/// AI 답을 제목·프로젝트·내용으로 나눈다. 형식을 안 지켜도 최대한 살린다.
class CallSummary {
  const CallSummary({required this.title, required this.body, this.project});

  final String title;
  final String body;
  final String? project;

  static CallSummary parse(String raw) {
    final lines = raw
        .replaceAll('**', '')
        .split('\n')
        .map((l) => l.trimRight())
        .toList();
    String? title;
    String? project;
    final body = <String>[];
    var inBody = false;
    String after(String l) => l.substring(l.indexOf(':') + 1).trim();
    for (final l in lines) {
      final s = l.trim();
      if (s.isEmpty) continue;
      if (!inBody && s.startsWith('제목') && s.contains(':')) {
        title = after(s);
      } else if (!inBody && s.startsWith('프로젝트') && s.contains(':')) {
        final p = after(s);
        project = (p.isEmpty || p.contains('모름')) ? null : p;
      } else if (s.startsWith('내용') && s.contains(':')) {
        inBody = true;
        final rest = after(s);
        if (rest.isNotEmpty) body.add(rest);
      } else {
        body.add(s);
      }
    }
    if (title == null || title.isEmpty) {
      title = body.isEmpty ? '' : body.removeAt(0).replaceFirst('- ', '');
    }
    return CallSummary(
      title: title.replaceAll(RegExp(r'^[("\s]+|[)"\s]+$'), ''),
      body: body.join('\n'),
      project: project,
    );
  }
}

/// 요약 없이 받아쓰기를 그대로 남길 때 쓰는 앞부분.
String transcriptExcerpt(String text, {int max = 800}) {
  final t = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  return t.length <= max ? '받아쓰기: $t' : '받아쓰기: ${t.substring(0, max)}…';
}

/// 활동기록 내용(첫 줄이 제목). 1,000자를 넘지 않게 자른다.
String callContent({
  required PendingCall call,
  CallSummary? summary,
  String? note,
}) {
  final footer = '(전화 ${call.durationLabel} · 자동 기록)';
  final title = (summary?.title.isNotEmpty ?? false)
      ? summary!.title
      : '${call.contactName.isEmpty ? '' : '${call.contactName}님과 '}전화 통화';
  final parts = [
    title,
    if (summary != null && summary.body.isNotEmpty) summary.body,
    ?note,
    footer,
  ];
  var text = parts.join('\n');
  const max = AppConstants.activityContentMaxLength;
  if (text.length > max) {
    final head = parts.take(parts.length - 1).join('\n');
    text = '${head.substring(0, max - footer.length - 2)}…\n$footer';
  }
  return text;
}

/// 통화 한 건으로 만든 활동기록.
Activity callActivity({
  required AppData data,
  required PendingCall call,
  required Project project,
  required String content,
}) {
  final me = data.settings.userName.trim();
  return Activity(
    id: 'call-${call.id}',
    clientId: call.clientId,
    projectId: project.id,
    date: call.start,
    hasTime: true,
    type: '전화',
    attendees: [
      if (call.contactName.isNotEmpty) Person(call.contactName),
      if (me.isNotEmpty) Person(me, staff: true),
    ],
    content: content,
  );
}
