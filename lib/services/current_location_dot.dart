// 지도 현재 위치 점: 받은 좌표 1개만 표시 (위치 추적 없음, #1027), 지도가 닫힌 뒤 호출은 무시 (#1055)
import 'package:flutter/foundation.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';

/// 현재 위치 점 표시 (지도 카메라는 움직이지 않음)
void showCurrentLocationDot(NaverMapController controller, NLatLng position) {
  try {
    controller.getLocationOverlay()
      ..setIcon(NLocationOverlay.defaultIcon)
      ..setPosition(position)
      ..setIsVisible(true);
  } on StateError catch (error) {
    debugPrint('[map location] map already closed : $error');
  }
}
