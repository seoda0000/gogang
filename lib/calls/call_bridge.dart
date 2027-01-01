import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'call_logic.dart';

/// 안드로이드 쪽(Kotlin, MainActivity.kt) 통화 기능과 이야기하는 통로.
/// 웹·다른 기기에서는 [supported]가 false이고 아무것도 하지 않는다.
class CallBridge {
  const CallBridge();

  static const _ch = MethodChannel('gogang/calls');

  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<T?> _call<T>(String method, [Object? args]) async {
    if (!supported) return null;
    return _ch.invokeMethod<T>(method, args);
  }

  /// 켜짐 여부, 권한, 휴대폰 AI 준비 상태.
  Future<CallSetupStatus> status() async {
    final m = await _call<Map<Object?, Object?>>('status');
    return m == null ? CallSetupStatus.unsupported : CallSetupStatus.fromMap(m);
  }

  Future<void> setEnabled(bool on) => _call<void>('setEnabled', {'on': on});

  /// 필요한 권한을 한꺼번에 물어본다. 끝나면 새 상태를 돌려준다.
  Future<void> requestPermissions() => _call<void>('requestPermissions');

  /// 휴대폰 설정의 고갱 앱 정보 화면(권한을 "거부"로 막았을 때).
  Future<void> openAppSettings() => _call<void>('openAppSettings');

  /// Play 스토어의 Android AICore(휴대폰 AI 앱) 화면을 연다.
  Future<void> openAiCoreStore() => _call<void>('openAiCoreStore');

  /// 휴대폰 AI 모델 내려받기를 시작한다.
  Future<void> prepareAi() => _call<void>('prepareAi');

  /// 고객 연락처 목록을 휴대폰에 넘긴다(통화가 끝날 때 고객인지 알아보는 데 쓴다).
  Future<void> syncContacts(List<Map<String, String>> contacts) =>
      _call<void>('syncContacts', {'contacts': contacts});

  /// 통화 기록을 다시 훑고, 아직 정리 안 한 고객 통화를 돌려준다.
  Future<List<PendingCall>> pendingCalls() async {
    final list = await _call<List<Object?>>('pendingCalls') ?? const [];
    return list
        .whereType<Map<Object?, Object?>>()
        .map(PendingCall.fromMap)
        .toList();
  }

  Future<void> removePending(String id) =>
      _call<void>('removePending', {'id': id});

  /// 통화 녹음을 찾아 휴대폰 안에서 받아쓴다.
  Future<TranscriptResult> transcribe(PendingCall c) async {
    final m = await _call<Map<Object?, Object?>>('transcribe', {
      'start': c.start.millisecondsSinceEpoch,
      'duration': c.durationSec,
      'number': c.number,
    });
    if (m == null) return const TranscriptResult(error: 'unsupported');
    return TranscriptResult(
      found: m['found'] == true,
      text: m['text'] as String?,
      error: m['error'] as String?,
    );
  }

  /// 휴대폰 AI(Gemini Nano)에 글을 넘기고 답을 받는다.
  /// 실패하면 [AiError]를 던진다.
  Future<String> generate(String prompt) async {
    try {
      return await _call<String>('generate', {'prompt': prompt}) ?? '';
    } on PlatformException catch (e) {
      throw AiError(e.code, e.message);
    }
  }
}

/// 받아쓰기 결과. [error]: not_ready(모델 내려받는 중), unavailable(이 휴대폰 안 됨),
/// busy, background(고갱이 화면에 없음), permission, other.
class TranscriptResult {
  const TranscriptResult({this.found = false, this.text, this.error});

  final bool found;
  final String? text;
  final String? error;
}

class AiError implements Exception {
  const AiError(this.code, [this.message]);

  /// transcribe와 같은 이름을 쓴다.
  final String code;
  final String? message;

  /// 나중에 고갱을 다시 열면 될 일시적인 문제인지.
  bool get retryLater => retryLaterCode(code);

  static bool retryLaterCode(String code) =>
      code == 'not_ready' ||
      code == 'busy' ||
      code == 'background' ||
      code == 'needs_update';

  @override
  String toString() => 'AiError($code, $message)';
}

/// 권한 이름: phone(전화 상태), callLog(통화 기록), audio(녹음 파일), notify(알림).
class CallSetupStatus {
  const CallSetupStatus({
    required this.supported,
    required this.enabled,
    required this.permissions,
    required this.speech,
    required this.prompt,
  });

  static const unsupported = CallSetupStatus(
    supported: false,
    enabled: false,
    permissions: {},
    speech: 'unavailable',
    prompt: 'unavailable',
  );

  final bool supported;
  final bool enabled;
  final Map<String, bool> permissions;

  /// available, downloadable, downloading, unavailable, unknown,
  /// needs_update(휴대폰 AI 앱 Android AICore를 업데이트해야 함),
  /// preparing(AICore가 구글에서 기능 설정을 받는 중. 몇 분~몇 시간 뒤 풀림)
  final String speech;
  final String prompt;

  bool get allGranted =>
      permissions.isNotEmpty && permissions.values.every((v) => v);
  bool get aiReady => speech == 'available' && prompt == 'available';
  bool get aiPreparing => speech == 'preparing' || prompt == 'preparing';
  bool get aiNeedsUpdate =>
      speech == 'needs_update' || prompt == 'needs_update';
  bool get aiUnavailable =>
      !aiNeedsUpdate &&
      !aiPreparing &&
      (speech == 'unavailable' || prompt == 'unavailable');

  factory CallSetupStatus.fromMap(Map<Object?, Object?> m) => CallSetupStatus(
    supported: true,
    enabled: m['enabled'] == true,
    permissions: {
      for (final e in ((m['permissions'] as Map?) ?? const {}).entries)
        '${e.key}': e.value == true,
    },
    speech: m['speech'] as String? ?? 'unknown',
    prompt: m['prompt'] as String? ?? 'unknown',
  );
}
