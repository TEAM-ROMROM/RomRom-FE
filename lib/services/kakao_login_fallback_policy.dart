import 'package:flutter/services.dart';
import 'package:kakao_flutter_sdk/kakao_flutter_sdk.dart';

// 카카오톡 앱 로그인 취소 코드 (PlatformException.code)
const String _kakaoTalkLoginCanceledCode = 'CANCELED';

/// 카카오톡 앱 로그인 실패 > 카카오계정 웹 로그인으로 넘어갈지 판단
/// 카카오톡 앱 단계의 SDK 오류만 전환 (계정 미연결 NotSupportError 등), 사용자 취소·서버 인증 오류는 전환 안 함
bool shouldFallbackToKakaoAccountLogin(Object error) {
  if (error is PlatformException) return error.code != _kakaoTalkLoginCanceledCode;
  if (error is KakaoClientException) return error.reason != ClientErrorCause.cancelled;
  return false;
}
