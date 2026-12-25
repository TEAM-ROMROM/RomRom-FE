import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:romrom_fe/enums/snack_bar_type.dart';
import 'package:romrom_fe/services/location_service.dart';
import 'package:romrom_fe/widgets/common/common_snack_bar.dart';

/// 지도 '현재 위치' 버튼 공통: 권한 요청 > 좌표 조회 > 못 얻으면 안내 후 null
Future<Position?> requestCurrentPositionWithGuide(BuildContext context, LocationService locationService) async {
  final hasPermission = await locationService.requestPermission();
  final position = hasPermission ? await locationService.getCurrentPosition() : null;
  if (position == null && context.mounted) {
    CommonSnackBar.show(
      context: context,
      message: hasPermission ? '현재 위치를 찾지 못했어요. 잠시 후 다시 시도해 주세요.' : '현재 위치를 쓰려면 설정에서 위치 권한을 허용해 주세요.',
      type: SnackBarType.error,
    );
  }
  return position;
}
