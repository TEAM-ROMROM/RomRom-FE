import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:romrom_fe/models/chat_quick_replies.dart';
import 'package:romrom_fe/repositories/chat_quick_reply_repository.dart';
import 'package:romrom_fe/utils/chat_quick_reply_rules.dart';

/// 빠른 답장 저장소 주입 (테스트 override)
final chatQuickReplyRepositoryProvider = Provider<ChatQuickReplyRepository>((ref) => ChatQuickReplyRepository());

/// 채팅 빠른 답장 문구 (보이는 순서, 기기·회원별 저장) (#1184)
final chatQuickRepliesProvider = AsyncNotifierProvider<ChatQuickRepliesNotifier, List<String>>(
  ChatQuickRepliesNotifier.new,
);

/// 빠른 답장 문구: 불러오기, 추가·고치기, 삭제, 순서, 기본값 되돌리기 (변경 즉시 반영 후 저장)
class ChatQuickRepliesNotifier extends AsyncNotifier<List<String>> {
  ChatQuickReplyRepository get _repository => ref.read(chatQuickReplyRepositoryProvider);

  @override
  Future<List<String>> build() => _repository.loadPhrases();

  Future<void> save(String phrase, {String? editingPhrase}) async =>
      _replacePhrases(saveQuickReply(await future, phrase, editingPhrase: editingPhrase));

  Future<void> remove(String phrase) async =>
      _replacePhrases((await future).where((current) => current != phrase).toList());

  Future<void> move(int oldIndex, int newIndex) async =>
      _replacePhrases(moveQuickReply(await future, oldIndex, newIndex));

  Future<void> restoreDefaults() async {
    state = const AsyncData(defaultChatQuickReplyPhrases);
    await _repository.clearPhrases();
  }

  Future<void> _replacePhrases(List<String> phrases) async {
    state = AsyncData(phrases);
    await _repository.savePhrases(phrases);
  }
}
