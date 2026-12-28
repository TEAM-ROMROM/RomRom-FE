import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:romrom_fe/enums/snack_bar_type.dart';
import 'package:romrom_fe/providers/member_profile_provider.dart';
import 'package:romrom_fe/services/location_service.dart';
import 'package:romrom_fe/widgets/common/common_snack_bar.dart';

/// 지도 시작 위치용 인증 동네 좌표 (위치 권한을 묻지 않음), 없거나 조회 실패면 null
Future<NLatLng?> readNeighborhoodPosition(WidgetRef ref) async {
  try {
    final location = (await ref.read(memberProfileProvider.notifier).fetchCachedOrReload()).location;
    final latitude = location?.latitude;
    final longitude = location?.longitude;
    return latitude == null || longitude == null ? null : NLatLng(latitude, longitude);
  } catch (error) {
    debugPrint('[location screen] neighborhood lookup failed : ${error.runtimeType}');
    return null;
  }
}

/// 지도 '현재 위치' 버튼 공통: 권한 요청 > 좌표 조회 > 못 얻으면 안내 후 null
Future<Position?> requestCurrentPositionWithGuide(BuildContext context, LocationService locationService) async {
  final hasPermission = await locationService.requestPermission();
  final position = hasPermission ? await locationService.getCurrentPosition() : null;
  if (position == null && context.mounted) {
    CommonSnackBar.show(
      context: context,
      message: hasPermission ? '현재 위치를 찾지 못했어요. 잠시 후 다시 시도해 주세요.' : '설정에서 위치 권한을 허용해 주세요.',
      type: SnackBarType.error,
    );
  }
  return position;
}
