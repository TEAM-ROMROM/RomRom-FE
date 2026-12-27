import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:romrom_fe/services/chat_unsent_message_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:romrom_fe/utils/log_masking.dart';

// 푸시 토큰 삭제 대기 상한, 삭제 못 한 표시 키 (오프라인 로그아웃)
const Duration pushTokenDeleteTimeout = Duration(seconds: 5);
const String pendingPushTokenDeletionKey = 'push_token_deletion_pending';

Future<void>? _pushTokenDeletion;

/// 로그인 토큰 삭제 뒤 공통 정리: 보내지 못한 채팅 정리 > 이 기기 푸시 토큰 삭제
Future<void> releaseDeviceAfterLogout({bool keepsUnsentMessages = false}) async {
  // 첫 await 전 (화면이 닫히며 다시 보관하기 전)
  ChatUnsentMessageStore.instance.endLoginSession(keepsMessages: keepsUnsentMessages);
  await _markPushTokenDeletionPending(true);
  await retryPendingPushTokenDeletion();
}

/// 삭제 못 한 푸시 토큰 다시 삭제 (진행 중이면 공유, 실패해도 예외 밖으로 던지지 않음)
/// [deletePushToken] 미지정 > FirebaseMessaging 토큰 삭제 (테스트 대역 주입용)
Future<void> retryPendingPushTokenDeletion({Future<void> Function()? deletePushToken}) {
  return _pushTokenDeletion ??= _deletePendingPushToken(deletePushToken).whenComplete(() => _pushTokenDeletion = null);
}

Future<void> _deletePendingPushToken(Future<void> Function()? deletePushToken) async {
  try {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(pendingPushTokenDeletionKey) != true) return;
    await (deletePushToken ?? FirebaseMessaging.instance.deleteToken)().timeout(pushTokenDeleteTimeout);
    await _markPushTokenDeletionPending(false);
  } catch (error) {
    debugPrint('[logout] push token deletion deferred : ${LogMasking.describeErrorForLog(error)}');
  }
}

Future<void> _markPushTokenDeletionPending(bool isPending) async {
  try {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(pendingPushTokenDeletionKey, isPending);
  } catch (error) {
    debugPrint('[logout] push token deletion flag failed : ${LogMasking.describeErrorForLog(error)}');
  }
}
