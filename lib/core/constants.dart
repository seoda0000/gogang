/// 앱 전역 상수.
abstract final class AppConstants {
  static const appName = '고갱';

  /// 활동기록 내용 최대 글자 수.
  static const activityContentMaxLength = 1000;

  /// 사용 인원(최대 2명, 1차는 1명 기준).
  static const maxUsers = 2;

  /// 이 너비 이상이면 PC 웹 3단 화면을 쓴다.
  static const wideBreakpoint = 1000.0;
}
