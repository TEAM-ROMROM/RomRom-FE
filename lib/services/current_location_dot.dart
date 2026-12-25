// 지도 현재 위치 점: 위치 추적을 켜는 한 곳, 위치를 못 받아도 예외가 밖으로 나가지 않음 (#1055)
import 'package:flutter/foundation.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:romrom_fe/services/location_service.dart';

/// 현재 위치 점 켜기 (지도 카메라는 움직이지 않음)
/// 권한이 이미 있을 때만 (지도 SDK가 안내 없이 권한 창을 띄우지 않도록)
Future<void> showCurrentLocationDot(NaverMapController controller) async {
  if (!await LocationService().checkPermissionStatus()) return;
  try {
    _startTracking(controller);
  } on StateError catch (error) {
    debugPrint('[map location] map already closed : $error');
  }
}

void _startTracking(NaverMapController controller) {
  // 추적기는 지도마다 1개 (교체하면 이전 구독이 남음)
  if (controller.myLocationTracker is! SafeLocationTracker) {
    controller.setMyLocationTracker(
      SafeLocationTracker(onStartFailed: () => controller.setLocationTrackingMode(NLocationTrackingMode.none)),
    );
  }
  controller.setLocationTrackingMode(NLocationTrackingMode.noFollow);
}

/// 지도 SDK 기본 추적기 + 실패 처리: 위치 꺼짐·좌표 없음·권한 거절 > 점 없이 계속, 다음 요청에서 다시 시도
class SafeLocationTracker extends NDefaultMyLocationTracker {
  final VoidCallback onStartFailed;

  SafeLocationTracker({required this.onStartFailed});

  @override
  Future<NLatLng?> startLocationService() async {
    try {
      final position = await super.startLocationService();
      if (position != null) return position;
    } catch (error) {
      debugPrint('[map location] tracking start failed : $error');
    }
    _resetTracking();
    return null;
  }

  /// 추적 상태 되돌리기 (응답 전에 지도가 닫혔으면 무시)
  void _resetTracking() {
    try {
      onStartFailed();
    } on StateError catch (error) {
      debugPrint('[map location] map already closed : $error');
    }
  }

  /// 추적 중 위치가 끊김 > 마지막 점 유지
  @override
  Stream<NLatLng> get locationStream =>
      super.locationStream.handleError((Object error) => debugPrint('[map location] stream failed : $error'));
}
