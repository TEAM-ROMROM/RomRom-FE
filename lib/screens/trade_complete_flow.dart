import 'package:flutter/material.dart';
import 'package:romrom_fe/models/apis/objects/item.dart';
import 'package:romrom_fe/models/trade_complete_partner_selection.dart';
import 'package:romrom_fe/screens/chat_room_screen.dart';
import 'package:romrom_fe/screens/trade_complete_partner_select_screen.dart';
import 'package:romrom_fe/utils/common_utils.dart';

/// 교환 완료 처리(등록 탭·물품 상세 공용): 상대 선택 > 채팅방에서 교환 완료 요청 또는 앱 밖 교환
/// 반환 true: 채팅방에 다녀옴 (상태가 바뀌었을 수 있음)
Future<bool> completeItemTrade(
  BuildContext context, {
  required Item item,
  required Future<void> Function() onCompletedOutsideApp,
}) async {
  final selection = await context.navigateTo<TradeCompletePartnerSelection>(
    screen: TradeCompletePartnerSelectScreen(item: item),
  );
  if (!context.mounted || selection == null) return false;

  final chatRoomId = selection.chatRoomId;
  if (chatRoomId == null) {
    await onCompletedOutsideApp();
    return false;
  }
  await context.navigateTo(screen: ChatRoomScreen(chatRoomId: chatRoomId, autoTriggerExchangeRequest: true));
  return true;
}
