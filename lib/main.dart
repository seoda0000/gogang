import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/theme.dart';
import 'core/firebase_status.dart';
import 'data/providers.dart';
import 'data/repository.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Repository repo;
  var firebaseReady = false;
  // --dart-define=GOGANG_LOCAL=true 로 실행하면 Firebase 없이 이 기기에만 저장한다(개발용).
  if (const bool.fromEnvironment('GOGANG_LOCAL')) {
    repo = await LocalRepository.open();
  } else {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e) {
      // 실제 앱에서 몰래 이 기기에만 저장하면 나중에 기록이 사라진 것처럼 보이므로
      // 조용히 넘어가지 않고 알린다.
      debugPrint('Firebase 연결 실패: $e');
      runApp(const _StartError());
      return;
    }
    final db = FirebaseFirestore.instance;
    // 인터넷이 끊기거나 서버에 문제가 있어도 이 기기에 남아 있게 한다.
    // Android는 기본으로 켜져 있고, 웹은 IndexedDB 저장을 켠다.
    try {
      db.settings = Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
        webPersistentTabManager: kIsWeb
            ? WebPersistentMultipleTabManager()
            : null,
      );
    } catch (e) {
      debugPrint('기기 저장 켜기 실패(서버에는 그대로 저장됨): $e');
    }
    repo = FirestoreRepository(db);
    firebaseReady = true;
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

class _StartError extends StatelessWidget {
  const _StartError();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: Scaffold(
      backgroundColor: C.bg,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            '서버에 연결하지 못했어요.\n잠시 뒤 앱을 다시 열어 주세요.',
            textAlign: TextAlign.center,
            style: t(19, height: 1.6),
          ),
        ),
      ),
    ),
  );
}
