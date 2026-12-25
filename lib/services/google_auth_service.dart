import 'package:firebase_auth/firebase_auth.dart' hide UserInfo;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:romrom_fe/enums/login_platforms.dart';
import 'package:romrom_fe/exceptions/account_suspended_exception.dart';
import 'package:romrom_fe/exceptions/email_already_registered_exception.dart';
import 'package:romrom_fe/models/user_info.dart';
import 'package:romrom_fe/services/apis/rom_auth_api.dart';
import 'package:romrom_fe/services/login_attempt_gate.dart';
import 'package:romrom_fe/services/login_platform_manager.dart';
import 'package:romrom_fe/utils/log_masking.dart';

/// 구글 로그인 서비스 class
class GoogleAuthService {
  // 싱글톤 구현
  static final GoogleAuthService _instance = GoogleAuthService._internal();
  factory GoogleAuthService() => _instance;
  GoogleAuthService._internal();
  final romAuthApi = RomAuthApi();

  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  Future<void> getGoogleUserInfo(GoogleSignInAccount googleUser) async {
    try {
      debugPrint('사용자 정보 요청 성공: 이메일: ${LogMasking.maskEmail(googleUser.email)}, 프로필 이미지: (hidden)');

      // 사용자 정보 저장
      await UserInfo().saveUserInfo('${googleUser.displayName}', googleUser.email);
      // 로그인 플랫폼(Google) 저장
      LoginPlatformManager().saveLoginPlatform(LoginPlatforms.google.platformName);
    } catch (error) {
      debugPrint('사용자 정보 요청 실패: ${LogMasking.describeErrorForLog(error)}');
    }
  }

  /// 구글 로그인
  Future<bool> logInWithGoogle({required LoginAttempt attempt}) async {
    try {
      // 구글로 로그인 진행
      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();

      final String? idToken = googleUser.authentication.idToken;

      // accessToken은 authorizationClient를 통해 별도로 가져옴
      final authorization =
          await googleUser.authorizationClient.authorizationForScopes(['email', 'profile']) ??
          await googleUser.authorizationClient.authorizeScopes(['email', 'profile']);
      final String accessToken = authorization.accessToken;

      if (!attempt.claim()) return false; // 다른 시도가 처리 중

      debugPrint('구글로 로그인 성공');

      // OAuthCredential 생성
      final OAuthCredential googleCredential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: accessToken,
      );

      // firebase Auth에 객체 저장
      final UserCredential credential = await FirebaseAuth.instance.signInWithCredential(googleCredential);
      if (credential.user != null) {
        debugPrint('Firebase 로그인 성공: uid=${LogMasking.maskUid(credential.user?.uid)}');
      }

      // Firebase ID 토큰 취득
      final String firebaseIdToken = await credential.user?.getIdToken() ?? '';

      await getGoogleUserInfo(googleUser);

      // 구글 로그인 성공 후 토큰 발급
      await romAuthApi.signInWithSocial(firebaseIdToken: firebaseIdToken, providerId: 'google.com');
      return true;
    } on AccountSuspendedException {
      rethrow;
    } on EmailAlreadyRegisteredException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'account-exists-with-different-credential' && e.email != null) {
        debugPrint('Firebase 이메일 중복 감지: ${LogMasking.maskEmail(e.email)}');
        throw EmailAlreadyRegisteredException(registeredSocialPlatform: '');
      }
      debugPrint('구글로 로그인 실패: ${LogMasking.describeErrorForLog(e)}');
      rethrow; // 실패는 위로 전파 → LoginButton에서 SnackBar 표시
    } catch (error) {
      debugPrint('구글로 로그인 실패: ${LogMasking.describeErrorForLog(error)}');
      // google_sign_in 7.x: 사용자 취소 시 GoogleSignInException(code: canceled) 발생
      if (error is GoogleSignInException && error.code == GoogleSignInExceptionCode.canceled) {
        return false; // 사용자 취소는 조용히 처리
      }
      // google_sign_in 6.x 폴백: 사용자 취소 시 PlatformException(code: 'sign_in_canceled') 발생
      if (error is PlatformException && error.code == 'sign_in_canceled') {
        return false; // 사용자 취소는 조용히 처리
      }
      rethrow; // 취소 외 오류는 위로 전파 → LoginButton에서 SnackBar 표시
    }
  }

  /// 구글 로그아웃
  Future<void> logOutWithGoogle() async {
    try {
      await _googleSignIn.disconnect();
      await FirebaseAuth.instance.signOut();
      debugPrint('구글 로그아웃 성공');
      // 로그인 플랫폼 정보 삭제
      await LoginPlatformManager().deleteLoginPlatform();
    } catch (error) {
      debugPrint('구글 로그아웃 실패: ${LogMasking.describeErrorForLog(error)}');
    }
  }
}
