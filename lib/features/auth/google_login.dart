import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Google 계정을 골라 Firebase에 로그인한다. 누를 때마다 계정 선택 창이 뜬다.
/// 사용자가 창을 닫으면 false.
Future<bool> signInWithGoogle() async {
  final provider = GoogleAuthProvider()
    ..setCustomParameters({'prompt': 'select_account'});
  try {
    if (kIsWeb) {
      await FirebaseAuth.instance.signInWithPopup(provider);
      return true;
    }
    final String? idToken;
    try {
      idToken = await _pickAccount();
    } on GoogleSignInException catch (e) {
      if (isUserCancel(e)) return false;
      // 휴대폰의 계정 선택 창을 쓸 수 없을 때만 브라우저로 로그인한다.
      debugPrint('계정 선택 창 실패, 브라우저로 로그인: $e');
      await FirebaseAuth.instance.signInWithProvider(provider);
      return true;
    }
    await FirebaseAuth.instance.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
    return true;
  } on FirebaseAuthException catch (e) {
    if (const {
      'popup-closed-by-user',
      'cancelled-popup-request',
      'web-context-canceled',
    }.contains(e.code)) {
      return false;
    }
    rethrow;
  }
}

/// Firebase 웹 클라이언트 ID. 비밀값이 아니다(로그인 주소에 그대로 보이는 값).
const _serverClientId =
    '51332794657-05bi19g6ddpgqvl5iamb2j3ca2jqphmj.apps.googleusercontent.com';

Future<void>? _init;

Future<String?> _pickAccount() async {
  final google = GoogleSignIn.instance;
  await (_init ??= google.initialize(serverClientId: _serverClientId));
  try {
    // 지난번에 고른 계정을 잊게 해서 항상 다시 고를 수 있게 한다.
    await google.signOut();
  } catch (e) {
    debugPrint('이전 계정 지우기 실패(로그인은 계속): $e');
  }
  return (await google.authenticate()).authentication.idToken;
}

/// 사용자가 창을 닫은 것인지. Google은 앱 설정 문제나 재인증 실패도
/// "[16] …"을 붙여 취소로 알려 주므로, 그때는 취소로 보지 않는다.
bool isUserCancel(GoogleSignInException e) =>
    e.code == GoogleSignInExceptionCode.canceled &&
    !(e.description ?? '').contains('[16]');

/// 로그인 실패를 사용자에게 보여 줄 문장으로.
String loginErrorText(Object error) {
  final code = error is FirebaseAuthException ? error.code : null;
  return switch (code) {
    'network-request-failed' => '인터넷 연결을 확인한 뒤\n다시 눌러 주세요.',
    'user-disabled' => '사용이 중지된 계정이에요.\n다른 계정으로 로그인해 주세요.',
    'popup-blocked' => '브라우저가 로그인 창을 막았어요.\n팝업을 허용한 뒤 다시 눌러 주세요.',
    _ =>
      '로그인하지 못했어요.\n다시 눌러 계정을 골라 주세요.'
          '${code == null ? '' : '\n(오류: $code)'}',
  };
}
