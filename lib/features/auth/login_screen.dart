import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'google_login.dart';

/// Google 계정으로 로그인. 허용된 계정만 들어온다.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.denied, this.signIn = signInWithGoogle});

  /// 허용되지 않은 계정으로 들어왔을 때 그 이메일.
  final String? denied;

  /// 계정을 골라 로그인하는 동작. 테스트에서만 바꾼다.
  final Future<bool> Function() signIn;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;
  String? _error;

  /// 막힌 계정 안내. 새 오류가 나면 그 오류를 대신 보여 준다.
  late String? _denied = widget.denied;

  @override
  void didUpdateWidget(LoginScreen old) {
    super.didUpdateWidget(old);
    if (widget.denied != old.denied) _denied = widget.denied;
  }

  Future<void> _signIn() async {
    setState(() => (_busy = true, _error = null));
    try {
      await widget.signIn();
    } catch (e) {
      debugPrint('로그인 실패: $e');
      if (mounted) {
        setState(() => (_error = loginErrorText(e), _denied = null));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final denied = _denied;
    final msg = denied != null
        ? '$denied 계정은 쓸 수 없어요.\n아래 버튼을 눌러 허용된 계정을 골라 주세요.'
        : _error;
    return MobilePage(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const Center(child: GogangLogo(size: 56)),
          const SizedBox(height: 12),
          Text(
            '고객 활동기록',
            textAlign: TextAlign.center,
            style: t(20, color: C.ink2),
          ),
          const Spacer(),
          if (msg != null) ...[
            Text(
              msg,
              textAlign: TextAlign.center,
              style: t(17, color: C.navy, height: 1.5),
            ),
            const SizedBox(height: 16),
          ],
          PrimaryButton(
            label: _busy
                ? '로그인하는 중…'
                : denied != null
                ? '다른 계정으로 로그인'
                : 'Google 계정으로 로그인',
            onPressed: _busy ? null : _signIn,
          ),
          const SizedBox(height: 16),
          Text(
            '허용된 계정만 쓸 수 있어요',
            textAlign: TextAlign.center,
            style: t(15, color: C.muted),
          ),
        ],
      ),
    );
  }
}
