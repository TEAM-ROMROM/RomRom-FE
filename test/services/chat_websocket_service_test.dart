import 'package:flutter_test/flutter_test.dart';
import 'package:romrom_fe/enums/token_refresh_outcome.dart';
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
  });
}
