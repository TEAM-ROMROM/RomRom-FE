import 'package:flutter/foundation.dart';
import 'package:romrom_fe/enums/storage_keys.dart';
import 'package:romrom_fe/models/chat_quick_replies.dart';
import 'package:romrom_fe/models/user_info.dart';
import 'package:romrom_fe/utils/chat_quick_reply_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 빠른 답장 문구 기기 저장소: 회원별 키 '{key}_{memberId}' (문구에 개인 정보 가능), 읽기·쓰기 실패는 무시 (#1184)
class ChatQuickReplyRepository {
  final Future<String?> Function() _readCurrentMemberId;

  ChatQuickReplyRepository({Future<String?> Function()? readCurrentMemberId})
    : _readCurrentMemberId = readCurrentMemberId ?? UserInfo().getCurrentMemberId;

  /// 저장된 문구 (저장한 적 없음·회원 정보 없음·읽기 실패 > 기본 문구, 모두 지운 상태 > 빈 목록)
  Future<List<String>> loadPhrases() async {
    try {
      final storageKey = await _buildStorageKey();
      if (storageKey == null) return defaultChatQuickReplyPhrases;
      final preferences = await SharedPreferences.getInstance();
      final storedPhrases = preferences.getStringList(storageKey);
      return storedPhrases == null ? defaultChatQuickReplyPhrases : sanitizeQuickReplies(storedPhrases);
    } catch (error) {
      debugPrint('[quick reply] load failed : $error');
      return defaultChatQuickReplyPhrases;
    }
  }

  /// 문구 전체 교체 저장 (빈 목록도 저장 > 기본 문구가 다시 나오지 않음)
  Future<void> savePhrases(List<String> phrases) async {
    try {
      final storageKey = await _buildStorageKey();
      if (storageKey == null) return;
      final preferences = await SharedPreferences.getInstance();
      await preferences.setStringList(storageKey, phrases);
    } catch (error) {
      debugPrint('[quick reply] save failed : $error');
    }
  }

  /// 저장값 삭제 (기본 문구로 되돌리기)
  Future<void> clearPhrases() async {
    try {
      final storageKey = await _buildStorageKey();
      if (storageKey == null) return;
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(storageKey);
    } catch (error) {
      debugPrint('[quick reply] clear failed : $error');
    }
  }

  Future<String?> _buildStorageKey() async {
    final memberId = await _readCurrentMemberId();
    if (memberId == null || memberId.isEmpty) return null;
    return '${StorageKeys.chatQuickReplyPhrases.key}_$memberId';
  }
}
