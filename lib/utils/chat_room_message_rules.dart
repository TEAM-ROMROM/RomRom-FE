// lib/utils/chat_room_message_rules.dart
// 채팅방 메시지 목록 판정·병합 순수 함수, 로컬 메시지 ID 생성 (목록은 reverse 정렬: index 0 = 최신)
import 'package:romrom_fe/enums/chat_message_send_status.dart';
import 'package:romrom_fe/enums/chat_recommended_action.dart';
import 'package:romrom_fe/enums/message_type.dart';
import 'package:romrom_fe/models/apis/objects/chat_message.dart';
import 'package:romrom_fe/models/apis/objects/chat_user_state.dart';
import 'package:romrom_fe/utils/date_time_display_utils.dart';

// 메시지 목록 한 페이지 크기 (진입·재연결 동기화·이전 메시지 페이징 공통)
const int chatMessagePageSize = 50;

// 낙관적 로컬 메시지 ID 접두어: 텍스트·사진·위치 / 업로드 중 사진 / WS 이미지 URL 보완 대기 / 교환 완료 요청
const String localMessageIdPrefix = 'local_';
const String uploadingMessageIdPrefix = 'uploading_';
const String webSocketImageMessageIdPrefix = 'ws_img_';
const String localTradeRequestIdPrefix = 'local_trade_request_';

// 같은 마이크로초 안 연속 생성 시 ID 충돌 방지 순번
int _localMessageIdSequence = 0;

/// 낙관적 로컬 메시지 ID 생성: {접두어}{마이크로초}_{순번}
String buildLocalMessageId({required String prefix}) {
  _localMessageIdSequence++;
  return '$prefix${DateTime.now().microsecondsSinceEpoch}_$_localMessageIdSequence';
}

/// 내 메시지 전송 상태 판정 (실패 목록 > 서버 응답 대기 목록 > 그 외 전송 완료)
ChatMessageSendStatus resolveMessageSendStatus({
  required String? messageId,
  required Set<String> pendingLocalMessageIds,
  required Set<String> failedLocalMessageIds,
}) {
  if (messageId == null) return ChatMessageSendStatus.sent;
  if (failedLocalMessageIds.contains(messageId)) return ChatMessageSendStatus.failed;
  if (pendingLocalMessageIds.contains(messageId)) return ChatMessageSendStatus.sending;
  return ChatMessageSendStatus.sent;
}

/// 이전 페이지 메시지 > 목록 뒤(오래된 쪽)에 붙임 (이미 있는 ID 제외, 기존 순서 유지 > 역순 목록 스크롤 위치 유지)
List<ChatMessage> appendOlderMessages({required List<ChatMessage> current, required List<ChatMessage> olderMessages}) {
  final existingIds = <String>{
    for (final message in current)
      if (message.chatMessageId != null) message.chatMessageId!,
  };
  final unseenOlderMessages = olderMessages.where(
    (message) => message.chatMessageId == null || !existingIds.contains(message.chatMessageId),
  );
  return [...current, ...unseenOlderMessages];
}

/// 서버 확인 전 화면 전용 메시지 ID인지 (낙관적 전송·업로드 중·WS 이미지 임시·교환 요청 임시)
bool isLocalOptimisticMessageId(String? id) =>
    id != null &&
    (id.startsWith(localMessageIdPrefix) ||
        id.startsWith(uploadingMessageIdPrefix) ||
        id.startsWith(webSocketImageMessageIdPrefix) ||
        id.startsWith(localTradeRequestIdPrefix));

/// 끊긴 동안 쌓인 메시지 조회: 최신 페이지부터, 페이지의 가장 오래된 메시지가 화면에 있는 것일 때까지
/// (화면에 서버 메시지가 없으면 첫 페이지만, 마지막 페이지에서 멈춤, 도중 실패는 예외 > 다음 재연결에 재시도)
Future<List<ChatMessage>> fetchMessagesSinceDisplayed({
  required Set<String> displayedMessageIds,
  required Future<({List<ChatMessage> messages, bool isLastPage})> Function(int pageNumber) fetchPage,
}) async {
  final fetched = <ChatMessage>[];
  for (var pageNumber = 0; ; pageNumber++) {
    final page = await fetchPage(pageNumber);
    fetched.addAll(page.messages);
    final isConnected = page.messages.isNotEmpty && displayedMessageIds.contains(page.messages.last.chatMessageId);
    if (displayedMessageIds.isEmpty || isConnected || page.isLastPage || page.messages.isEmpty) return fetched;
  }
}

