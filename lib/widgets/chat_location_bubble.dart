import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart' show HttpExceptionWithStatus;
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:romrom_fe/models/apis/objects/chat_message.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_theme.dart';
import 'package:romrom_fe/models/location_address.dart';
import 'package:romrom_fe/services/location_service.dart';
import 'package:romrom_fe/widgets/common/cached_image.dart';
import 'package:romrom_fe/widgets/common/loading_indicator.dart';
import 'package:romrom_fe/utils/location_utils.dart';
import 'package:url_launcher/url_launcher.dart';

/// LOCATION 타입 메시지 말풍선
/// - 서버 정적 지도 이미지 (264w × 176h) — CachedImage로 디스크 캐시 + 로그인 토큰 헤더
/// - 주소 텍스트 (lat/lng → 역지오코딩)
/// - "지도에서 보기" 버튼 → 네이버지도 앱 or 웹 폴백
class ChatLocationBubble extends StatefulWidget {
  final ChatMessage message;

  const ChatLocationBubble({super.key, required this.message});

  @override
  State<ChatLocationBubble> createState() => _ChatLocationBubbleState();
}

class _ChatLocationBubbleState extends State<ChatLocationBubble> {
  String _address = '';
  // 지도 이미지 요청 값 (준비 전 null)
  StaticMapImageRequest? _mapImageRequest;
  // 로그인 토큰이 없어 지도를 요청할 수 없음 > 지도 아이콘
  bool _isMapImageUnavailable = false;
  // 401 뒤 토큰 재발급 재요청은 1회만
  bool _hasRetriedMapImage = false;

  @override
  void initState() {
    super.initState();
    // 지도와 주소는 서로 기다리지 않음
    _loadMapImageRequest();
    _fetchAddress();
  }

  Future<void> _loadMapImageRequest({bool shouldReissueToken = false}) async {
    final lat = widget.message.latitude;
    final lng = widget.message.longitude;
    if (lat == null || lng == null) return;

    final mapImageRequest = await LocationService().getStaticMapImageRequest(
      NLatLng(lat, lng),
      shouldReissueToken: shouldReissueToken,
    );
    if (!mounted) return;

    setState(() {
      _mapImageRequest = mapImageRequest;
      _isMapImageUnavailable = mapImageRequest == null;
    });
  }

  // 만료 토큰(401) > 재발급 후 한 번만 다시 요청
  void _onMapImageLoadError(Object error) {
    final isUnauthorized = error is HttpExceptionWithStatus && error.statusCode == 401;
    if (!isUnauthorized || _hasRetriedMapImage || !mounted) return;

    _hasRetriedMapImage = true;
    _loadMapImageRequest(shouldReissueToken: true);
  }

  Future<void> _fetchAddress() async {
    final lat = widget.message.latitude;
    final lng = widget.message.longitude;
    if (lat == null || lng == null) return;

    final LocationAddress? result = await LocationService().getAddressFromCoordinates(NLatLng(lat, lng));
    if (!mounted || result == null) return;

    setState(() => _address = LocationUtils.formatAddress(result));
  }

  Future<void> _openNaverMap() async {
    final lat = widget.message.latitude;
    final lng = widget.message.longitude;
    if (lat == null || lng == null) return;

    final appUri = Uri.parse('nmap://map?lat=$lat&lng=$lng&zoom=15&appname=com.alom.romrom');
    final webUri = Uri.parse('https://map.naver.com/v5/?c=$lng,$lat,15,0,0,0,dh');

    if (await canLaunchUrl(appUri)) {
      await launchUrl(appUri);
    } else {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double bubbleWidth = 264.w;
    // 보관 기간이 지나 좌표를 지운 메시지: 지도·버튼 없이 안내만 (#924)
    if (widget.message.latitude == null || widget.message.longitude == null) {
      return Container(
        width: bubbleWidth,
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(color: AppColors.secondaryBlack1, borderRadius: BorderRadius.circular(10.r)),
        child: Text('보관 기간이 지난 위치예요', style: CustomTextStyles.p3.copyWith(color: AppColors.opacity60White)),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        width: bubbleWidth,
        decoration: BoxDecoration(color: AppColors.secondaryBlack1, borderRadius: BorderRadius.circular(10.r)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 지도 이미지
            SizedBox(width: bubbleWidth, height: 176.h, child: _buildMapImage(bubbleWidth)),
            // 주소 텍스트
            Padding(
              padding: EdgeInsets.only(left: 12.w, top: 9.h, bottom: 1.h),
              child: Text(
                _address.isNotEmpty ? _address : '위치',
                style: CustomTextStyles.p3.copyWith(height: 1.2),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // 지도에서 보기 버튼
            Padding(
              padding: EdgeInsets.all(8.0.w),
              child: GestureDetector(
                onTap: _openNaverMap,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  decoration: BoxDecoration(color: AppColors.secondaryBlack2, borderRadius: BorderRadius.circular(4.r)),
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  alignment: Alignment.center,
                  child: Text(
                    '지도에서 보기',
                    style: CustomTextStyles.p3.copyWith(color: AppColors.textColorWhite, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapImage(double width) {
    final mapImageRequest = _mapImageRequest;
    final mapLoadingWidget = Container(
      color: AppColors.secondaryBlack2,
      // 지도 이미지 로딩 중 스피너
      child: const Center(child: CommonLoadingIndicator()),
    );
    final mapErrorWidget = Container(
      color: AppColors.secondaryBlack2,
      child: const Center(child: Icon(Icons.map_outlined, color: AppColors.opacity50White, size: 32)),
    );
    if (mapImageRequest == null) return _isMapImageUnavailable ? mapErrorWidget : mapLoadingWidget;

    return CachedImage(
      // 재요청 때 새 위젯으로 다시 받음 (캐시 키는 URL 기준)
      key: ValueKey(_hasRetriedMapImage),
      imageUrl: mapImageRequest.url,
      width: width,
      height: 176.h,
      fit: BoxFit.cover,
      httpHeaders: mapImageRequest.headers,
      onLoadError: _onMapImageLoadError,
      placeholder: mapLoadingWidget,
      errorWidget: mapErrorWidget,
    );
  }
}
