import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../widgets/common.dart';
import 'call_bridge.dart';
import 'call_logger.dart';

/// 통화 자동 기록 켜기와 준비(권한, 휴대폰 AI).
class CallSettingsScreen extends ConsumerStatefulWidget {
  const CallSettingsScreen({super.key});

  @override
  ConsumerState<CallSettingsScreen> createState() => _CallSettingsScreenState();
}

class _CallSettingsScreenState extends ConsumerState<CallSettingsScreen> {
  CallSetupStatus? _st;
  bool _askedOnce = false;
  late final AppLifecycleListener _life;
  Timer? _poll;

  CallBridge get _bridge => ref.read(callBridgeProvider);

  @override
  void initState() {
    super.initState();
    // 권한 창·휴대폰 설정에서 돌아오면 다시 확인한다.
    _life = AppLifecycleListener(onResume: _refresh);
    _refresh();
  }

  @override
  void dispose() {
    _life.dispose();
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final st = await _bridge.status();
    if (!mounted) return;
    setState(() => _st = st);
    // AI를 내려받는 동안에는 몇 초마다 다시 본다.
    final downloading =
        st.speech == 'downloading' || st.prompt == 'downloading';
    _poll?.cancel();
    if (downloading) {
      _poll = Timer(const Duration(seconds: 5), _refresh);
    } else if (st.aiPreparing) {
      _poll = Timer(const Duration(seconds: 30), _refresh);
    }
  }

  Future<void> _toggle(bool on) async {
    await _bridge.setEnabled(on);
    if (on && !(_st?.allGranted ?? false)) await _askPermissions();
    await _refresh();
    if (on) unawaited(ref.read(callLoggerProvider.notifier).run());
  }

  Future<void> _askPermissions() async {
    await _bridge.requestPermissions();
    _askedOnce = true;
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final st = _st;
    return MobilePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ScreenHeader(title: '통화 자동 기록'),
          const SizedBox(height: 16),
          Expanded(
            child: st == null
                ? const SizedBox()
                : !st.supported
                ? Text('휴대폰 앱에서만 쓸 수 있어요.', style: t(17, color: C.ink2))
                : ListView(
                    children: [
                      Text(
                        '고객 담당자와 통화가 끝나면, 고갱을 열 때 통화 녹음을 휴대폰 안에서 '
                        '요약해 "전화" 기록으로 남겨요. 녹음은 휴대폰 밖으로 나가지 않아요.',
                        style: t(17, color: C.ink2, height: 1.55),
                      ),
                      const SizedBox(height: 16),
                      TapCard(
                        onTap: () => _toggle(!st.enabled),
                        padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                st.enabled ? '켜져 있어요' : '꺼져 있어요',
                                style: t(19, weight: FontWeight.w700),
                              ),
                            ),
                            Switch(
                              value: st.enabled,
                              activeThumbColor: Colors.white,
                              activeTrackColor: C.navy,
                              onChanged: _toggle,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      _Step(
                        n: 1,
                        title: '전화 앱에서 자동 녹음 켜기',
                        done: null,
                        child: Text(
                          '전화 앱 → 오른쪽 위 점 세 개 → 설정 → 통화 녹음 → '
                          '통화 자동 녹음 → "모든 통화"',
                          style: t(17, color: C.ink2, height: 1.5),
                        ),
                      ),
                      _Step(
                        n: 2,
                        title: '고갱 권한 허용하기',
                        done: st.allGranted,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final e in _permissionNames.entries)
                              _Check(
                                label: e.value,
                                ok: st.permissions[e.key] ?? false,
                              ),
                            if (!st.allGranted) ...[
                              const SizedBox(height: 10),
                              PrimaryButton(
                                label: _askedOnce ? '휴대폰 설정에서 허용하기' : '허용하기',
                                height: 52,
                                fontSize: 18,
                                onPressed: _askedOnce
                                    ? _bridge.openAppSettings
                                    : _askPermissions,
                              ),
                            ],
                          ],
                        ),
                      ),
                      _Step(
                        n: 3,
                        title: '휴대폰 AI 준비하기',
                        done: st.aiReady,
                        child: _AiStatus(
                          st: st,
                          onPrepare: () async {
                            await _bridge.prepareAi();
                            await _refresh();
                          },
                          onUpdate: _bridge.openAiCoreStore,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '고객사 화면에 전화번호를 넣어 둔 담당자와의 통화만 기록해요. '
                        '30초가 안 되는 통화와 지인 통화는 건너뛰어요.',
                        style: t(15, color: C.muted, height: 1.5),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

const _permissionNames = {
  'phone': '전화 상태 (통화가 끝났는지 알기)',
  'callLog': '통화 기록 (누구와 몇 분 통화했는지)',
  'audio': '음악 및 오디오 (통화 녹음 파일 읽기)',
  'notify': '알림 (기록할 통화가 있다고 알려 주기)',
};

class _Step extends StatelessWidget {
  const _Step({
    required this.n,
    required this.title,
    required this.done,
    required this.child,
  });

  final int n;
  final String title;

  /// null이면 고갱이 확인할 수 없는 단계.
  final bool? done;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: done == true ? C.navy : C.navySoft,
                shape: BoxShape.circle,
              ),
              child: Text(
                done == true ? '✓' : '$n',
                style: t(
                  16,
                  weight: FontWeight.w700,
                  color: done == true ? Colors.white : C.navy,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title, style: t(19, weight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Padding(padding: const EdgeInsets.only(left: 40), child: child),
      ],
    ),
  );
}

class _Check extends StatelessWidget {
  const _Check({required this.label, required this.ok});

  final String label;
  final bool ok;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 28,
          child: Text(
            ok ? '✓' : '·',
            style: t(17, weight: FontWeight.w700, color: ok ? C.navy : C.muted),
          ),
        ),
        Expanded(
          child: Text(
            label,
            style: t(17, color: ok ? C.ink : C.ink2, height: 1.4),
          ),
        ),
      ],
    ),
  );
}

