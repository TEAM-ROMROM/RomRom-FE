import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kakao_flutter_sdk/kakao_flutter_sdk.dart';
import 'package:romrom_fe/exceptions/email_already_registered_exception.dart';
import 'package:romrom_fe/services/kakao_login_fallback_policy.dart';

void main() {
  group('shouldFallbackToKakaoAccountLogin', () {
    test('카카오톡 계정 미연결(NotSupportError)이면 웹 로그인으로 전환', () {
      final error = PlatformException(
        code: 'NotSupportError',
        message: 'KakaoTalk is installed but not connected to Kakao account.',
      );
      expect(shouldFallbackToKakaoAccountLogin(error), isTrue);
    });

    test('SDK 클라이언트 오류(미지원)는 웹 로그인으로 전환', () {
      expect(
        shouldFallbackToKakaoAccountLogin(KakaoClientException(ClientErrorCause.notSupported, 'not supported')),
        isTrue,
      );
    });

    test('사용자 취소(CANCELED)는 전환하지 않음', () {
      expect(shouldFallbackToKakaoAccountLogin(PlatformException(code: 'CANCELED')), isFalse);
      expect(shouldFallbackToKakaoAccountLogin(KakaoClientException(ClientErrorCause.cancelled, 'cancelled')), isFalse);
    });

    test('서버·Firebase 인증 오류는 전환하지 않음', () {
      expect(shouldFallbackToKakaoAccountLogin(FirebaseAuthException(code: 'network-request-failed')), isFalse);
      expect(shouldFallbackToKakaoAccountLogin(EmailAlreadyRegisteredException(registeredSocialPlatform: '')), isFalse);
      expect(shouldFallbackToKakaoAccountLogin(Exception('x')), isFalse);
    });
  });
}
