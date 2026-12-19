import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/firebase_status.dart';
import 'models.dart';
import 'repository.dart';

/// main.dart에서 실제 저장소로 바꿔 넣는다.
final repositoryProvider = Provider<Repository>((ref) => MemoryRepository());

final appDataProvider = StreamProvider<AppData>((ref) {
  // 로그아웃했다가 다시 로그인하면 Firestore 구독을 새로 연다.
  // (로그아웃 순간 권한이 끊겨 예전 구독은 오류로 끝나 있다.)
  ref.watch(authUserProvider.select((a) => a.value?.uid));
  return ref.watch(repositoryProvider).watch();
});

/// 지금 데이터. 불러오는 중이면 빈 데이터.
final dataProvider = Provider<AppData>(
  (ref) => ref.watch(appDataProvider).value ?? AppData.empty,
);

/// Firebase 로그인 상태. Firebase가 없으면 항상 null.
final authUserProvider = StreamProvider<User?>((ref) {
  if (!ref.watch(firebaseReadyProvider)) return Stream.value(null);
  return FirebaseAuth.instance.authStateChanges();
});

/// 로그인한 계정이 허용 목록(Firestore access/{이메일})에 있는지.
/// 목록은 저장소가 아니라 Firestore에만 있다.
final accessAllowedProvider = FutureProvider<bool>((ref) async {
  final user = ref.watch(authUserProvider).value;
  final email = user?.email;
  if (email == null) return false;
  try {
    final doc = await FirebaseFirestore.instance
        .collection('access')
        .doc(email.toLowerCase())
        .get();
    return doc.exists;
  } on FirebaseException catch (e) {
    // 규칙이 막았을 때만 허용 안 됨. 인터넷이 끊겨 확인을 못 한 경우에는
    // 로그아웃시키지 않는다. 데이터는 Firestore 규칙이 따로 지킨다.
    return e.code != 'permission-denied';
  }
});
