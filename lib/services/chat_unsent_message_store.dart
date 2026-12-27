import 'package:romrom_fe/models/apis/objects/chat_message.dart';

/// 채팅방을 나갈 때 확정되지 않은 내 메시지 보관: 방 ID별, 앱 실행 동안만, 보낸 회원에게만 돌려줌
/// 로그인 종료 > 로그아웃·정지·탈퇴는 비우고 새 보관 중단, 세션 만료는 보관 유지
class ChatUnsentMessageStore {
  ChatUnsentMessageStore._();
  static final ChatUnsentMessageStore instance = ChatUnsentMessageStore._();

  final Map<String, Map<String, ChatMessage>> _messagesByRoomId = {};
  // 메시지별 보낼 때 알던 가장 최신 서버 메시지 시각 (이보다 뒤의 서버 메시지만 전달분 후보)
  final Map<String, DateTime?> _sentAfterById = {};
  bool _isAccepting = true;
  int _loginSession = 0;

  /// 로그인 종료마다 증가 (업로드처럼 긴 작업 전후 비교)
  int get loginSession => _loginSession;

  DateTime? sentAfter(String localId) => _sentAfterById[localId];

  void add(String chatRoomId, Iterable<ChatMessage> messages, {Map<String, DateTime?> sentAfterById = const {}}) {
    if (!_isAccepting || messages.isEmpty) return;
    final roomMessages = _messagesByRoomId.putIfAbsent(chatRoomId, () => {});
    for (final message in messages) {
      roomMessages[message.chatMessageId!] = message;
      _sentAfterById[message.chatMessageId!] = sentAfterById[message.chatMessageId!];
    }
  }

  /// 방 열기: 보관 다시 받기 (로그아웃 뒤 재로그인) > 본인 보관분 (꺼내지 않음, 오래된 것부터)
  List<ChatMessage> openRoom(String chatRoomId, {required String? memberId}) {
    _isAccepting = true;
    return _ownMessages(chatRoomId, memberId);
  }

  /// 본인 것만 꺼냄 (오래된 것부터), 다른 회원 것은 남김
  List<ChatMessage> take(String chatRoomId, {required String? memberId}) {
    final ownMessages = _ownMessages(chatRoomId, memberId);
    _messagesByRoomId[chatRoomId]?.removeWhere((_, message) => message.senderId == memberId);
    return ownMessages;
  }

  List<ChatMessage> _ownMessages(String chatRoomId, String? memberId) {
    if (memberId == null) return [];
    return [
      for (final message in _messagesByRoomId[chatRoomId]?.values ?? const <ChatMessage>[])
        if (message.senderId == memberId) message,
    ]..sort((a, b) => a.createdDate!.compareTo(b.createdDate!));
  }

  void endLoginSession({required bool keepsMessages}) {
    _loginSession++;
    if (keepsMessages) return;
    _messagesByRoomId.clear();
    _sentAfterById.clear();
    _isAccepting = false;
  }
}
