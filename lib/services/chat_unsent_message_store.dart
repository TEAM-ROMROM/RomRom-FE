import 'package:romrom_fe/models/apis/objects/chat_message.dart';

/// 채팅방을 나갈 때 확정되지 않은 내 메시지 보관: 방 ID별, 앱 실행 동안만, 보낸 회원에게만 돌려줌
/// 로그인 종료 > 로그아웃·정지·탈퇴는 비우고 새 보관 중단, 세션 만료는 보관 유지
class ChatUnsentMessageStore {
  ChatUnsentMessageStore._();
  static final ChatUnsentMessageStore instance = ChatUnsentMessageStore._();

  final Map<String, Map<String, ChatMessage>> _messagesByRoomId = {};
  bool _isAccepting = true;
  int _loginSession = 0;

  /// 로그인 종료마다 증가 (업로드처럼 긴 작업 전후 비교)
  int get loginSession => _loginSession;

  void add(String chatRoomId, Iterable<ChatMessage> messages) {
    if (!_isAccepting || messages.isEmpty) return;
    final roomMessages = _messagesByRoomId.putIfAbsent(chatRoomId, () => {});
    for (final message in messages) {
      roomMessages[message.chatMessageId!] = message;
    }
  }

  /// 방 열기: 보관 다시 받기 (로그아웃 뒤 재로그인) > 본인 보관분 중 가장 먼저 보낸 시각 (꺼내지 않음, 없으면 null)
  DateTime? openRoom(String chatRoomId, {required String? memberId}) {
    _isAccepting = true;
    final sentTimes = [
      for (final message in _messagesByRoomId[chatRoomId]?.values ?? const <ChatMessage>[])
        if (message.senderId == memberId) message.createdDate!,
    ]..sort();
    return sentTimes.firstOrNull;
  }

  /// 본인 것만 꺼냄 (오래된 것부터), 다른 회원 것은 남김
  List<ChatMessage> take(String chatRoomId, {required String? memberId}) {
    final roomMessages = _messagesByRoomId[chatRoomId];
    if (roomMessages == null || memberId == null) return [];
    final ownMessages = roomMessages.values.where((message) => message.senderId == memberId).toList();
    roomMessages.removeWhere((_, message) => message.senderId == memberId);
    return ownMessages..sort((a, b) => a.createdDate!.compareTo(b.createdDate!));
  }

  void endLoginSession({required bool keepsMessages}) {
    _loginSession++;
    if (keepsMessages) return;
    _messagesByRoomId.clear();
    _isAccepting = false;
  }
}
