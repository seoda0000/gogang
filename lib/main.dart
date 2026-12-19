import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/firebase_status.dart';
import 'data/providers.dart';
import 'data/repository.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Repository repo;
  var firebaseReady = false;
  try {
    // --dart-define=GOGANG_LOCAL=true 로 실행하면 Firebase 없이 이 기기에만 저장한다(개발용).
    if (const bool.fromEnvironment('GOGANG_LOCAL')) {
      throw StateError('로컬 모드');
    }
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final db = FirebaseFirestore.instance;
    // 인터넷이 끊기거나 서버에 문제가 있어도 이 기기에 남아 있게 한다.
    // Android는 기본으로 켜져 있고, 웹은 IndexedDB 저장을 켠다.
    db.settings = Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      webPersistentTabManager: kIsWeb
          ? WebPersistentMultipleTabManager()
          : null,
    );
    repo = FirestoreRepository(db);
    firebaseReady = true;
  } catch (e) {
    // Firebase 설정 전에는 이 기기에만 저장한다.
    debugPrint('Firebase 미설정: $e');
    repo = await LocalRepository.open();
  }

  runApp(
    ProviderScope(
      overrides: [
        firebaseReadyProvider.overrideWithValue(firebaseReady),
        repositoryProvider.overrideWithValue(repo),
      ],
      child: const GogangApp(),
    ),
  );
}
