import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/providers.dart';
import 'call_logger.dart';

/// 앱 전체를 감싸서, 고갱이 열리거나 다시 화면에 나올 때 쌓인 통화를 정리한다.
/// 정리하는 동안 화면 아래에 띠를 보여 주고, 끝나면 알림 문구를 띄운다.
class CallLogHost extends ConsumerStatefulWidget {
  const CallLogHost({
    super.key,
    required this.messengerKey,
    required this.child,
  });

  final GlobalKey<ScaffoldMessengerState> messengerKey;
  final Widget child;

  @override
  ConsumerState<CallLogHost> createState() => _CallLogHostState();
}

class _CallLogHostState extends ConsumerState<CallLogHost> {
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _run);
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  void _run() {
    // 데이터를 다 불러온 뒤에만(고객사·프로젝트를 알아야 넣을 곳을 정한다).
    if (!ref.read(appDataProvider).hasValue) return;
    ref.read(callLoggerProvider.notifier).run();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appDataProvider, (prev, next) {
      final data = next.value;
      if (data == null) return;
      final logger = ref.read(callLoggerProvider.notifier);
      logger.syncContacts(data);
      if (prev?.hasValue != true) logger.run(); // 처음 불러왔을 때
    });
    ref.listen(callLoggerProvider.select((s) => s.notice), (_, notice) {
      if (notice == null) return;
      widget.messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(notice, style: t(17, color: Colors.white)),
            duration: const Duration(seconds: 6),
          ),
        );
      ref.read(callLoggerProvider.notifier).clearNotice();
    });
    final progress = ref.watch(callLoggerProvider.select((s) => s.progress));

    return Stack(
      children: [
        widget.child,
        if (progress != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              child: Material(
                color: C.navy,
                elevation: 6,
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          progress,
                          style: t(16, color: Colors.white, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
