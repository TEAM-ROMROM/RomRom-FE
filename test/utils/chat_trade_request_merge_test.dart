import 'package:flutter_test/flutter_test.dart';
import 'package:romrom_fe/enums/message_type.dart';
import 'package:romrom_fe/models/apis/objects/chat_message.dart';
import 'package:romrom_fe/utils/chat_room_message_rules.dart';

ChatMessage _request(String id, String senderId) =>
    ChatMessage(chatMessageId: id, senderId: senderId, type: MessageType.tradeCompleteRequest);

void main() {
  final local = _request('${localTradeRequestIdPrefix}1', 'me');

  List<String?> mergedIds(List<ChatMessage> current, List<ChatMessage> server) =>
      mergeServerMessages(current: current, serverMessages: server).map((m) => m.chatMessageId).toList();

  test('같은 발신자의 새 서버 요청 > 1개만 남음', () {
    expect(mergedIds([local], [_request('s1', 'me')]), ['s1']);
  });

  test('다른 발신자의 요청 > 임시 카드 유지', () {
    expect(mergedIds([local], [_request('s1', 'other')]), containsAll([local.chatMessageId, 's1']));
  });

  test('화면에 있던 서버 요청 > 임시 카드 유지', () {
    final old = _request('s0', 'me');
    expect(mergedIds([local, old], [old]), containsAll([local.chatMessageId, 's0']));
  });
}
