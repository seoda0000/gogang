# 고갱

고객사·프로젝트별 활동을 기록하는 앱입니다. Android 앱과 PC 웹이 같은 데이터를 씁니다.

- Flutter 3.50 (Dart 3.14), 대상: Android, Web
- Firebase: Auth, Firestore, Hosting
- 상태 관리: Riverpod / 라우팅: go_router

## 처음 설정 (Windows)

1. [Flutter SDK](https://docs.flutter.dev/get-started/install/windows) 3.50 stable을 설치하고 `flutter doctor`로 Android Studio·Android SDK·Chrome을 확인합니다.
2. 저장소를 받고 패키지를 설치합니다.
   ```
   git clone https://github.com/seoda0000/gogang.git
   cd gogang
   flutter pub get
   ```
3. 실행합니다.
   ```
   flutter run -d chrome      # PC 웹
   flutter run                # 연결된 Android 기기/에뮬레이터
   ```

Firebase를 연결하기 전에도 앱은 뜹니다. 인트로 화면에 "Firebase 미설정 상태입니다"가 보이면 아직 연결 전입니다.

## Firebase 연결

1. [Firebase 콘솔](https://console.firebase.google.com)에서 프로젝트를 만들고 Authentication, Firestore를 켭니다.
2. CLI를 설치하고 로그인합니다.
   ```
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```
3. 저장소 루트에서 실행합니다. `lib/firebase_options.dart`(자리표시자)와 `android/app/google-services.json`이 생성됩니다.
   ```
   flutterfire configure --platforms=android,web
   ```
   `google-services.json`은 `.gitignore`에 들어 있습니다.
4. 웹 배포:
   ```
   flutter build web
   firebase deploy --only hosting,firestore:rules
   ```

## 폴더 구조

```
lib/
  main.dart              Firebase 초기화 후 앱 실행
  app.dart               MaterialApp, 테마, 한국어 로케일
  firebase_options.dart  flutterfire configure가 덮어쓰는 파일
  core/                  라우터, 테마, 상수(활동기록 1,000자 제한 등)
  features/
    intro/               인트로
    clients/             고객사 목록
    projects/            프로젝트 목록
    activities/          활동기록
```

화면 흐름: 인트로 → 고객사 목록 → 프로젝트 목록 → 활동기록. 지금 화면은 자리표시자이며 디자인이 정해지면 채웁니다.

## 확인 명령

```
dart format lib test
flutter analyze
flutter test
```
