import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:romrom_fe/enums/location_verification_failure.dart';

/// 인증용 좌표 1개 확보: 새 좌표 요청(Android 정밀 + Wi-Fi·기지국 동시) > 최근 위치 > 실패 사유
/// 실내에서는 GPS 신호가 없어 정밀 요청만으로는 끝까지 좌표가 안 올 수 있음 (#1097)
class VerificationPositionFinder {
  // 전체 대기 상한 (15초, 실내 GPS 지연 고려)
  static const Duration positionTimeLimit = Duration(seconds: 15);

  // 새 좌표가 없을 때 최근 위치를 먼저 써 보는 시점 (5초, Wi-Fi 위치는 보통 그 전에 도착)
  static const Duration lastKnownGracePeriod = Duration(seconds: 5);

  // 최근 위치 허용 나이 (2분: 걸어서 약 150m, 다른 동네에서 저장된 위치로 인증 방지)
  static const Duration maximumLastKnownAge = Duration(minutes: 2);

  // 오차가 큰 좌표를 받은 뒤 다시 요청하기까지 간격 (1초)
  static const Duration inaccurateRetryDelay = Duration(seconds: 1);

  final Future<Position> Function(LocationSettings locationSettings) _getCurrentPosition;
  final Future<Position?> Function() _getLastKnownPosition;
  final LocationVerificationFailure? Function(Position position) _findPositionFailure;

  VerificationPositionFinder({
    required Future<Position> Function(LocationSettings locationSettings) getCurrentPosition,
    required Future<Position?> Function() getLastKnownPosition,
    required LocationVerificationFailure? Function(Position position) findPositionFailure,
  }) : _getCurrentPosition = getCurrentPosition,
       _getLastKnownPosition = getLastKnownPosition,
       _findPositionFailure = findPositionFailure;

  // 동시에 보낼 요청: 정밀 + (Android) Wi-Fi·기지국
  // Android 보조 요청은 OS LocationManager: 위치 정확도 꺼진 기기에서 Google 설정 창이 두 번 뜨지 않음
  // iOS 는 1개: 플러그인의 단발 요청 처리기가 1개라 겹치면 앞 요청이 끝나지 않음
  static List<LocationSettings> _buildRequests(Duration timeLimit) => [
    LocationSettings(accuracy: LocationAccuracy.high, timeLimit: timeLimit),
    if (defaultTargetPlatform == TargetPlatform.android)
      AndroidSettings(accuracy: LocationAccuracy.medium, forceLocationManager: true, timeLimit: timeLimit),
  ];

  /// 통과 좌표 > position, 실패 > failure (가상 위치 > 오차 큼 > 좌표 없음)
  Future<({Position? position, LocationVerificationFailure? failure})> find() async {
    final result = Completer<({Position? position, LocationVerificationFailure? failure})>();
    final elapsed = Stopwatch()..start();
    var hasInaccuratePosition = false;

    void accept(Position position) {
      if (!result.isCompleted) result.complete((position: position, failure: null));
    }

    void reject(LocationVerificationFailure failure) {
      if (!result.isCompleted) result.complete((position: null, failure: failure));
    }

    // 요청별 반복: 통과 > 완료, 가상 위치 > 즉시 거부, 오차 큼 > 남은 시간 안에서 재요청
    Future<void> requestUntilAccurate(int requestIndex) async {
      while (!result.isCompleted && elapsed.elapsed < positionTimeLimit) {
        final Position position;
        try {
          position = await _getCurrentPosition(_buildRequests(positionTimeLimit - elapsed.elapsed)[requestIndex]);
        } catch (error) {
          debugPrint('[location verification] position failed : request $requestIndex, $error');
          return;
        }
        final failure = _findPositionFailure(position);
        if (failure == null) return accept(position);
        if (failure == LocationVerificationFailure.mockedLocation) return reject(failure);
        hasInaccuratePosition = true;
        await Future<void>.delayed(inaccurateRetryDelay);
      }
    }

    // 새 좌표가 늦으면 최근 위치로 통과 (통과할 때만, 거부는 새 요청 종료 후 판단)
    final graceTimer = Timer(lastKnownGracePeriod, () async {
      final lastKnown = await _findRecentPosition();
      if (lastKnown != null && _findPositionFailure(lastKnown) == null && !result.isCompleted) {
        debugPrint('[location verification] passed with last known position (grace)');
        accept(lastKnown);
      }
    });

    unawaited(
      Future.wait([
        for (var index = 0; index < _buildRequests(positionTimeLimit).length; index++) requestUntilAccurate(index),
      ]).then((_) async {
        if (result.isCompleted) return;
        final lastKnown = await _findRecentPosition();
        final lastKnownFailure = lastKnown == null ? null : _findPositionFailure(lastKnown);
        if (lastKnown != null && lastKnownFailure == null) {
          debugPrint('[location verification] passed with last known position');
          return accept(lastKnown);
        }
        if (lastKnownFailure == LocationVerificationFailure.mockedLocation) return reject(lastKnownFailure!);
        reject(
          hasInaccuratePosition
              ? LocationVerificationFailure.lowAccuracy
              : LocationVerificationFailure.positionUnavailable,
        );
      }),
    );

    try {
      return await result.future;
    } finally {
      graceTimer.cancel();
    }
  }

  /// OS 최근 위치 (나이 상한 이내만, 없음·조회 실패 > null)
  Future<Position?> _findRecentPosition() async {
    try {
      final position = await _getLastKnownPosition();
      if (position == null) return null;
      final age = DateTime.now().difference(position.timestamp);
      return age <= maximumLastKnownAge ? position : null;
    } catch (error) {
      debugPrint('[location verification] last known position failed : $error');
      return null;
    }
  }
}
