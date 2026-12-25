import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:romrom_fe/models/app_layout.dart';
import 'package:romrom_fe/widgets/common/bottom_action_padding.dart';
import 'package:romrom_fe/enums/snack_bar_type.dart';
import 'package:romrom_fe/models/app_colors.dart';
import 'package:romrom_fe/models/app_theme.dart';
import 'package:romrom_fe/models/location_address.dart';
import 'package:romrom_fe/services/current_location_dot.dart';
import 'package:romrom_fe/services/location_service.dart';
import 'package:romrom_fe/utils/location_utils.dart';
import 'package:romrom_fe/widgets/common/common_snack_bar.dart';
import 'package:romrom_fe/widgets/common/completion_button.dart';
import 'package:romrom_fe/widgets/common/current_location_button.dart';
import 'package:romrom_fe/widgets/common/current_position_guide.dart';
import 'package:romrom_fe/widgets/common/loading_indicator.dart';
import 'package:romrom_fe/widgets/common_app_bar.dart';
import 'package:romrom_fe/widgets/common/address_lookup_failure_notice.dart';
import 'package:romrom_fe/widgets/common/overseas_location_notice.dart';
import 'package:romrom_fe/utils/log_masking.dart';
import 'package:shadex/shadex.dart';

/// 채팅 위치 보내기 - 위치 선택 화면
/// 선택 완료 시 Navigator.pop(context, LocationAddress)로 반환
class ChatLocationPickerScreen extends StatefulWidget {
  const ChatLocationPickerScreen({super.key});

  @override
  State<ChatLocationPickerScreen> createState() => _ChatLocationPickerScreenState();
}

class _ChatLocationPickerScreenState extends State<ChatLocationPickerScreen> {
  final _locationService = LocationService();
  NLatLng? _currentPosition;
  NLatLng? _selectedPosition;
  LocationAddress? _selectedAddress;
  final Completer<NaverMapController> _mapControllerCompleter = Completer();
  bool _isSending = false;
  // 현재 위치 버튼 처리 중 여부 (연타 시 위치 조회 중복 방지)
  bool _isMovingToCurrentLocation = false;
  // 마지막 주소 조회 실패 (null: 성공 또는 주소 없음), 늦게 끝난 이전 조회는 순번으로 버림
  Object? _addressLookupError;
  int _addressLookupSequence = 0;

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

  /// 지도 시작 위치: 권한 확인 > 현재 위치 > 실패(권한 거부·위치 없음) 시 서울시청 + 안내
  Future<void> _initializeLocation() async {
    final hasPermission = await _locationService.requestPermission();
    final position = hasPermission ? await _locationService.getCurrentPosition() : null;
    if (!mounted) return;
    if (position == null) {
      await _startFromFallbackLocation(hasPermission: hasPermission);
      return;
    }
    final latLng = _locationService.positionToLatLng(position);
    setState(() => _currentPosition = latLng);
    await _updateAddress(latLng);
  }

  /// 서울시청 기준 시작 + 지도를 움직여 고르도록 안내 (권한 거부·위치 실패 문구 구분)
  Future<void> _startFromFallbackLocation({required bool hasPermission}) async {
    setState(() => _currentPosition = LocationService.fallbackPosition);
    CommonSnackBar.show(
      context: context,
      message: hasPermission
          ? '현재 위치를 찾지 못해 서울시청 기준으로 보여드려요. 지도를 움직여 위치를 골라주세요.'
          : '위치 권한이 없어 서울시청 기준으로 보여드려요. 지도를 움직여 위치를 골라주세요.',
      type: SnackBarType.info,
    );
    await _updateAddress(LocationService.fallbackPosition);
  }

  /// 좌표 > 주소 조회 > 화면 반영 (실패는 안내와 다시 시도)
  Future<void> _updateAddress(NLatLng position) async {
    final sequence = ++_addressLookupSequence;
    LocationAddress? address;
    Object? lookupError;
    try {
      address = await _locationService.getAddressOrThrow(position);
    } catch (error) {
      debugPrint('[location screen] address lookup failed : ${LogMasking.describeErrorForLog(error)}');
      lookupError = error;
    }
    if (!mounted || sequence != _addressLookupSequence) return;
    // 실패·주소 없음(국외) > 주소를 비워 직전 위치가 전송되지 않게
    setState(() {
      _selectedPosition = position;
      _selectedAddress = address;
      _addressLookupError = lookupError;
    });
  }

