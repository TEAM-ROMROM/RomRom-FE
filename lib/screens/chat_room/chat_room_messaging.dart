// 채팅방 메시지 송수신: 수신 반영(중복·낙관적 교체), 텍스트·사진·위치 전송(전송 중·실패·다시 보내기), WS 이미지 보완, 재연결 동기화
part of '../chat_room_screen.dart';

// WS 이미지 URL 일괄 조회 대기 시간 (연속 수신 묶음)
const Duration _wsImageFetchBatchDelay = Duration(milliseconds: 500);
// 서버 에코 대기 시간 (초과 시 전송 실패 표시)
const Duration _sendEchoTimeout = Duration(seconds: 10);

// 전달 확인용으로 거슬러 조회할 최대 페이지 (50건씩)
const int _maxDeliveryLookupPages = 20;
const String _imageMessageContent = '사진을 보냈습니다.';
const String _sendFailedMessage = '메시지를 보내지 못했어요. 연결 상태를 확인해 주세요.';

mixin _ChatRoomMessaging on _ChatRoomScreenStateFields, _ChatRoomScrollToBottom {
  /// 재연결 시 호출: 서버 최신 메시지 재조회 > 서버에 이미 저장된 내 로컬 메시지 정리 > 주소 대기 이미지 교체 > 유실분 병합
  Future<void> _resyncMessages() async {
    if (!mounted) return;
    if (_isResyncing) {
      _isResyncRequestedAgain = true;
      return;
    }
    _isResyncing = true;
    try {
      // 화면에 이미 있는 서버 메시지 (서버 확인 전 로컬 메시지 제외)
      final displayedMessageIds = {
        for (final message in _messages)
          if (message.chatMessageId != null && !isLocalOptimisticMessageId(message.chatMessageId))
            message.chatMessageId!,
      };
      ChatActionRecommendation? latestRecommendation;
      // 놓친 메시지가 한 페이지를 넘어도 빈틈 없이 조회
      final serverMessages = await fetchMessagesSinceDisplayed(
        displayedMessageIds: displayedMessageIds,
        fetchPage: (pageNumber) async {
          final response = await _chatRepository.getChatMessages(
            chatRoomId: widget.chatRoomId,
            pageNumber: pageNumber,
            pageSize: chatMessagePageSize,
          );
          if (pageNumber == 0) latestRecommendation = response.latestRecommendation;
          return (
            messages: response.messages?.content ?? const <ChatMessage>[],
            isLastPage: response.messages?.last ?? true,
          );
        },
      );
      if (!mounted) return;
      // 끊김 중 실패로 표시됐지만 실제로는 전달된 메시지 (서버 버전만 남김, 이미 표시된 서버 메시지는 후보 제외)
      final confirmedLocalIds = findPendingLocalIdsConfirmedByServer(
        pendingLocalMessages: _pendingLocalMessages,
        serverMessages: serverMessages,
        myMemberId: _myMemberId,
        displayedMessageIds: displayedMessageIds,
      );
      setState(() {
        confirmedLocalIds.forEach(_forgetLocalMessage);
        // 주소 보완 대기 이미지 먼저 교체 (ID 없이 온 대기 메시지 + 서버 원본 중복 표시 방지)
        _replaceWebSocketImagePlaceholders(serverMessages);
        _messages = mergeServerMessages(current: _messages, serverMessages: serverMessages);
        // 채운 페이지만큼 이전 메시지 조회 위치 이동
        _nextOlderMessagePageNumber = max(_nextOlderMessagePageNumber, serverMessages.length ~/ chatMessagePageSize);
      });
      // 단절 구간에 놓친 AI 추천 교정 (닫은 추천은 provider가 재노출 차단)
      ref.read(chatRecommendationProvider.notifier).applyServerRecommendation(widget.chatRoomId, latestRecommendation);
      debugPrint('[ChatRoom] 🔁 재연결 동기화 완료: 서버 ${serverMessages.length}건 병합');
    } catch (e) {
      // 백그라운드 동기화이므로 사용자에게 노출하지 않음. 다음 재연결 때 재시도.
      debugPrint('[ChatRoom] 재연결 동기화 실패(무시): $e');
    } finally {
      _isResyncing = false;
      if (_isResyncRequestedAgain) {
        _isResyncRequestedAgain = false;
        unawaited(_resyncMessages());
      }
    }
  }

  /// 수신 메시지 반영: 중복 무시 > 내 에코 처리(대기 로컬 확정·대체된 원래 메시지 흡수) > 새로 삽입
  /// 텍스트 전송 잠금은 전송 상태에서 계산 > 중복으로 무시돼도 잠김 없음
  /// 반환: 화면 목록 반영 여부 (중복·흡수 > false, 호출부 후속 처리 생략)
  bool _handleIncomingMessage(ChatMessage newMessage) {
    debugPrint('[ChatRoom] _handleIncomingMessage: type=${newMessage.type}, id=${newMessage.chatMessageId}');
    final newId = newMessage.chatMessageId;
    final isDuplicate = (newId != null) && _messages.any((m) => m.chatMessageId != null && m.chatMessageId == newId);
    if (isDuplicate) {
      debugPrint('[ChatRoom] 중복 메시지 수신 무시: chatMessageId=$newId');
      return false;
    }

    final echoDecision = resolveIncomingEcho(
      pendingLocalMessages: _pendingLocalMessages,
      supersededLocalMessages: _supersededLocalMessages,
      incomingMessage: newMessage,
      myMemberId: _myMemberId,
      receivedAt: DateTime.now(),
    );
    // 다시 보내기 전 원래 메시지의 늦은 에코: 재전송분이 이미 화면에 있어 표시하지 않음
    final absorbedSupersededLocalId = echoDecision.absorbedSupersededLocalId;
    if (absorbedSupersededLocalId != null) {
      _supersededLocalMessages.remove(absorbedSupersededLocalId);
      debugPrint('[ChatRoom] late echo of superseded message absorbed: $absorbedSupersededLocalId');
      return false;
    }

    // 대기 로컬 메시지 확정 (낙관적 말풍선 > 서버 메시지 교체, 실패 표시였어도 확정)
    final matchedLocalId = echoDecision.confirmedLocalId;
    if (matchedLocalId != null) {
      final localMessage = _pendingLocalMessages[matchedLocalId]!;
      _clearLocalSendState(matchedLocalId);
      final localIndex = _messages.indexWhere((m) => m.chatMessageId == localMessage.chatMessageId);
      final confirmedMessage = mergeServerEchoIntoLocalMessage(localMessage: localMessage, serverMessage: newMessage);
      if (localIndex != -1) {
        _messages[localIndex] = confirmedMessage;
      } else {
        _messages.insert(0, confirmedMessage);
      }
      return true;
    }

    // 교환 완료 요청 WS 에코 도착: 낙관적 로컬 메시지를 실제 서버 메시지로 교체
    if (newMessage.type == MessageType.tradeCompleteRequest && newMessage.senderId == _myMemberId) {
      final localId = _latestLocalTradeRequestId;
      if (localId != null) {
        _messages.removeWhere((m) => m.chatMessageId == localId);
        _latestLocalTradeRequestId = null;
        debugPrint('[ChatRoom] 교환 완료 요청 WS 에코 수신 → 로컬 임시 메시지 교체');
      }
    }

    // WebSocket 브로드캐스트에 imageUrls 미포함 시 REST API로 보완
    // 서버 ID 유지 (보완 실패 후 재연결 동기화가 같은 ID로 교체 > 중복 말풍선 방지), ID 없을 때만 임시 ID
    if (newMessage.type == MessageType.image && (newMessage.imageUrls == null || newMessage.imageUrls!.isEmpty)) {
      final placeholderId = newId ?? buildLocalMessageId(prefix: webSocketImageMessageIdPrefix);
      _messages.insert(0, newMessage.copyWith(chatMessageId: placeholderId));
      _pendingWsImageTempIds.add(placeholderId);
      _wsImageFetchTimer?.cancel();
      _wsImageFetchTimer = Timer(_wsImageFetchBatchDelay, _batchFetchWsImageUrls);
    } else {
      _messages.insert(0, newMessage);
    }
    return true;
  }

  /// 텍스트 전송: 소켓 전송 시도 > 즉시 실패면 입력 글 유지·안내 > 성공 시 전송 중 말풍선·입력창 비움
  void _sendMessage() {
    final content = _messageController.text.trim();
    if (content.isEmpty || _isSendingMessage || _isInputDisabled) return;

    final localMessage = _buildLocalMessage(type: MessageType.text, content: content);
    if (!_trySendOverWebSocket(localMessage)) {
      _showSendFailedSnackBar();
      return;
    }
    setState(() => _addLocalMessage(localMessage, isSent: true));
    _messageController.clear();
    _scrollToBottom();
  }

  /// 사진 메시지 전송 (입력창 글은 사진 설명으로 보내지 않고 그대로 둠)
  void _sendImage({required List<String> imageUrls}) {
    if (imageUrls.isEmpty || !mounted) return;
    _sendAttachmentMessage(
      _buildLocalMessage(type: MessageType.image, content: _imageMessageContent, imageUrls: imageUrls),
    );
  }

  /// 사진·위치 전송: 즉시 실패해도 실패 말풍선으로 남겨 다시 보내기 제공 (업로드·위치 선택 반복 방지)
  void _sendAttachmentMessage(ChatMessage localMessage) {
    final isSent = _trySendOverWebSocket(localMessage);
    setState(() => _addLocalMessage(localMessage, isSent: isSent));
    if (!isSent) _showSendFailedSnackBar();
    _scrollToBottom();
  }

  /// 실패 말풍선 다시 보내기: 서버에서 전달 여부 확인 > 전달됨이면 서버 버전 표시, 확인 불가면 보내지 않음
  /// > 새 로컬 ID·시각으로 맨 아래 재삽입. 원래 메시지는 대체 목록에 보관 > 늦게 온 에코 흡수
  Future<void> _retryFailedMessage(String localId) async {
    final failedMessage = _pendingLocalMessages[localId];
    if (failedMessage == null || _isInputDisabled || !_retryingLocalIds.add(localId)) return;
    try {
      final lookup = await _loadServerMessagesSince(_sentAfterByLocalId[localId]);
      // 확인 중 화면 이탈·에코 확정·삭제·방 상태 변경
      if (!mounted || !_pendingLocalMessages.containsKey(localId) || _isInputDisabled) return;
      if (!lookup.isComplete) {
        _showSendFailedSnackBar();
        return;
      }
      if (_isAlreadyDelivered(localId, failedMessage, lookup.messages)) {
        setState(() {
          _forgetLocalMessage(localId);
          _messages = mergeServerMessages(current: _messages, serverMessages: lookup.messages);
        });
        return;
      }
      _resendFailedMessage(localId, failedMessage);
    } finally {
      _retryingLocalIds.remove(localId);
    }
  }

  /// 화면에 아직 없는 서버 메시지 중 같은 것이 있는지
  bool _isAlreadyDelivered(String localId, ChatMessage failedMessage, List<ChatMessage> serverMessages) {
    final displayedMessageIds = {for (final message in _messages) message.chatMessageId};
    return findUndeliveredMessages(
      unsentMessages: [failedMessage],
      serverMessages: [
        for (final message in serverMessages)
          if (!displayedMessageIds.contains(message.chatMessageId)) message,
      ],
      myMemberId: _myMemberId,
      sentAfterById: {localId: _sentAfterByLocalId[localId]},
    ).isEmpty;
  }

  void _resendFailedMessage(String localId, ChatMessage failedMessage) {
    final retryMessage = failedMessage.copyWith(
      chatMessageId: buildLocalMessageId(prefix: localMessageIdPrefix),
      createdDate: DateTime.now(),
    );
    if (!_trySendOverWebSocket(retryMessage)) {
      _showSendFailedSnackBar();
      return;
    }
    setState(() {
      _forgetLocalMessage(localId);
      _rememberSupersededMessage(localId, failedMessage);
      _addLocalMessage(retryMessage, isSent: true);
    });
    _scrollToBottom();
  }

  /// 나갈 때 보관한 메시지 복원: 그 사이 서버에 저장된 것 제외 > 실패 표시 (다시 보내기·삭제)
  Future<void> _restoreUnsentMessages() async {
    final store = ChatUnsentMessageStore.instance;
    final storedMessages = store.openRoom(widget.chatRoomId, memberId: _myMemberId);
    if (storedMessages.isEmpty) return;
    final sentAfterById = {
      for (final message in storedMessages) message.chatMessageId!: store.sentAfter(message.chatMessageId!),
    };
    final sentAfterTimes = sentAfterById.values.nonNulls.toList()..sort();
    // 조회 중 화면을 나가도 잃지 않게 조회 뒤에 꺼냄
    final lookup = await _loadServerMessagesSince(
      sentAfterTimes.length == sentAfterById.length ? sentAfterTimes.first : null,
    );
    if (!mounted) return;
    final undeliveredMessages = findUndeliveredMessages(
      unsentMessages: store.take(widget.chatRoomId, memberId: _myMemberId),
      serverMessages: lookup.messages,
      myMemberId: _myMemberId,
      sentAfterById: sentAfterById,
    );
    setState(() {
      // 진입 때 잡은 안 읽음 구분선 유지 (_addLocalMessage 는 새 전송으로 보고 지움)
      final unreadDividerMessageId = _firstUnreadMessageId;
      for (final message in undeliveredMessages) {
        _sentAfterByLocalId[message.chatMessageId!] = sentAfterById[message.chatMessageId!];
        _addLocalMessage(message, isSent: false);
      }
      _firstUnreadMessageId = unreadDividerMessageId;
    });
  }

  /// 전달 확인용 서버 메시지: 최신 페이지부터 [sentAfter] 까지 (null = 방 전체)
  /// isComplete false = 조회 실패·상한 도달 > 전달 여부 판단 불가
  Future<({List<ChatMessage> messages, bool isComplete})> _loadServerMessagesSince(DateTime? sentAfter) async {
    var serverMessages = <ChatMessage>[];
    try {
      for (var pageNumber = 0; pageNumber < _maxDeliveryLookupPages; pageNumber++) {
        final response = await _chatRepository.getChatMessages(
          chatRoomId: widget.chatRoomId,
          pageNumber: pageNumber,
          pageSize: chatMessagePageSize,
        );
        serverMessages = appendOlderMessages(current: serverMessages, olderMessages: response.messages?.content ?? []);
        final oldestAt = serverMessages.lastOrNull?.createdDate;
        final isReached = sentAfter != null && oldestAt != null && !oldestAt.isAfter(sentAfter);
        if (isReached || (response.messages?.last ?? true)) return (messages: serverMessages, isComplete: true);
      }
    } catch (e) {
      debugPrint('[ChatRoom] 전달 확인 조회 실패: $e');
    }
    return (messages: serverMessages, isComplete: false);
  }

  /// 화면의 서버 확정 메시지 중 가장 최신 시각 (서버 시계)
  DateTime? _newestServerMessageTime() {
    final serverTimes = [
      for (final message in _messages)
        if (!isLocalOptimisticMessageId(message.chatMessageId)) ?message.createdDate,
    ]..sort();
    return serverTimes.lastOrNull;
  }

  /// 대체된 원래 메시지 보관 (에코 대기 한도 지난 것은 정리)
  void _rememberSupersededMessage(String localId, ChatMessage originalMessage) {
    final now = DateTime.now();
    _supersededLocalMessages.removeWhere(
      (_, message) => now.difference(message.createdDate ?? now) > pendingLocalMessageEchoWindow,
    );
    _supersededLocalMessages[localId] = originalMessage;
  }

  /// 실패 말풍선 삭제 (서버에 없는 메시지라 화면에서만 제거)
  void _deleteFailedMessage(String localId) {
    setState(() => _forgetLocalMessage(localId));
  }

  /// 낙관적 로컬 메시지 생성 (내 메시지, 현재 시각)
  ChatMessage _buildLocalMessage({
    required MessageType type,
    required String content,
    List<String>? imageUrls,
    double? latitude,
    double? longitude,
  }) {
    return ChatMessage(
      chatRoomId: widget.chatRoomId,
      chatMessageId: buildLocalMessageId(prefix: localMessageIdPrefix),
      senderId: _myMemberId,
      createdDate: DateTime.now(),
      content: content,
      type: type,
      imageUrls: imageUrls,
      latitude: latitude,
      longitude: longitude,
    );
  }

  /// 소켓 전송 시도 (미연결 등 즉시 실패면 false)
  bool _trySendOverWebSocket(ChatMessage message) {
    try {
      _wsService.sendMessage(
        chatRoomId: widget.chatRoomId,
        content: message.content ?? '',
        type: message.type ?? MessageType.text,
        imageUrls: message.imageUrls,
        latitude: message.latitude,
        longitude: message.longitude,
      );
      return true;
    } catch (e) {
      debugPrint('[ChatRoom] send failed immediately: $e');
      return false;
    }
  }

  /// 로컬 메시지 목록 추가 (setState 안에서 호출): 안 읽음 구분선 숨김 > 전송됨 > 에코 대기 타이머, 즉시 실패 > 실패 표시
  void _addLocalMessage(ChatMessage localMessage, {required bool isSent}) {
    final localId = localMessage.chatMessageId!;
    _firstUnreadMessageId = null;
    // 복원분은 처음 보낼 때 값을 유지
    _sentAfterByLocalId.putIfAbsent(localId, _newestServerMessageTime);
    _messages.insert(0, localMessage);
    _pendingLocalMessages[localId] = localMessage;
    if (isSent) {
      _sendEchoTimeoutTimers[localId] = Timer(_sendEchoTimeout, () => _markLocalMessageFailed(localId));
    } else {
      _failedLocalMessageIds.add(localId);
    }
  }

  /// 에코 대기 시간 초과 > 실패 표시 (그 사이 확정됐으면 무시)
  void _markLocalMessageFailed(String localId) {
    _sendEchoTimeoutTimers.remove(localId);
    if (!mounted || !_pendingLocalMessages.containsKey(localId)) return;
    setState(() => _failedLocalMessageIds.add(localId));
    _showSendFailedSnackBar();
  }

  /// 로컬 메시지 전송 추적 해제 (대기 목록·실패 표시·타이머)
  void _clearLocalSendState(String localId) {
    _pendingLocalMessages.remove(localId);
    _failedLocalMessageIds.remove(localId);
    _sendEchoTimeoutTimers.remove(localId)?.cancel();
  }

  /// 로컬 메시지 완전 제거 (전송 추적 해제 + 목록에서 삭제, setState 안에서 호출)
  void _forgetLocalMessage(String localId) {
    _clearLocalSendState(localId);
    _sentAfterByLocalId.remove(localId);
    _messages.removeWhere((message) => message.chatMessageId == localId);
  }

  void _showSendFailedSnackBar() {
    if (!mounted) return;
    CommonSnackBar.show(context: context, message: _sendFailedMessage, type: SnackBarType.error);
  }

  /// 이미지 주소 없는 WS 임시 메시지 > 최근 20건 재조회로 서버 이미지 메시지 교체
  Future<void> _batchFetchWsImageUrls() async {
    if (_pendingWsImageTempIds.isEmpty || !mounted) return;
    try {
      final response = await _chatRepository.getChatMessages(
        chatRoomId: widget.chatRoomId,
        pageNumber: 0,
        pageSize: 20,
      );
      if (!mounted) return;

      setState(() => _replaceWebSocketImagePlaceholders(response.messages?.content ?? []));
    } catch (e) {
      debugPrint('[ChatRoom] WebSocket 이미지 URL 일괄 보완 실패: $e');
    }
  }

  /// 주소 보완 대기 이미지 > 서버 이미지 메시지 교체 (setState 안에서 호출, 교체된 것은 대기 해제)
  void _replaceWebSocketImagePlaceholders(List<ChatMessage> serverMessages) {
    if (_pendingWsImageTempIds.isEmpty) return;
    final replacements = matchWebSocketImagePlaceholders(
      messages: _messages,
      placeholderIds: _pendingWsImageTempIds,
      serverMessages: serverMessages,
    );
    for (final (placeholderId, index, replacement) in replacements) {
      _messages[index] = replacement;
      _pendingWsImageTempIds.remove(placeholderId);
    }
  }

  /// 오류 > 사용자 안내 문구 스낵바 (mounted 확인은 호출부)
  void _showErrorSnackBar(Object error) {
    CommonSnackBar.show(context: context, message: ErrorUtils.getErrorMessage(error), type: SnackBarType.error);
  }
}