/// 재연결 동기화용 메시지 병합 (순수 함수, 테스트 대상).
///
/// [current]는 화면의 현재 목록(reverse 정렬: index 0 = 최신).
/// [serverMessages]는 getChatMessages 재조회 결과.
///
/// 규칙:
/// - 서버 메시지 중 [current]에 chatMessageId가 없는 것만 추가
/// - 이미 있으면 서버 버전으로 교체 (시각 등 교정)
/// - 낙관적 로컬 메시지(id가 'local_'/'uploading_'/'ws_img_'/'local_trade_request_' 접두)는 서버에 없어도 보존
/// - 단, 교환 요청 임시 카드는 같은 발신자의 새 서버 요청 카드가 오면 제거 (카드 중복 방지)
/// - 결과는 createdDate 내림차순(최신 먼저), null은 맨 뒤
List<ChatMessage> mergeServerMessages({required List<ChatMessage> current, required List<ChatMessage> serverMessages}) {
  final serverById = <String, ChatMessage>{
    for (final m in serverMessages)
      if (m.chatMessageId != null) m.chatMessageId!: m,
  };

  // 화면에 없던 서버 교환 요청의 발신자
  final currentIds = {for (final m in current) m.chatMessageId};
  final newTradeRequestSenderIds = {
    for (final m in serverMessages)
      if (m.type == MessageType.tradeCompleteRequest && !currentIds.contains(m.chatMessageId)) m.senderId,
  };

  final merged = <ChatMessage>[];

  // 1) 현재 목록 순회: 서버에 있으면 서버 버전으로 교체, 낙관적 로컬은 보존, 그 외 유지
  final keptIds = <String>{};
  for (final m in current) {
    final id = m.chatMessageId;
    if (id != null && serverById.containsKey(id)) {
      merged.add(serverById[id]!);
      keptIds.add(id);
    } else if (id != null &&
        id.startsWith(localTradeRequestIdPrefix) &&
        newTradeRequestSenderIds.contains(m.senderId)) {
      continue;
    } else if (isLocalOptimisticMessageId(id)) {
      merged.add(m);
    } else if (id != null) {
      merged.add(m);
      keptIds.add(id);
    } else {
      merged.add(m);
    }
  }

  // 2) 서버 메시지 중 아직 추가되지 않은 것 추가
  for (final m in serverMessages) {
    final id = m.chatMessageId;
    if (id != null && !keptIds.contains(id)) {
      merged.add(m);
      keptIds.add(id);
    }
  }

  // 3) createdDate 내림차순 정렬, null은 맨 뒤
  merged.sort((a, b) {
    final da = a.createdDate;
    final db = b.createdDate;
    if (da == null && db == null) return 0;
    if (da == null) return 1;
    if (db == null) return -1;
    return db.compareTo(da);
  });

  return merged;
}

/// [index]의 교환 완료 요청 활성 여부 (더 최신 메시지에 취소·거절·완료 없으면 활성, 거래 완료 방은 항상 비활성)
bool isActiveTradeRequestAt({required List<ChatMessage> messages, required int index, required bool isTradeCompleted}) {
  if (isTradeCompleted) return false;
  for (int newerIndex = 0; newerIndex < index; newerIndex++) {
    final newerType = messages[newerIndex].type;
    if (newerType == MessageType.tradeCompleteRequestCanceled ||
        newerType == MessageType.tradeCompleteRequestRejected ||
        newerType == MessageType.tradeCompleted) {
      return false;
    }
  }
  return true;
}

/// 가장 최근 교환 완료 요청이 아직 활성인지 여부
bool hasActiveTradeRequest({required List<ChatMessage> messages, required bool isTradeCompleted}) {
  final latestRequestIndex = messages.indexWhere((m) => m.type == MessageType.tradeCompleteRequest);
  return latestRequestIndex != -1 &&
      isActiveTradeRequestAt(messages: messages, index: latestRequestIndex, isTradeCompleted: isTradeCompleted);
}

