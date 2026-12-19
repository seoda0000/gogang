import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gogang/app.dart';

void main() {
  testWidgets('인트로에서 고객사 → 프로젝트 → 활동기록까지 이동한다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: GogangApp()));
    await tester.pumpAndSettle();

    expect(find.text('고갱'), findsOneWidget);

    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(find.text('고객사'), findsOneWidget);

    await tester.tap(find.text('샘플 고객사'));
    await tester.pumpAndSettle();
    expect(find.text('프로젝트'), findsOneWidget);

    await tester.tap(find.text('샘플 프로젝트'));
    await tester.pumpAndSettle();
    expect(find.text('활동기록'), findsOneWidget);
  });
}
