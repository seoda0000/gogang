import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/firebase_status.dart';
import 'models.dart';
import 'repository.dart';

/// main.dart에서 실제 저장소로 바꿔 넣는다.
final repositoryProvider = Provider<Repository>((ref) => MemoryRepository());

final appDataProvider = StreamProvider<AppData>(
  (ref) => ref.watch(repositoryProvider).watch(),
);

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
  } on FirebaseException {
    return false;
  }
});
