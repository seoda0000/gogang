import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gogang/features/auth/google_login.dart';
import 'package:gogang/features/auth/login_screen.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('막힌 계정이면 다른 계정으로 다시 로그인할 수 있다', (tester) async {
    var tries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          denied: 'other@example.com',
          signIn: () async {
            tries++;
            if (tries == 1) return false; // 창을 닫음
            throw FirebaseAuthException(code: 'unknown');
          },
        ),
      ),
    );
    expect(find.textContaining('other@example.com'), findsOneWidget);

    // 창을 닫으면 안내와 버튼이 그대로 남는다.
    await tester.tap(find.text('다른 계정으로 로그인'));
    await tester.pumpAndSettle();
    expect(find.textContaining('other@example.com'), findsOneWidget);

    // 새 오류는 예전 안내에 가려지지 않고, 버튼은 다시 누를 수 있다.
    await tester.tap(find.text('다른 계정으로 로그인'));
    await tester.pumpAndSettle();
    expect(find.textContaining('unknown'), findsOneWidget);
    expect(find.textContaining('other@example.com'), findsNothing);
    await tester.tap(find.text('Google 계정으로 로그인'));
    await tester.pumpAndSettle();
    expect(tries, 3);
  });

  test('창을 닫은 것과 Google 쪽 오류를 구분한다', () {
    GoogleSignInException e(String d) => GoogleSignInException(
      code: GoogleSignInExceptionCode.canceled,
      description: d,
    );
    expect(isUserCancel(e('activity is cancelled by the user.')), isTrue);
    expect(isUserCancel(e('[16] Account reauth failed.')), isFalse);
  });
}