/// 활성 교환 완료 요청의 발신자 ID (활성 요청 없으면 null)
String? findActiveTradeRequestSenderId({required List<ChatMessage> messages, required bool isTradeCompleted}) {
  final latestRequestIndex = messages.indexWhere((m) => m.type == MessageType.tradeCompleteRequest);
  if (latestRequestIndex == -1) return null;
  final isActive = isActiveTradeRequestAt(
    messages: messages,
    index: latestRequestIndex,
    isTradeCompleted: isTradeCompleted,
  );
  return isActive ? messages[latestRequestIndex].senderId : null;
}

/// AI 추천 행동 지금 실행 가능 여부 (불가하면 배너 미노출, 서버 추천 이후 로컬 상태 변화 대비)
/// 조건: 위치 > 입력 가능, 요청 > 입력 가능·미완료·활성 요청 없음, 취소 > 내 활성 요청, 거절·완료 > 상대 활성 요청
bool canPerformRecommendedAction({
  required ChatRecommendedAction action,
  required bool isInputDisabled,
  required bool isTradeCompleted,
  required bool isTradeActionPending,
  required String? activeTradeRequestSenderId,
  required String? myMemberId,
}) {
  final bool hasActiveTradeRequest = activeTradeRequestSenderId != null;
  final bool isMyActiveTradeRequest = hasActiveTradeRequest && activeTradeRequestSenderId == myMemberId;
  switch (action) {
    case ChatRecommendedAction.none:
      return false;
    case ChatRecommendedAction.sendLocation:
      return !isInputDisabled;
    case ChatRecommendedAction.requestTradeCompletion:
      return !isInputDisabled && !isTradeCompleted && !isTradeActionPending && !hasActiveTradeRequest;
    case ChatRecommendedAction.cancelTradeCompletionRequest:
      return !isTradeActionPending && isMyActiveTradeRequest;
    case ChatRecommendedAction.rejectTradeCompletionRequest:
    case ChatRecommendedAction.confirmTradeCompletion:
      return !isTradeActionPending && hasActiveTradeRequest && !isMyActiveTradeRequest;
  }
}

/// 상대방이 읽은 내 메시지 중 가장 최근 메시지 ID (읽음 상태 없으면 null)
/// 판정 2개: 상대 재실(isPresent) > 최신 내 메시지, 퇴장 > 퇴장 시각 이전에 보낸 최신 내 메시지 (서버 확인 전 로컬 메시지 제외)
String? findLastReadMyMessageId({
  required List<ChatMessage> messages,
  required String? myMemberId,
  required ChatUserState? opponentState,
}) {
  if (opponentState == null || myMemberId == null) return null;
  for (final message in messages) {
    if (message.senderId != myMemberId) continue;
    if (message.chatMessageId == null || isLocalOptimisticMessageId(message.chatMessageId)) continue;
    // WS 실시간 이벤트로 isPresent가 즉시 갱신되므로 그대로 신뢰
    // 잠금/백그라운드는 lifecycle observer가 isPresent=false로 갱신
    if (opponentState.isPresent) return message.chatMessageId;
    final sentAt = message.createdDate;
    final leftAt = opponentState.leftAt;
    if (sentAt != null && leftAt != null && !sentAt.isAfter(leftAt)) return message.chatMessageId;
  }
  return null;
}

/// [index] 메시지가 바로 이전(더 오래된) 메시지와 같은 발신자·같은 종류인지 (true면 좁은 간격)
bool isGroupedWithOlderMessage({required List<ChatMessage> messages, required int index}) {
  return index < messages.length - 1 &&
      messages[index].senderId == messages[index + 1].senderId &&
      messages[index].type == messages[index + 1].type;
}

/// [index] 메시지 시각 표시 여부 (최신 메시지, 또는 다음 메시지와 발신자·분 단위 시각이 다를 때)
bool shouldShowMessageTime({required List<ChatMessage> messages, required int index}) {
  return (index == 0) ||
      (index > 0 &&
          (messages[index].senderId != messages[index - 1].senderId ||
              !isSameMinute(messages[index].createdDate, messages[index - 1].createdDate)));
}

/// [index] 메시지 위 날짜 구분선 표시 여부 (가장 오래된 메시지, 또는 더 오래된 메시지와 로컬 날짜가 다를 때)
/// 시각 없는 메시지는 구분선 없음, 비교 상대도 시각 있는 가장 가까운 더 오래된 메시지
bool shouldShowDateDivider({required List<ChatMessage> messages, required int index}) {
  final createdDate = messages[index].createdDate;
  if (createdDate == null) return false;
  for (int olderIndex = index + 1; olderIndex < messages.length; olderIndex++) {
    final olderCreatedDate = messages[olderIndex].createdDate;
    if (olderCreatedDate != null) return !isSameLocalDate(createdDate, olderCreatedDate);
  }
  return true;
}

