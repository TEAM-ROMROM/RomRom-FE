import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:romrom_fe/enums/token_refresh_outcome.dart';
import 'package:romrom_fe/services/chat_reconnect_scheduler.dart';
import 'package:romrom_fe/services/chat_websocket_service.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';

/// 테스트용 STOMP 클라이언트: 실제 소켓 없이 활성화·비활성화·구독 기록
class _FakeStompClient extends StompClient {
  _FakeStompClient(StompConfig config) : super(config: config);

  bool isActivated = false;
  bool isDeactivated = false;
  // true > 닫힌 소켓 흉내 (구독 요청 시 StompBadStateException)
  bool isSocketClosed = false;
  // true > 끊긴 소켓에서 deactivate 가 던지는 상황 (#1046)
  bool isDeactivateFailing = false;
  final List<String> subscribedDestinations = [];

  @override
  void activate() => isActivated = true;

  @override
  void deactivate() {
    isDeactivated = true;
    if (isDeactivateFailing) throw StompBadStateException('no active connection');
  }

  @override
  StompUnsubscribe subscribe({
    required String destination,
    required StompFrameCallback callback,
    Map<String, String>? headers,
  }) {
    if (isSocketClosed) throw StompBadStateException('socket closed');
    subscribedDestinations.add(destination);
    return ({Map<String, String>? unsubscribeHeaders}) {};
  }

  /// 서버 연결 성공 흉내 (config 콜백 호출)
  void simulateConnected() => config.onConnect(StompFrame(command: 'CONNECTED'));

  /// 연결 끊김 흉내
  void simulateDisconnected() => config.onDisconnect(StompFrame(command: 'DISCONNECT'));

  /// STOMP 에러 흉내 (토큰 만료 등 > 서비스가 재발급 후 재연결)
  void simulateStompError() => config.onStompError(StompFrame(command: 'ERROR'));

  /// 오류 없이 소켓 닫힘 흉내 (망 전환·앱 복귀·서버 재배포, onDisconnect 호출 없음)
  void simulateSocketClosedSilently() {
    isSocketClosed = true;
    config.onWebSocketDone();
  }

  /// 소켓 연결 실패 흉내 (handshake 거절, 서버 중단)
  void simulateSocketError() => config.onWebSocketError('refused');

  /// 자동 재연결 성공 흉내 (같은 클라이언트)
  void simulateReconnected() {
    isSocketClosed = false;
    simulateConnected();
  }
}

