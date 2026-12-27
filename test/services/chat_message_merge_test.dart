import 'package:flutter_test/flutter_test.dart';
import 'package:romrom_fe/enums/message_type.dart';
import 'package:romrom_fe/models/apis/objects/chat_message.dart';
import 'package:romrom_fe/services/chat_unsent_message_store.dart';
import 'package:romrom_fe/utils/chat_message_send_rules.dart';
import 'package:romrom_fe/utils/chat_room_message_rules.dart';

void main() {
  // mergeServerMessages: reverse 정렬(index 0 = 최신) 목록 기준.
  // - 서버 메시지 중 현재 목록에 없는 것만 추가
  // - 이미 있으면 서버 버전으로 교체
  // - 낙관적 로컬 메시지(id가 'local_'/'uploading_' 접두)는 보존
  group('mergeServerMessages', () {
    ChatMessage msg(String? id, String content, int epochMs, {String? sender}) => ChatMessage(
      chatRoomId: 'room1',
      chatMessageId: id,
      senderId: sender ?? 'me',
      content: content,
      type: MessageType.text,
      createdDate: DateTime.fromMillisecondsSinceEpoch(epochMs),
    );

    test('중복 ID는 추가하지 않고 서버 버전으로 교체한다', () {
      final current = [msg('s1', 'old', 1000)];
      final server = [msg('s1', 'new', 1500)];

      final result = mergeServerMessages(current: current, serverMessages: server);

      expect(result.length, 1);
      expect(result.first.content, 'new');
      expect(result.first.createdDate, DateTime.fromMillisecondsSinceEpoch(1500));
    });

    test('낙관적 로컬 메시지는 보존한다', () {
      final current = [msg('local_123', '보내는중', 3000), msg('s1', 'a', 1000)];
      final server = [msg('s1', 'a', 1000)];

      final result = mergeServerMessages(current: current, serverMessages: server);

      expect(result.any((m) => m.chatMessageId == 'local_123'), isTrue);
    });
  });

  test('로그아웃 > 재로그인 뒤 방을 열면 못 보낸 글 보관이 다시 켜진다', () {
    final store = ChatUnsentMessageStore.instance;
    store.endLoginSession(keepsMessages: false);

    expect(store.openRoom('room', memberId: 'me'), isEmpty);
    final sentAt = DateTime(2026, 12, 26, 14);
    store.add('room', [ChatMessage(chatMessageId: 'local_1', senderId: 'me', createdDate: sentAt)]);

    expect(store.openRoom('room', memberId: 'me').length, 1);
    expect(store.take('room', memberId: 'me').length, 1);
  });

  test('전달 확인: 기기 시계와 무관, 보낼 때 알던 서버 메시지 이후만 후보 (#1149)', () {
    ChatMessage text(String id, DateTime createdDate) => ChatMessage(
      chatRoomId: 'room',
      chatMessageId: id,
      senderId: 'me',
      content: '네',
      type: MessageType.text,
      createdDate: createdDate,
    );
    final sentAfter = DateTime(2026, 1, 1, 12);
    // 기기 시계가 1시간 빠른 상태로 만든 로컬 메시지
    final unsent = text('local_1', sentAfter.add(const Duration(hours: 1)));
    List<ChatMessage> undelivered(ChatMessage server) => findUndeliveredMessages(
      unsentMessages: [unsent],
      serverMessages: [server],
      myMemberId: 'me',
      sentAfterById: {'local_1': sentAfter},
    );

    expect(undelivered(text('new', sentAfter.add(const Duration(seconds: 3)))), isEmpty);
    expect(undelivered(text('old', sentAfter)), [unsent]);
  });
}
