import 'package:romrom_fe/models/apis/objects/chat_message.dart';

/// 채팅방을 나갈 때 확정되지 않은 내 메시지 보관: 방 ID별, 앱 실행 동안만, 로그아웃 때 비움
class ChatUnsentMessageStore {
  ChatUnsentMessageStore._();
  static final ChatUnsentMessageStore instance = ChatUnsentMessageStore._();

  final Map<String, Map<String, ChatMessage>> _messagesByRoomId = {};

  void add(String chatRoomId, Iterable<ChatMessage> messages) {
    if (messages.isEmpty) return;
    final roomMessages = _messagesByRoomId.putIfAbsent(chatRoomId, () => {});
    for (final message in messages) {
      roomMessages[message.chatMessageId!] = message;
    }
  }

  /// 꺼내면 비움 (오래된 것부터)
  List<ChatMessage> take(String chatRoomId) {
    final messages = _messagesByRoomId.remove(chatRoomId)?.values.toList() ?? [];
    return messages..sort((a, b) => a.createdDate!.compareTo(b.createdDate!));
  }

  void clear() => _messagesByRoomId.clear();
}