/// 웹소켓 회원 단위 연결 검증: 같은 회원 재사용, 회원 변경 시 이전 연결·구독 정리 후 새 토큰으로 연결, 이전 클라이언트 늦은 콜백 무시, 오류 없이 닫힌 소켓 재연결
void main() {
  late String currentMemberId;
  late String currentAccessToken;
  late List<_FakeStompClient> createdClients;
  late ChatWebSocketService webSocketService;
  late bool isTokenRefreshSuccessful;

  setUp(() {
    isTokenRefreshSuccessful = true;
    currentMemberId = 'member-a';
    currentAccessToken = 'token-a';
    createdClients = [];
    webSocketService = ChatWebSocketService.forTesting(
      readAccessToken: () async => currentAccessToken,
      readCurrentMemberId: () async => currentMemberId,
      refreshAccessToken: () async =>
          isTokenRefreshSuccessful ? TokenRefreshOutcome.success : TokenRefreshOutcome.rejected,
      reconnectDelayOf: (_) => Duration.zero,
      createStompClient: (config) {
        final client = _FakeStompClient(config);
        createdClients.add(client);
        return client;
      },
    );
  });

  test('같은 회원 connect 두 번 > 클라이언트 1개 유지', () async {
    await webSocketService.connect();
    createdClients.single.simulateConnected();
    await webSocketService.connect();

    expect(createdClients, hasLength(1));
    expect(createdClients.single.isActivated, isTrue);
    expect(webSocketService.isConnected, isTrue);
  });

  test('동시 connect 여러 건 > 클라이언트 1개', () async {
    await Future.wait([webSocketService.connect(), webSocketService.connect(), webSocketService.connect()]);

    expect(createdClients, hasLength(1));
  });

  test('다른 회원으로 connect > 이전 클라이언트 비활성화, 이전 구독 스트림 종료, 새 토큰으로 새 클라이언트', () async {
    await webSocketService.connect();
    createdClients.first.simulateConnected();
    var isPreviousRoomStreamDone = false;
    webSocketService.subscribeToChatRoom('room-of-a').listen((_) {}, onDone: () => isPreviousRoomStreamDone = true);

    currentMemberId = 'member-b';
    currentAccessToken = 'token-b';
    await webSocketService.connect();
    await Future<void>.delayed(Duration.zero);

    expect(createdClients, hasLength(2));
    expect(createdClients.first.isDeactivated, isTrue);
    expect(isPreviousRoomStreamDone, isTrue);
    expect(createdClients.last.config.stompConnectHeaders?['Authorization'], 'Bearer token-b');
    expect(webSocketService.isConnected, isFalse, reason: '새 연결 CONNECTED 전');
  });

  test('회원 변경 후 이전 클라이언트의 늦은 끊김 콜백 > 새 연결 상태에 영향 없음', () async {
    await webSocketService.connect();
    final previousClient = createdClients.first..simulateConnected();

    currentMemberId = 'member-b';
    await webSocketService.connect();
    createdClients.last.simulateConnected();
    previousClient.simulateDisconnected();

    expect(webSocketService.isConnected, isTrue);
  });

  test('회원 변경 후 첫 연결 > 재연결 신호 없음, 새 회원 구독만 재구독', () async {
    await webSocketService.connect();
    createdClients.first.simulateConnected();
    webSocketService.subscribeToChatRoom('room-of-a');
    var reconnectSignalCount = 0;
    webSocketService.onReconnected.listen((_) => reconnectSignalCount++);

    currentMemberId = 'member-b';
    await webSocketService.connect();
    webSocketService.subscribeToChatRoom('room-of-b');
    createdClients.last.simulateConnected();
    await Future<void>.delayed(Duration.zero);

    expect(reconnectSignalCount, 0);
    expect(createdClients.last.subscribedDestinations, ['/sub/chat.room.room-of-b']);
  });

  test('disconnect 후 같은 방 재구독 > 해제 1회로 완전 해제 (참조 카운트 초기화)', () async {
    await webSocketService.connect();
    createdClients.first.simulateConnected();
    webSocketService.subscribeToChatRoom('room-1');
    await webSocketService.disconnect();

    var isRoomStreamDone = false;
    webSocketService.subscribeToChatRoom('room-1').listen((_) {}, onDone: () => isRoomStreamDone = true);
    webSocketService.unsubscribeFromChatRoom('room-1');
    await Future<void>.delayed(Duration.zero);

    expect(isRoomStreamDone, isTrue);
  });

  test('disconnect 연속 2회 (로그아웃 + 세션 종료 정리) > 오류 없음, 이후 connect는 새 클라이언트', () async {
    await webSocketService.connect();
    createdClients.first.simulateConnected();
    webSocketService.subscribeToChatRoom('room-1');

    await webSocketService.disconnect();
    await webSocketService.disconnect();
    await webSocketService.connect();

    expect(webSocketService.isConnected, isFalse);
    expect(createdClients.length, 2);
    expect(createdClients.first.isDeactivated, isTrue);
  });

  test('토큰 재발급 실패로 클라이언트가 비워진 뒤 다른 회원 connect > 이전 회원 구독 정리', () async {
    await webSocketService.connect();
    createdClients.first.simulateConnected();
    var isPreviousRoomStreamDone = false;
    webSocketService.subscribeToChatRoom('room-of-a').listen((_) {}, onDone: () => isPreviousRoomStreamDone = true);

    isTokenRefreshSuccessful = false;
    createdClients.first.simulateStompError();
    await pumpEventQueue();
    expect(createdClients, hasLength(1), reason: '재발급 실패 > 재연결 안 함');

    currentMemberId = 'member-b';
    await webSocketService.connect();
    createdClients.last.simulateConnected();
    await pumpEventQueue();

    expect(isPreviousRoomStreamDone, isTrue);
    expect(createdClients.last.subscribedDestinations, isEmpty, reason: '이전 회원 방 재구독 안 함');
  });

  test('토큰 재발급 성공 > 같은 회원 구독 유지한 채 새 클라이언트로 재연결', () async {
    await webSocketService.connect();
    createdClients.first.simulateConnected();
    webSocketService.subscribeToChatRoom('room-1');

    createdClients.first.simulateStompError();
    await pumpEventQueue();
    createdClients.last.simulateConnected();

    expect(createdClients, hasLength(2));
    expect(createdClients.first.isDeactivated, isTrue);
    expect(createdClients.last.subscribedDestinations, ['/sub/chat.room.room-1']);
  });

  test('disconnect 정리 도중 새 구독 > 정리 대상에서 빠지고 다음 연결 때 구독', () async {
    await webSocketService.connect();
    createdClients.first.simulateConnected();
    webSocketService.subscribeToChatRoom('room-old').listen((_) {});
    webSocketService.subscribeToReadEvents('room-old').listen((_) {});

    final disconnecting = webSocketService.disconnect();
    var isNewRoomStreamDone = false;
    webSocketService.subscribeToChatRoom('room-new').listen((_) {}, onDone: () => isNewRoomStreamDone = true);
    await disconnecting;

    await webSocketService.connect();
    createdClients.last.simulateConnected();
    await pumpEventQueue();

    expect(isNewRoomStreamDone, isFalse);
    expect(createdClients.last.subscribedDestinations, ['/sub/chat.room.room-new']);
  });

  group('소켓이 오류 없이 닫힘 (#984)', () {
    test('닫힘 > 미연결 표시, 그 사이 채팅방 진입 구독은 예외 없이 보류 > 자동 재연결 시 구독', () async {
      await webSocketService.connect();
      final client = createdClients.single..simulateConnected();

      client.simulateSocketClosedSilently();
      expect(webSocketService.isConnected, isFalse);

      expect(() => webSocketService.subscribeToChatRoom('room-1'), returnsNormally);
      expect(client.subscribedDestinations, isEmpty);

      client.simulateReconnected();
      expect(webSocketService.isConnected, isTrue);
      expect(client.subscribedDestinations, ['/sub/chat.room.room-1']);
      expect(createdClients, hasLength(1), reason: '동기 콜백만 > 재연결 예약 전');
    });

    test('닫힘 감지 전 구독 실패 (StompBadStateException) > 예외 없이 미연결 표시, 재연결 시 구독', () async {
      await webSocketService.connect();
      final client = createdClients.single..simulateConnected();
      client.isSocketClosed = true;

      expect(() => webSocketService.subscribeToChatRoom('room-1'), returnsNormally);
      expect(() => webSocketService.subscribeToReadEvents('room-1'), returnsNormally);
      expect(webSocketService.isConnected, isFalse);

      client.simulateReconnected();
      expect(client.subscribedDestinations, containsAll(['/sub/chat.room.room-1', '/sub/chat.read.room-1']));
    });

    test('닫힘 상태 메시지 전송 > 연결 안 됨 예외 (호출부 전송 실패 처리)', () async {
      await webSocketService.connect();
      createdClients.single
        ..simulateConnected()
        ..simulateSocketClosedSilently();

      expect(() => webSocketService.sendMessage(chatRoomId: 'room-1', content: '안녕'), throwsException);
    });

    test('waitUntilConnected > 연결 상태면 즉시, 아니면 다음 CONNECTED에 완료', () async {
      await webSocketService.connect();
      var isWaitCompleted = false;
      unawaited(webSocketService.waitUntilConnected().then((_) => isWaitCompleted = true));
      await pumpEventQueue();
      expect(isWaitCompleted, isFalse);

      createdClients.single.simulateConnected();
      await pumpEventQueue();
      expect(isWaitCompleted, isTrue);
      await expectLater(webSocketService.waitUntilConnected(), completes);
    });

    test('connectionStatus > 연결·닫힘·재연결마다 값 변화만 알림 (채팅방 연결 중 표시 원본)', () async {
      final connectionHistory = <bool>[];
      void recordConnectionStatus() => connectionHistory.add(webSocketService.connectionStatus.value);
      webSocketService.connectionStatus.addListener(recordConnectionStatus);
      addTearDown(() => webSocketService.connectionStatus.removeListener(recordConnectionStatus));

      await webSocketService.connect();
      final client = createdClients.single..simulateConnected();
      client
        ..simulateSocketClosedSilently()
        ..simulateDisconnected()
        ..simulateReconnected();

      expect(connectionHistory, [true, false, true], reason: '같은 값(닫힘 후 끊김)은 다시 알리지 않음');
      expect(webSocketService.connectionStatus.value, webSocketService.isConnected);
    });
  });

  group('끊김 뒤 재연결 (#1046)', () {
    test('STOMP 오류 + deactivate 예외 > 새 클라이언트로 재연결, 구독 복구, 재연결 신호 1번', () async {
      await webSocketService.connect();
      createdClients.first.simulateConnected();
      webSocketService.subscribeToChatRoom('room-1');
      var reconnectSignalCount = 0;
      webSocketService.onReconnected.listen((_) => reconnectSignalCount++);

      createdClients.first
        ..isDeactivateFailing = true
        ..simulateStompError();
      await pumpEventQueue();
      createdClients.last.simulateConnected();
      await pumpEventQueue();

      expect(createdClients, hasLength(2));
      expect(createdClients.last.subscribedDestinations, ['/sub/chat.room.room-1']);
      expect(webSocketService.isConnected, isTrue);
      expect(reconnectSignalCount, 1);
    });

    test('STOMP 오류, 소켓 오류, 소켓 닫힘이 겹침 > 재연결 1번', () async {
      await webSocketService.connect();
      createdClients.first
        ..simulateConnected()
        ..simulateStompError()
        ..simulateSocketError()
        ..simulateSocketClosedSilently();
      await pumpEventQueue();

      expect(createdClients, hasLength(2));
    });

    test('새 클라이언트도 실패 > 다시 시도, 이전 클라이언트 늦은 신호는 무시', () async {
      await webSocketService.connect();
      createdClients.first
        ..simulateConnected()
        ..simulateSocketClosedSilently();
      await pumpEventQueue();
      createdClients.first.simulateSocketError();
      await pumpEventQueue();
      expect(createdClients, hasLength(2), reason: '버린 클라이언트의 신호');

      createdClients.last.simulateSocketError();
      await pumpEventQueue();
      expect(createdClients, hasLength(3));
    });

    test('연속 실패 3번째 시도 > 토큰 재발급 후 새 토큰으로 연결', () async {
      await webSocketService.connect();
      createdClients.first
        ..simulateConnected()
        ..simulateSocketClosedSilently();
      for (var failureCount = 0; failureCount < 2; failureCount++) {
        await pumpEventQueue();
        currentAccessToken = 'token-renewed';
        createdClients.last.simulateSocketError();
      }
      await pumpEventQueue();

      expect(createdClients, hasLength(4));
      expect(createdClients.last.config.stompConnectHeaders?['Authorization'], 'Bearer token-renewed');
    });

    test('재연결 대기 중 로그아웃 > 새 클라이언트 없음', () async {
      await webSocketService.connect();
      createdClients.first
        ..simulateConnected()
        ..simulateSocketClosedSilently();
      await webSocketService.disconnect();
      await pumpEventQueue();
      await webSocketService.reconnectNow();

      expect(createdClients, hasLength(1));
    });

    test('앱 복귀 reconnectNow > 끊긴 상태면 바로 새 클라이언트, 연결 상태면 그대로', () async {
      await webSocketService.connect();
      createdClients.first.simulateConnected();
      await webSocketService.reconnectNow();
      expect(createdClients, hasLength(1));

      createdClients.first.simulateSocketClosedSilently();
      await webSocketService.reconnectNow();
      expect(createdClients, hasLength(2));
    });

    test('대기 시간 1, 2, 4, 8, 16초 > 이후 30초', () {
      final delays = [for (var attempt = 1; attempt <= 7; attempt++) ChatReconnectScheduler.backoffDelayOf(attempt)];

      expect(delays.map((delay) => delay.inSeconds), [1, 2, 4, 8, 16, 30, 30]);
    });
  });
}
