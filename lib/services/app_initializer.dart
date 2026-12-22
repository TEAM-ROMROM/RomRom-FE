import 'package:romrom_fe/debug/runtime_url_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kakao_flutter_sdk/kakao_flutter_sdk.dart';
import 'package:romrom_fe/debug/debug_config.dart';
import 'package:romrom_fe/debug/log_capture.dart';

/// 앱 초기화 함수
Future<void> initialize() async {
  await loadEnv(); // .env 파일 로딩
  DebugConfig.init(); // 테스트 빌드 설정 초기화
  // 테스트 빌드인 경우 debugPrint 캡처 시작
  if (DebugConfig.isTestBuild) {
    LogCapture().start();
  }
  await RuntimeUrlManager().init(); // 테스트 빌드 판별 뒤 저장한 서버 주소 복원
  // env 의존 SDK 초기화 병렬 (네이버 지도, Google Sign-In v7 필수 — 서로 의존 없음)
  await Future.wait([initNaverMap(), initGoogleSignIn()]);
  initKakaoSdk(); // 카카오 sdk 초기화
}

/// .env 파일 로드
Future<void> loadEnv() async {
  await dotenv.load(fileName: ".env");
}

/// 네이버 맵 SDK 초기화
Future<void> initNaverMap() async {
  final flutterNaverMap = FlutterNaverMap();
  await flutterNaverMap.init(
    clientId: dotenv.get('NMF_CLIENT_ID'),
    onAuthFailed: (ex) => debugPrint('[ERROR] 네이버맵 인증 실패: $ex'),
  );
}

/// Google Sign-In 초기화 (google_sign_in v7 필수)
/// Android: serverClientId (web client ID) 없으면 clientConfigurationError 발생
Future<void> initGoogleSignIn() async {
  await GoogleSignIn.instance.initialize(serverClientId: dotenv.get('GOOGLE_SERVER_CLIENT_ID'));
  debugPrint('[AppInit] Google Sign-In 초기화 완료');
}

/// 카카오 SDK 초기화
void initKakaoSdk() {
  KakaoSdk.init(nativeAppKey: dotenv.get('KAKAO_NATIVE_APP_KEY'));
}
