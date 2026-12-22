import 'package:flutter_test/flutter_test.dart';
import 'package:romrom_fe/enums/message_type.dart';
import 'package:romrom_fe/models/apis/objects/chat_message.dart';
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
}
