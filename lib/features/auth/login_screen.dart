import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Google 계정으로 로그인. 허용된 계정만 들어온다.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.denied});

  /// 허용되지 않은 계정으로 들어왔을 때 그 이메일.
  final String? denied;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _signIn() async {
    setState(() => (_busy = true, _error = null));
    try {
      final provider = GoogleAuthProvider()
        ..setCustomParameters({'prompt': 'select_account'});
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        await FirebaseAuth.instance.signInWithProvider(provider);
      }
    } on FirebaseAuthException catch (e) {
      if (e.code != 'popup-closed-by-user' &&
          e.code != 'web-context-canceled') {
        setState(() => _error = '로그인하지 못했어요 (${e.code})');
      }
    } catch (e) {
      setState(() => _error = '로그인하지 못했어요');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.denied != null
        ? '${widget.denied} 계정은 쓸 수 없어요.\n허용된 계정으로 다시 로그인해 주세요.'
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
            label: _busy ? '로그인하는 중…' : 'Google 계정으로 로그인',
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
