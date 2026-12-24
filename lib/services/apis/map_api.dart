import 'package:http/http.dart' as http;
import 'package:romrom_fe/models/app_urls.dart';
import 'package:romrom_fe/services/api_client.dart';
import 'package:romrom_fe/services/token_manager.dart';

/// 지도 API (서버가 네이버 지도 REST 를 대신 호출, 로그인 필요)
class MapApi {
  /// `GET /api/map/reverse-geocode` : 좌표 > 네이버 역지오코딩 응답 JSON
  Future<http.Response> reverseGeocode({
    required double latitude,
    required double longitude,
    required Duration timeout,
  }) {
    return ApiClient.sendHttpRequest(
      url: '${AppUrls.baseUrl}/api/map/reverse-geocode?latitude=$latitude&longitude=$longitude',
      method: 'GET',
      onSuccess: (_) {},
      timeout: timeout,
    );
  }

  /// `GET /api/map/static` 이미지 주소
  String staticMapUrl({required double latitude, required double longitude}) =>
      '${AppUrls.baseUrl}/api/map/static?latitude=$latitude&longitude=$longitude';

  /// 이미지 요청 헤더 (토큰 없음·재발급 실패 > null), 401 뒤에는 재발급한 토큰 사용
  Future<Map<String, String>?> imageRequestHeaders({bool shouldReissueToken = false}) async {
    final accessToken = shouldReissueToken
        ? await ApiClient.reissueAccessTokenAfterUnauthorized()
        : await TokenManager().getAccessToken();
    return accessToken == null ? null : {'Authorization': 'Bearer $accessToken'};
  }
}
