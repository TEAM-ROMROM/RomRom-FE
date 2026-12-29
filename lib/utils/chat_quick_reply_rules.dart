// 빠른 답장 문구 편집 순수 함수: 정리·중복 판정·추가·고치기·삭제·순서 (문구 자체가 식별자, 중복 없음)
import 'package:romrom_fe/models/chat_quick_replies.dart';

/// 저장값 정리: 앞뒤 공백 제거 > 빈 문구·같은 문구 제외 > 최대 개수까지
List<String> sanitizeQuickReplies(Iterable<String> phrases) => phrases
    .map((phrase) => phrase.trim())
    .where((phrase) => phrase.isNotEmpty)
    .toSet()
    .take(maximumChatQuickReplyCount)
    .toList();

/// 다른 항목에 같은 문구가 있는지 (고치는 중인 문구 자신은 제외)
bool isDuplicateQuickReply(List<String> phrases, String phrase, {String? editingPhrase}) {
  final trimmedPhrase = phrase.trim();
  return trimmedPhrase != editingPhrase && phrases.contains(trimmedPhrase);
}

/// 저장 가능 여부 (빈 문구·같은 문구 불가, 새로 추가할 때는 개수 여유 필요)
bool canSaveQuickReply(List<String> phrases, String phrase, {String? editingPhrase}) {
  if (phrase.trim().isEmpty) return false;
  if (isDuplicateQuickReply(phrases, phrase, editingPhrase: editingPhrase)) return false;
  return editingPhrase != null || phrases.length < maximumChatQuickReplyCount;
}

/// 문구 저장: 고치는 중이면 같은 자리에서 교체, 아니면 맨 뒤에 추가
List<String> saveQuickReply(List<String> phrases, String phrase, {String? editingPhrase}) {
  if (!canSaveQuickReply(phrases, phrase, editingPhrase: editingPhrase)) return phrases;
  final trimmedPhrase = phrase.trim();
  if (editingPhrase == null) return [...phrases, trimmedPhrase];
  return [for (final current in phrases) current == editingPhrase ? trimmedPhrase : current];
}

/// 순서 바꾸기: [newIndex]는 옮긴 뒤 자리 (범위를 벗어나면 끝에 맞춤)
List<String> moveQuickReply(List<String> phrases, int oldIndex, int newIndex) {
  final nextPhrases = [...phrases];
  final movedPhrase = nextPhrases.removeAt(oldIndex);
  nextPhrases.insert(newIndex.clamp(0, nextPhrases.length), movedPhrase);
  return nextPhrases;
}
