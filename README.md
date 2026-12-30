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
   flutter run -d chrome      # PC 웹(넓은 창이면 3단 화면)
   flutter run                # 연결된 Android 기기/에뮬레이터
   ```

## Firebase

- 프로젝트: `gogang-dd927`, 웹 주소: https://gogang-nim.web.app
- 로그인: Google 계정. **허용 계정 목록은 저장소에 두지 않고** Firestore `access` 컬렉션에 둔다
  (문서 id = 이메일). 계정 추가·삭제는 Firebase 콘솔 → Firestore → `access`에서 한다.
- 보안 규칙: `firestore.rules` (허용 계정만 읽기·쓰기). 바꾼 뒤 `firebase deploy --only firestore:rules`.
- 오프라인: Android는 기본, 웹은 IndexedDB에 저장해서 인터넷이 끊겨도 보이고 나중에 올라간다.
- 백업: 앱 "우리 회사" → "백업 파일 내려받기"(JSON 한 파일), "백업 파일로 되돌리기".
- 개발 중 Firebase 없이 띄우기: `flutter run -d chrome --dart-define=GOGANG_LOCAL=true` (이 기기에만 저장).

## 자동 배포 (GitHub Actions)

master에 올리면:

- `deploy-web.yml`: 웹을 빌드해 https://gogang-nim.web.app 에 배포
- `android-apk.yml`: 서명된 APK를 빌드해 GitHub **Releases**에 올림(휴대폰에서 받아 설치)

필요한 GitHub Secrets (Settings → Secrets and variables → Actions). **저장소에는 절대 커밋하지 않는다.**

| 이름 | 내용 |
| --- | --- |
| `FIREBASE_SERVICE_ACCOUNT` | 배포용 서비스 계정 키(JSON 전체) |
| `ANDROID_KEYSTORE_BASE64` | 릴리스 서명 키(.jks)를 base64로 |
| `ANDROID_KEYSTORE_PASSWORD` | 서명 키 비밀번호 |
| `GOOGLE_SERVICES_JSON` | `android/app/google-services.json` 내용 |

서명 키를 잃어버리면 같은 앱으로 업데이트할 수 없으니 안전한 곳에 따로 보관한다.
로컬에서 릴리스 빌드할 때는 `android/key.properties`(커밋 금지)에 `storeFile`, `storePassword`를 적는다.

## 폴더 구조

```
lib/
  main.dart              Firebase 초기화 후 앱 실행
  app.dart               MaterialApp, 테마, 한국어 로케일
  firebase_options.dart  flutterfire configure가 만든 파일(공개돼도 되는 값)
  core/                  라우터, 테마(색·글꼴), 상수, 날짜 형식
  data/                  모델, 저장소(Firestore / 이 기기)
  export/                고객목록 엑셀, 활동 보고서 PDF, 백업 파일
  widgets/               공통 위젯(로고, ⋮ 메뉴, 칩, 버튼, 아이콘)
  calls/                 통화 자동 기록(요약 규칙, 안드로이드 통로, 설정 화면)
  features/
    home/                홈
    clients/             고객사 목록·추가
    projects/            고객사(프로젝트 목록)·프로젝트 추가
    activities/          활동기록 타임라인·기록 작성
    calendar/            전체 달력
    company/             우리 회사·백업
    auth/                Google 로그인
    web/                 PC 3단 화면·PC 달력(너비 1000px 이상)

android/app/src/main/kotlin/com/gogang/gogang/
  MainActivity.kt        통화 자동 기록 통로(gogang/calls)
  CallStateReceiver.kt   통화가 끝나면 고객 통화인지 보고 알림
  CallStore.kt           통화 기록 훑기, 고객 번호 맞추기, 정리할 통화 목록
  CallAi.kt              휴대폰 안 AI(ML Kit GenAI): 녹음 받아쓰기, 요약
```

## 통화 자동 기록 (안드로이드)

고객 담당자 번호와 30초 이상 통화하면, 고갱을 열 때 삼성 전화 앱의 통화 녹음(`Recordings/Call`)을
휴대폰 안 AI(Gemini Nano, ML Kit GenAI)로 받아쓰고 요약해 "전화" 기록으로 바로 등록한다.
녹음은 휴대폰 밖으로 나가지 않는다. 휴대폰 AI는 앱이 화면에 있을 때만 쓸 수 있어서 정리는 고갱을 열 때 한다.
켜기: 우리 회사 → 통화 자동 기록 설정. 요약은 Gemini Nano를 지원하는 기기(갤럭시 S26 등)에서만 되고,
나머지 기기는 받아쓰기만 또는 날짜·상대만 남긴다. 나중에 서버 AI로 바꾸려면 `CallBridge.generate`만 바꾸면 된다.

화면 흐름: 홈 → 고객사 목록 → 고객사(프로젝트 목록) → 활동기록. 디자인: 디자인 캔버스 참고.

## 확인 명령

```
dart format lib test
flutter analyze
flutter test
```

## 저작권 표시

- 홈 화면의 글 쓰는 손 애니메이션: Google [Noto Emoji Animation](https://googlefonts.github.io/noto-emoji-animation/), CC BY 4.0
