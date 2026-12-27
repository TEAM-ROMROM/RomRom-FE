import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:romrom_fe/models/apis/responses/naver_address_response.dart';
import 'package:romrom_fe/models/location_address.dart';
import 'package:romrom_fe/services/address_lookup_cache.dart';
import 'package:romrom_fe/services/apis/map_api.dart';
import 'package:romrom_fe/services/verification_position_finder.dart';

/// 지도 이미지 요청 값 (주소, 인증 헤더)
typedef StaticMapImageRequest = ({String url, Map<String, String> headers});

class LocationService {
  static final LocationService _instance = LocationService._internal();

  factory LocationService() => _instance;

  LocationService._internal();

  // 위치 권한 거부·조회 실패 시 지도 기본 위치 (서울시청)
  static const NLatLng fallbackPosition = NLatLng(37.5665, 126.9780);

  // 좌표 대기 상한: 기기가 좌표를 주지 않으면 화면이 계속 로딩돼, 넘기면 대체 위치로 전환
  static const Duration currentPositionTimeout = Duration(seconds: 10);

  // 역지오코딩 응답 대기 상한 (5초)
  static const Duration reverseGeocodeTimeout = Duration(seconds: 5);

  late final AddressLookupCache _addressLookupCache = AddressLookupCache(fetchAddress: _fetchAddressFromNaver);

  /// 위치 권한 요청
  Future<bool> requestPermission() async {
    // geolocator API 사용: permission_handler와 충돌 방지
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    return permission == LocationPermission.always || permission == LocationPermission.whileInUse;
  }

  /// 현재 위치 권한 상태 확인 (시스템 팝업 없이)
  Future<bool> checkPermissionStatus() async {
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.always || permission == LocationPermission.whileInUse;
  }

  /// 현재 위치 좌표 가져오기
  Future<Position?> getCurrentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        // 지도 시작점 고르기용이라 중간 정확도 (동네 인증은 별도 조회, #1027)
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: currentPositionTimeout),
      );
    } catch (e) {
      log('Error getting location: $e');
      return _getRecentPosition();
    }
  }

  /// 새 좌표 실패(실내 등) > OS 최근 위치 (인증과 같은 나이 상한, 없으면 null)
  Future<Position?> _getRecentPosition() async {
    try {
      final position = await Geolocator.getLastKnownPosition();
      if (position == null) return null;
      final age = DateTime.now().difference(position.timestamp);
      return age <= VerificationPositionFinder.maximumLastKnownAge ? position : null;
    } catch (e) {
      log('Error getting last known location: $e');
      return null;
    }
  }

  /// 좌표로 주소 정보 가져오기 (캐시·진행 중 요청 공유 경유, 실패 시 null)
  Future<LocationAddress?> getAddressFromCoordinates(NLatLng position) {
    return _addressLookupCache.lookup(position.latitude, position.longitude);
  }

  /// 좌표 > 주소, 조회 실패는 예외 (null: 주소 없음)
  Future<LocationAddress?> getAddressOrThrow(NLatLng position) {
    return _addressLookupCache.lookupOrThrow(position.latitude, position.longitude);
  }

  /// 역지오코딩 1회 호출(서버 경유): 좌표 > 주소 (결과 없음 > null, 실패 예외는 캐시가 null 처리)
  Future<LocationAddress?> _fetchAddressFromNaver(double latitude, double longitude) async {
    // 타임아웃 시 TimeoutException > 캐시가 null 처리 (진행 중 요청 영구 고착 방지)
    final response = await MapApi().reverseGeocode(
      latitude: latitude,
      longitude: longitude,
      timeout: reverseGeocodeTimeout,
    );

    final NaverAddressResponse addressData = NaverAddressResponse.fromJson(json.decode(response.body));
    if (addressData.results.isEmpty) return null;

    final region = addressData.results[0].region;
    return LocationAddress(
      siDo: region.area1.name,
      siGunGu: region.area2.name,
      eupMyoenDong: region.area3.name,
      ri: region.area4.name.isNotEmpty ? region.area4.name : null,
      latitude: latitude,
      longitude: longitude,
    );
  }

  /// 정적 지도 이미지 요청: 좌표 > 서버 주소 + 로그인 토큰 헤더 (토큰 없음 > null)
  Future<StaticMapImageRequest?> getStaticMapImageRequest(NLatLng position, {bool shouldReissueToken = false}) async {
    final headers = await MapApi().imageRequestHeaders(shouldReissueToken: shouldReissueToken);
    if (headers == null) return null;

    return (url: MapApi().staticMapUrl(latitude: position.latitude, longitude: position.longitude), headers: headers);
  }

  /// Position 객체를 NLatLng로 변환
  NLatLng positionToLatLng(Position position) {
    return NLatLng(position.latitude, position.longitude);
  }
}