  /// 현재 위치 버튼: 중복 탭 차단 > 권한·위치 조회(실패 안내) > 지도 이동·주소 갱신
  Future<void> _onCurrentLocationButtonPressed() async {
    // 지도 준비 전 탭 무시 (컨트롤러 대기 중 잠김 방지)
    if (_isMovingToCurrentLocation || !_mapControllerCompleter.isCompleted) return;
    _isMovingToCurrentLocation = true;
    try {
      final position = await requestCurrentPositionWithGuide(context, _locationService);
      if (position == null || !mounted) return;
      final controller = await _mapControllerCompleter.future;
      final newPosition = _locationService.positionToLatLng(position);
      await controller.updateCamera(NCameraUpdate.fromCameraPosition(NCameraPosition(target: newPosition, zoom: 15)));
      if (!mounted) return;
      showCurrentLocationDot(controller);
      setState(() => _currentPosition = newPosition);
      await _updateAddress(newPosition);
    } finally {
      // (성공·실패 공통)
      _isMovingToCurrentLocation = false;
    }
  }

  Future<void> _onSend() async {
    if (_isSending || _selectedAddress == null || _selectedPosition == null) return;
    setState(() => _isSending = true);
    final result = LocationAddress(
      siDo: _selectedAddress!.siDo,
      siGunGu: _selectedAddress!.siGunGu,
      eupMyoenDong: _selectedAddress!.eupMyoenDong,
      ri: _selectedAddress!.ri,
      latitude: _selectedPosition!.latitude,
      longitude: _selectedPosition!.longitude,
    );
    if (mounted) {
      setState(() => _isSending = false);
      Navigator.pop(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CommonAppBar(title: '위치 보내기'),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                // 네이버 지도
                Positioned.fill(
                  child: _currentPosition == null
                      ? const Center(child: CommonLoadingIndicator())
                      : NaverMap(
                          options: NaverMapViewOptions(
                            initialCameraPosition: NCameraPosition(target: _currentPosition!, zoom: 15),
                            logoAlign: NLogoAlign.leftBottom,
                            logoMargin: NEdgeInsets.fromEdgeInsets(EdgeInsets.only(left: 24.w, bottom: 137.h)),
                            indoorEnable: true,
                            locationButtonEnable: false,
                          ),
                          onMapReady: (controller) async {
                            if (!_mapControllerCompleter.isCompleted) {
                              _mapControllerCompleter.complete(controller);
                              showCurrentLocationDot(controller);
                            }
                          },
                          onCameraIdle: () async {
                            final controller = await _mapControllerCompleter.future;
                            final position = await controller.getCameraPosition();
                            await _updateAddress(position.target);
                          },
                        ),
                ),
                // 중앙 핀
                Center(
                  child: Container(
                    margin: EdgeInsets.only(bottom: 40.h),
                    child: Shadex(
                      shadowColor: AppColors.opacity20Black,
                      shadowBlurRadius: 2.0,
                      shadowOffset: const Offset(2, 2),
                      child: SvgPicture.asset('assets/images/location-pin.svg'),
                    ),
                  ),
                ),
                // 주소 조회 실패 안내 (주소 텍스트 자리)
                if (_addressLookupError != null)
                  Positioned(
                    bottom:
                        BottomActionPadding.insetOf(context) + AppLayout.mainButtonHeight + AppLayout.bottomActionGap,
                    left: 24.w,
                    right: 24.w,
                    child: AddressLookupFailureNotice(onRetry: () => _updateAddress(_selectedPosition!)),
                  ),
                // 해외 좌표 안내 (조회는 됐지만 주소가 없는 경우)
                if (_addressLookupError == null && _selectedPosition != null && _selectedAddress == null)
                  Positioned(
                    bottom:
                        BottomActionPadding.insetOf(context) + AppLayout.mainButtonHeight + AppLayout.bottomActionGap,
                    left: 24.w,
                    right: 24.w,
                    child: const OverseasLocationNotice(message: '국내 위치만 보낼 수 있어요'),
                  ),
                // 위치 주소 텍스트 (첫 조회 전에는 불러오는 중)
                if (_addressLookupError == null && (_selectedPosition == null || _selectedAddress != null))
                  Positioned(
                    bottom:
                        BottomActionPadding.insetOf(context) + AppLayout.mainButtonHeight + AppLayout.bottomActionGap,
                    left: 24.w,
                    right: 24.w,
                    child: Center(
                      child: IntrinsicWidth(
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryBlack2,
                            borderRadius: BorderRadius.circular(100.r),
                          ),
                          child: Text(
                            _selectedAddress != null
                                ? LocationUtils.formatAddress(_selectedAddress!)
                                : '위치 정보 불러오는 중...',
                            style: CustomTextStyles.p2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ),
                // 보내기 버튼
                Positioned(
                  left: 24.w,
                  right: 24.w,
                  bottom: BottomActionPadding.insetOf(context),
                  child: CompletionButton(
                    isEnabled: _selectedAddress != null,
                    isLoading: _isSending,
                    buttonText: '보내기',
                    enabledOnPressed: _onSend,
                  ),
                ),
                // 현재 위치 버튼
                Positioned(
                  bottom: BottomActionPadding.insetOf(context) + AppLayout.mainButtonHeight + 64,
                  left: 24.w,
                  child: CurrentLocationButton(onTap: _onCurrentLocationButtonPressed, iconSize: 24.h),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
