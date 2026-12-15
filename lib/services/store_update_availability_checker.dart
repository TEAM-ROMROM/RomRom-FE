import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';

/// 스토어 새 버전 제공 여부 조회: Android Play 스토어 응답만 사용 (iOS·Play 외 설치·조회 실패 > null)
class StoreUpdateAvailabilityChecker {
  /// true 새 버전 있음, false 없음, null 판단 불가
  Future<bool?> isUpdateAvailable() async {
    if (!Platform.isAndroid) return null;
    try {
      final updateInfo = await InAppUpdate.checkForUpdate();
      return updateInfo.updateAvailability == UpdateAvailability.updateAvailable ||
          updateInfo.updateAvailability == UpdateAvailability.developerTriggeredUpdateInProgress;
    } catch (error) {
      debugPrint('[app version] store update check failed : $error');
      return null;
    }
  }
}
