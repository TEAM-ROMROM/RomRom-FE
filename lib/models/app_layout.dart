/// 앱 전역 배치 토큰: 모서리·크기·하단 여백 (공용 디자인 기준 값, iPad 확대 방지 고정 px)
class AppLayout {
  AppLayout._();

  // 바텀시트 위 모서리
  static const double sheetRadius = 32;

  // 팝업·판 모서리
  static const double cardRadius = 20;

  // 주 버튼·알약 모서리
  static const double pillRadius = 999;

  // 주 버튼 높이
  static const double mainButtonHeight = 52;

  // 하단 주 버튼과 안전 영역 사이 간격
  static const double bottomActionGap = 16;
}