class _AiStatus extends StatelessWidget {
  const _AiStatus({
    required this.st,
    required this.onPrepare,
    required this.onUpdate,
  });

  final CallSetupStatus st;
  final VoidCallback onPrepare;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final String text;
    var canPrepare = false;
    if (st.aiReady) {
      text = '준비됐어요.';
    } else if (st.aiNeedsUpdate) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '휴대폰 AI 앱(Android AICore)을 Play 스토어에서 업데이트해야 해요. '
            '업데이트한 뒤 고갱을 껐다 켜고 이 화면으로 다시 와 주세요.',
            style: t(17, color: C.ink2, height: 1.5),
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            label: 'Play 스토어에서 업데이트',
            height: 52,
            fontSize: 18,
            onPressed: onUpdate,
          ),
        ],
      );
    } else if (st.aiPreparing) {
      text =
          '휴대폰 AI를 준비하는 중이에요. 구글에서 설정을 받고 있어서 몇 분에서 몇 시간 걸릴 수 있어요. '
          '와이파이를 켜 두고 기다려 주세요. 휴대폰을 껐다 켜면 빨라질 수 있어요.';
    } else if (st.aiUnavailable) {
      text =
          '이 휴대폰에서는 휴대폰 AI를 쓸 수 없어요. 통화한 날짜·시간·상대만 기록할게요. '
          '휴대폰 업데이트 뒤에 다시 확인해 보세요.';
    } else if (st.speech == 'downloading' || st.prompt == 'downloading') {
      text = '내려받고 있어요. 와이파이에 연결해 두면 더 빨라요.';
    } else {
      text = '받아쓰기·요약 모델을 휴대폰에 한 번 내려받아야 해요. 와이파이에서 해 주세요.';
      canPrepare = true;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(text, style: t(17, color: C.ink2, height: 1.5)),
        if (canPrepare) ...[
          const SizedBox(height: 10),
          PrimaryButton(
            label: '내려받기',
            height: 52,
            fontSize: 18,
            onPressed: onPrepare,
          ),
        ],
      ],
    );
  }
}
