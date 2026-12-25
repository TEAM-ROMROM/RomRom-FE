// lib/services/auth_service.dart
import 'package:firebase_auth/firebase_auth.dart' hide UserInfo;
import 'package:flutter/material.dart';
import 'package:romrom_fe/enums/login_platforms.dart';
import 'package:romrom_fe/enums/member_withdrawal_reason.dart';
import 'package:romrom_fe/models/user_info.dart';
import 'package:romrom_fe/services/apple_auth_service.dart';
import 'package:romrom_fe/services/apis/member_api.dart';
import 'package:romrom_fe/services/apis/rom_auth_api.dart';
import 'package:romrom_fe/services/google_auth_service.dart';
import 'package:romrom_fe/services/kakao_auth_service.dart';
import 'package:romrom_fe/services/logout_fcm_token_reader.dart';
import 'package:romrom_fe/services/login_platform_manager.dart';
import 'package:romrom_fe/services/api_client.dart';
import 'package:romrom_fe/services/chat_websocket_service.dart';
import 'package:romrom_fe/services/heart_beat_manager.dart';
import 'package:romrom_fe/services/notification_permission_service.dart';
import 'package:romrom_fe/services/session_navigation_handler.dart';
import 'package:romrom_fe/services/token_manager.dart';
import 'package:romrom_fe/utils/log_masking.dart';

class AuthService {
  final TokenManager _tokenManager = TokenManager();
  final RomAuthApi _romAuthApi = RomAuthApi();

  /// 로그아웃 처리 메소드
  Future<void> logout(BuildContext context) async {
    try {
      // 이 기기 FCM 토큰 (최대 2초, 없으면 생략) > 로그아웃 후 이 기기로 푸시 차단
      final fcmToken = await readFcmTokenForLogout();
      await _romAuthApi.logout(fcmToken: fcmToken);
    } catch (e) {
      debugPrint('로그아웃 중 오류 발생: ${LogMasking.describeErrorForLog(e)}');
    } finally {
      await _performPlatformLogout();
      await _tokenManager.deleteTokens();
      // 채팅 웹소켓 해제 (다른 계정 로그인 시 이전 계정 연결 재사용 방지)
      await ChatWebSocketService().disconnect();
      HeartbeatManager.instance.stop();
      ApiClient.resetSuspendedFlag();
      ApiClient.resetSessionExpiredFlag();
      if (context.mounted) {
        SessionNavigationHandler.notifyLoggedOut();
      }
    }
  }

  /// 회원 탈퇴 처리 메소드 (사유 선택, 진행 중 거래는 서버가 자동 취소)
  /// 성공 시 true, 실패 시 false 반환 (화면 이동은 호출부에서 처리)
  Future<bool> deleteAccount({MemberWithdrawalReason? withdrawalReason, String? withdrawalReasonDetail}) async {
    final String? platform = await LoginPlatformManager().getLoginPlatform();

    // Apple: 토큰 취소 (Apple 정책 필수). 서버 탈퇴 뒤에는 로그인 토큰이 막히므로 먼저 호출
    // 실패해도 탈퇴는 계속 진행
    if (platform == LoginPlatforms.apple.platformName) {
      try {
        await AppleAuthService().revokeAppleToken();
      } catch (e) {
        debugPrint('Apple 토큰 취소 실패 (탈퇴 처리는 계속): ${LogMasking.describeErrorForLog(e)}');
      }
    }

    final isSuccess = await MemberApi().deleteMember(
      withdrawalReason: withdrawalReason,
      withdrawalReasonDetail: withdrawalReasonDetail,
    );
    if (!isSuccess) return false;

    // 탈퇴 성공 즉시 HeartbeatManager 중지 (탈퇴 계정 호출로 인한 403 방지)
    HeartbeatManager.instance.stop();

    // Firebase 계정 삭제 (signOut 전에 수행해야 함)
    try {
      await FirebaseAuth.instance.currentUser?.delete();
    } catch (e) {
      debugPrint('Firebase 계정 삭제 실패 (탈퇴 처리는 계속): ${LogMasking.describeErrorForLog(e)}');
    }

    // 플랫폼별 소셜 연결 해제 (내부에서 Firebase signOut + 로그인 플랫폼 삭제 처리)
    await _performPlatformWithdraw(platform);

    // 토큰 삭제 > 채팅 웹소켓 해제
    await _tokenManager.deleteTokens();
    await ChatWebSocketService().disconnect();

    // 사용자 정보 클리어 (회원탈퇴는 새 사용자이므로 isCoachMarkShown, isFirstMainScreen 포함 전체 초기화)
    await UserInfo().clearAllUserInfo();

    // 알림 권한 로컬 데이터 초기화 (재가입 시 바텀시트 재노출을 위해)
    await NotificationPermissionService().clearLocalData();

    return true;
  }

  /// 플랫폼별 소셜 연결 해제 (회원 탈퇴 시)
  Future<void> _performPlatformWithdraw(String? platform) async {
    if (platform == LoginPlatforms.apple.platformName) {
      await AppleAuthService().logOutWithApple();
    } else if (platform == LoginPlatforms.google.platformName) {
      await GoogleAuthService().logOutWithGoogle();
    } else if (platform == LoginPlatforms.kakao.platformName) {
      await KakaoAuthService().unlinkKakao();
    }
  }

  /// 플랫폼별 소셜 로그아웃 처리
  Future<void> _performPlatformLogout() async {
    final String? platform = await LoginPlatformManager().getLoginPlatform();
    if (platform == LoginPlatforms.google.platformName) {
      await GoogleAuthService().logOutWithGoogle();
    } else if (platform == LoginPlatforms.kakao.platformName) {
      await KakaoAuthService().logoutWithKakao();
    } else if (platform == LoginPlatforms.apple.platformName) {
      await AppleAuthService().logOutWithApple();
    }
  }
}
