// 자리표시자 파일입니다.
//
// Firebase 프로젝트를 만든 뒤 저장소 루트에서 아래 명령을 실행하면
// 이 파일이 실제 설정으로 덮어써집니다.
//
//   dart pub global activate flutterfire_cli
//   flutterfire configure --platforms=android,web
//
// 그 전에는 currentPlatform이 예외를 던지고, main.dart는 Firebase 없이 앱을 띄웁니다.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    throw UnsupportedError(
      'Firebase가 아직 설정되지 않았습니다. `flutterfire configure`를 실행하세요.',
    );
  }
}
