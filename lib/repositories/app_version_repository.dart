import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:romrom_fe/enums/app_update_type.dart';
import 'package:romrom_fe/services/apis/app_version_api.dart';
import 'package:romrom_fe/services/store_update_availability_checker.dart';
import 'package:romrom_fe/utils/app_build_type.dart';

/// 앱 버전 저장소: 업데이트 필요 여부 판정 (AppVersionApi 래핑, UI 모름)
/// 제한 시간 초과 > 실패 처리, 권장 업데이트는 스토어 새 버전 제공 확인 후 안내 (#1038)
class AppVersionRepository {
  // 버전 확인 제한 시간 (5초, HTTP 기본 15초보다 짧게)
  static const Duration versionCheckTimeout = Duration(seconds: 5);

  final AppVersionApi _api;
  final Duration _checkTimeout;
  // 테스트 빌드 > 버전 확인 생략 (#996)
  final bool _isUpdateCheckSkipped;
  // 스토어 새 버전 제공 여부 (true 있음, false 없음, null 판단 불가)
  final Future<bool?> Function() _fetchIsStoreUpdateAvailable;

  AppVersionRepository(
    this._api, {
    Duration checkTimeout = AppVersionRepository.versionCheckTimeout,
    bool isUpdateCheckSkipped = isTestBuild,
    Future<bool?> Function()? fetchIsStoreUpdateAvailable,
  }) : _checkTimeout = checkTimeout,
       _isUpdateCheckSkipped = isUpdateCheckSkipped,
       _fetchIsStoreUpdateAvailable = fetchIsStoreUpdateAvailable ?? StoreUpdateAvailabilityChecker().isUpdateAvailable;

  /// 서버 응답 + 스토어 확인 기준 업데이트 타입 (조회 실패·제한 시간 초과 시 null)
  Future<UpdateType?> fetchServerUpdateType() {
    // 테스트 빌드 (API 호출 없이 none)
    if (_isUpdateCheckSkipped) {
      debugPrint('[app version] check skipped : test build');
      return Future.value(UpdateType.none);
    }
    return _fetchUpdateTypeConfirmedByStore().timeout(
      _checkTimeout,
      onTimeout: () {
        debugPrint('[app version] check timed out : ${_checkTimeout.inSeconds}s > pass');
        return null;
      },
    );
  }

  /// 서버 판정 > 권장 업데이트만 스토어 확인 (스토어가 없다고 답하면 none, 판단 불가는 그대로 안내)
  /// 강제 업데이트는 스토어 응답과 무관하게 유지
  Future<UpdateType?> _fetchUpdateTypeConfirmedByStore() async {
    final serverUpdateType = await _api.fetchUpdateType();
    if (serverUpdateType != UpdateType.recommend) return serverUpdateType;
    final isStoreUpdateAvailable = await _fetchIsStoreUpdateAvailable();
    if (isStoreUpdateAvailable == false) {
      debugPrint('[app version] recommend skipped : store has no newer version yet');
      return UpdateType.none;
    }
    return serverUpdateType;
  }

  /// 시작 흐름용 업데이트 타입 (판정 불가 시 none, 차단하지 않음)
  Future<UpdateType> checkUpdateType() async => await fetchServerUpdateType() ?? UpdateType.none;
}
