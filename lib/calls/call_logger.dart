import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../data/providers.dart';
import 'call_bridge.dart';
import 'call_logic.dart';

final callBridgeProvider = Provider<CallBridge>((ref) => const CallBridge());

/// 통화 자동 기록 진행 상황. 화면 아래 띠와 알림 문구에 쓴다.
class CallLogState {
  const CallLogState({this.progress, this.notice});

  /// 정리 중이면 "통화 기록 정리 중 (1/2)" 같은 문구, 아니면 null.
  final String? progress;

  /// 끝난 뒤 한 번 보여 줄 문구.
  final String? notice;
}

final callLoggerProvider = NotifierProvider<CallLogger, CallLogState>(
  CallLogger.new,
);

/// 고갱이 화면에 있을 때(휴대폰 AI는 화면에 있을 때만 쓸 수 있다) 쌓인 고객 통화를
/// 받아쓰고 요약해 활동기록으로 등록한다. 등록된 연락처의 통화는 바로 등록한다.
class CallLogger extends Notifier<CallLogState> {
  bool _running = false;

  CallBridge get _bridge => ref.read(callBridgeProvider);

  @override
  CallLogState build() => const CallLogState();

  void clearNotice() {
    if (state.notice != null) state = CallLogState(progress: state.progress);
  }

  /// 고객 연락처를 휴대폰에 알려 둔다(통화가 끝났을 때 고객인지 가려내는 데 쓴다).
  Future<void> syncContacts(AppData data) async {
    if (!_bridge.supported) return;
    try {
      await _bridge.syncContacts(contactIndex(data));
    } catch (e) {
      debugPrint('연락처 넘기기 실패: $e');
    }
  }

  Future<void> run() async {
    if (_running || !_bridge.supported) return;
    _running = true;
    try {
      final st = await _bridge.status();
      if (!st.enabled) return;
      await syncContacts(ref.read(dataProvider));
      final calls = await _bridge.pendingCalls();
      if (calls.isEmpty) return;

      var saved = 0;
      var noProject = 0;
      String? stopReason;
      for (var i = 0; i < calls.length; i++) {
        final call = calls[i];
        final data = ref.read(dataProvider);
        final client = data.client(call.clientId);
        if (client == null) {
          // 그사이 고객사를 지웠다.
          await _bridge.removePending(call.id);
          continue;
        }
        if (data.projectsOf(client.id).isEmpty) {
          noProject++;
          continue;
        }
        state = CallLogState(
          progress:
              '통화 기록을 정리하고 있어요 (${i + 1}/${calls.length})\n'
              '${client.name} ${call.contactName}님 · ${call.durationLabel}',
        );

        CallSummary? summary;
        String? note;
        final tr = await _bridge.transcribe(call);
        final err = tr.error;
        if (err != null && AiError.retryLaterCode(err)) {
          stopReason = err;
          break;
        } else if (err == 'unavailable') {
          note = '(이 휴대폰에서는 통화 요약을 쓸 수 없어 내용은 비워 두었어요)';
        } else if (err == 'permission') {
          note = '(녹음 파일을 읽는 권한이 없어 내용은 비워 두었어요)';
        } else if (!tr.found) {
          note = '(통화 녹음을 찾지 못해 내용은 비워 두었어요)';
        } else if (err != null || (tr.text ?? '').trim().isEmpty) {
          note = '(통화 내용을 알아듣지 못해 내용은 비워 두었어요)';
        } else {
          try {
            summary = await _summarize(
              data: data,
              call: call,
              clientName: client.name,
              text: tr.text!,
            );
          } on AiError catch (e) {
            if (e.retryLater) {
              stopReason = e.code;
              break;
            }
            if (e.code == 'unavailable') {
              // 요약 AI가 없는 휴대폰: 받아쓴 글을 그대로 남긴다.
              summary = CallSummary(
                title: '',
                body: transcriptExcerpt(tr.text!),
              );
            } else {
              note = '(요약하지 못해 내용은 비워 두었어요)';
            }
          }
        }

        final project = chooseProject(
          data,
          client.id,
          call.start,
          aiPick: summary?.project,
        )!;
        await ref
            .read(repositoryProvider)
            .saveActivity(
              callActivity(
                data: data,
                call: call,
                project: project,
                content: callContent(call: call, summary: summary, note: note),
              ),
            );
        await _bridge.removePending(call.id);
        saved++;
      }

      final parts = [
        if (saved > 0) '통화 $saved건을 기록했어요',
        if (noProject > 0) '프로젝트가 없는 고객사 통화 $noProject건은 프로젝트를 만들면 기록돼요',
        if (stopReason == 'not_ready') '휴대폰 AI를 준비하는 중이라 나머지는 다음에 정리할게요',
        if (stopReason == 'busy') '휴대폰 AI가 바빠서 나머지는 다음에 정리할게요',
        if (stopReason == 'needs_update')
          '휴대폰 AI 앱을 업데이트해야 통화를 정리할 수 있어요. 우리 회사 → 통화 자동 기록 설정을 봐 주세요',
      ];
      state = CallLogState(notice: parts.isEmpty ? null : parts.join('\n'));
    } catch (e) {
      debugPrint('통화 자동 기록 실패: $e');
      state = const CallLogState();
    } finally {
      _running = false;
      if (state.progress != null) state = CallLogState(notice: state.notice);
    }
  }

  /// 받아쓰기가 길면 나눠서 줄인 뒤 한 번 더 요약한다.
  Future<CallSummary> _summarize({
    required AppData data,
    required PendingCall call,
    required String clientName,
    required String text,
  }) async {
    var content = text.trim();
    var isNotes = false;
    for (
      var round = 0;
      round < 3 && content.length > transcriptChunkChars;
      round++
    ) {
      final notes = <String>[];
      for (final c in splitTranscript(content)) {
        notes.add((await _bridge.generate(chunkPrompt(c))).trim());
      }
      content = notes.where((n) => n.isNotEmpty).join('\n');
      isNotes = true;
    }
    if (content.length > transcriptChunkChars) {
      content = content.substring(0, transcriptChunkChars);
    }
    final projects = activeProjects(data, call.clientId, call.start);
    final raw = await _bridge.generate(
      finalPrompt(
        clientName: clientName,
        contactName: call.contactName,
        projects: [for (final p in projects) p.name],
        content: content,
        isNotes: isNotes,
      ),
    );
    return CallSummary.parse(raw);
  }
}
