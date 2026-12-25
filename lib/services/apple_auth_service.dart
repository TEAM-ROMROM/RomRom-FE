import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart' hide UserInfo;
import 'package:flutter/material.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'package:romrom_fe/enums/login_platforms.dart';
import 'package:romrom_fe/exceptions/account_suspended_exception.dart';
import 'package:romrom_fe/exceptions/email_already_registered_exception.dart';
import 'package:romrom_fe/models/user_info.dart';
import 'package:romrom_fe/services/apis/rom_auth_api.dart';
import 'package:romrom_fe/services/login_attempt_gate.dart';
import 'package:romrom_fe/services/login_platform_manager.dart';
import 'package:romrom_fe/utils/log_masking.dart';

/// 애플 인증 관련 서비스
class AppleAuthService {
  static final AppleAuthService _instance = AppleAuthService._internal();
  factory AppleAuthService() => _instance;
  AppleAuthService._internal();

  final romAuthApi = RomAuthApi();

  String _generateNonce([int length = 32]) {
    const charset = '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => charset[random.nextInt(charset.length)]).join();
  }

  String _sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// 애플 로그인
  Future<bool> logInWithApple({required LoginAttempt attempt}) async {
    try {
      final rawNonce = _generateNonce();
      final nonce = _sha256ofString(rawNonce);

      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
        nonce: nonce,
      );

      if (!attempt.claim()) return false; // 다른 시도가 처리 중

      final identityToken = appleCredential.identityToken;
      if (identityToken == null) {
        throw Exception('Apple identity token is null');
      }

      final oauthCredential = OAuthProvider(
        'apple.com',
      ).credential(idToken: identityToken, accessToken: appleCredential.authorizationCode, rawNonce: rawNonce);

      final UserCredential credential = await FirebaseAuth.instance.signInWithCredential(oauthCredential);

      // Firebase ID 토큰 취득
      final String firebaseIdToken = await credential.user?.getIdToken() ?? '';

      // 사용자 정보 저장 (애플은 최초 로그인 시에만 이름/이메일 제공)
      final displayName = (appleCredential.givenName != null || appleCredential.familyName != null)
          ? '${appleCredential.givenName ?? ''} ${appleCredential.familyName ?? ''}'.trim()
          : credential.user?.displayName;
      await UserInfo().saveUserInfo(displayName, appleCredential.email ?? credential.user?.email);

      LoginPlatformManager().saveLoginPlatform(LoginPlatforms.apple.platformName);

      await romAuthApi.signInWithSocial(firebaseIdToken: firebaseIdToken, providerId: 'apple.com');

      debugPrint('애플 로그인 성공: uid=${LogMasking.maskUid(credential.user?.uid)}');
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
      debugPrint('애플 로그인 실패: ${LogMasking.describeErrorForLog(e)}');
      rethrow; // 실패는 위로 전파 → LoginButton에서 SnackBar 표시
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        return false; // 사용자 취소는 조용히 처리
      }
      debugPrint('애플 로그인 실패: ${LogMasking.describeErrorForLog(e)}');
      rethrow; // 취소 외 오류는 위로 전파 → LoginButton에서 SnackBar 표시
    } catch (error) {
      debugPrint('애플 로그인 실패: ${LogMasking.describeErrorForLog(error)}');
      rethrow; // 실패는 위로 전파 → LoginButton에서 SnackBar 표시
    }
  }

  /// Apple 토큰 취소 (계정 탈퇴 시 필수)
  ///
  /// 재인증 > authorization code 발급 > 서버가 토큰 교환·취소 (로그인 토큰이 살아 있는 탈퇴 전에 호출)
  Future<void> revokeAppleToken() async {
    final rawNonce = _generateNonce();
    final nonce = _sha256ofString(rawNonce);

    // 재인증으로 새 authorizationCode 발급
    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
      nonce: nonce,
    );

    await romAuthApi.revokeAppleToken(authorizationCode: appleCredential.authorizationCode);
  }

  /// 애플 로그아웃
  Future<void> logOutWithApple() async {
    try {
      await FirebaseAuth.instance.signOut();
      await LoginPlatformManager().deleteLoginPlatform();
      debugPrint('애플 로그아웃 성공');
    } catch (error) {
      debugPrint('애플 로그아웃 실패: ${LogMasking.describeErrorForLog(error)}');
    }
  }
}