/// 서버 에코 + 낙관적 로컬 메시지 > 확정 메시지 (서버 값 우선, 빈 내용·빈 이미지·없는 좌표는 로컬 값 유지)
ChatMessage mergeServerEchoIntoLocalMessage({required ChatMessage localMessage, required ChatMessage serverMessage}) {
  return ChatMessage(
    chatRoomId: serverMessage.chatRoomId ?? localMessage.chatRoomId,
    chatMessageId: serverMessage.chatMessageId,
    senderId: serverMessage.senderId ?? localMessage.senderId,
    content: (serverMessage.content != null && serverMessage.content!.trim().isNotEmpty)
        ? serverMessage.content
        : localMessage.content,
    createdDate: serverMessage.createdDate ?? localMessage.createdDate,
    type: serverMessage.type ?? localMessage.type,
    imageUrls: (serverMessage.imageUrls != null && serverMessage.imageUrls!.isNotEmpty)
        ? serverMessage.imageUrls
        : localMessage.imageUrls,
    isProfanityDetected: serverMessage.isProfanityDetected,
    latitude: serverMessage.latitude ?? localMessage.latitude,
    longitude: serverMessage.longitude ?? localMessage.longitude,
  );
}

/// 이미지 주소 없는 WS 이미지 메시지 > 서버 이미지 메시지 교체 목록
/// 짝짓기 2단계: 같은 메시지 ID > 발신자별 순서 (ID 없이 온 메시지, 이미 화면에 있는 서버 메시지 제외 > 중복 말풍선 방지)
/// 결과: (대기 ID, 목록 index, 교체할 서버 메시지)
List<(String placeholderId, int index, ChatMessage replacement)> matchWebSocketImagePlaceholders({
  required List<ChatMessage> messages,
  required Set<String> placeholderIds,
  required List<ChatMessage> serverMessages,
}) {
  // 이미지 주소 있는 서버 이미지 메시지, 화면에 이미 표시된 서버 메시지 ID
  final serverImages = serverMessages
      .where((message) => message.type == MessageType.image && (message.imageUrls?.isNotEmpty ?? false))
      .toList();
  final displayedMessageIds = {
    for (final message in messages)
      if (message.chatMessageId != null && !placeholderIds.contains(message.chatMessageId)) message.chatMessageId!,
  };

  // 1단계: 같은 ID 교체 (서버 ID 그대로 둔 대기 메시지)
  final replacements = <(String, int, ChatMessage)>[];
  final usedServerMessageIds = <String>{};
  final unmatchedPlaceholdersBySender = <String, List<(String, int)>>{};
  for (int index = 0; index < messages.length; index++) {
    final id = messages[index].chatMessageId;
    if (id == null || !placeholderIds.contains(id)) continue;
    final sameIdServerImage = serverImages.where((message) => message.chatMessageId == id).firstOrNull;
    if (sameIdServerImage != null) {
      replacements.add((id, index, sameIdServerImage));
      usedServerMessageIds.add(id);
    } else {
      unmatchedPlaceholdersBySender.putIfAbsent(messages[index].senderId ?? '', () => []).add((id, index));
    }
  }

  // 2단계: 같은 발신자 안에서 순서대로 짝지음 (개수 적은 쪽까지, 표시·사용된 서버 메시지 제외)
  final remainingServerImagesBySender = <String, List<ChatMessage>>{};
  for (final message in serverImages) {
    final id = message.chatMessageId;
    if (id != null && (displayedMessageIds.contains(id) || usedServerMessageIds.contains(id))) continue;
    remainingServerImagesBySender.putIfAbsent(message.senderId ?? '', () => []).add(message);
  }
  for (final entry in unmatchedPlaceholdersBySender.entries) {
    final placeholders = entry.value;
    final senderServerImages = remainingServerImagesBySender[entry.key] ?? [];
    for (int order = 0; order < placeholders.length && order < senderServerImages.length; order++) {
      final (placeholderId, index) = placeholders[order];
      replacements.add((placeholderId, index, senderServerImages[order]));
    }
  }
  return replacements;
}
