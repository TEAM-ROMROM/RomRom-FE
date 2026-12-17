import 'dart:async';
import 'dart:math';

/// 채팅 재연결 예약: 한 번에 1개, 대기 1·2·4·8·16초 > 이후 30초 (#1046)
/// 끊김 신호 여러 개(STOMP 오류, 소켓 오류, 소켓 닫힘)가 겹쳐도 시도는 1번
class ChatReconnectScheduler {
  ChatReconnectScheduler({required Future<void> Function(int attemptCount) reconnect, Duration Function(int)? delayOf})
    : _reconnect = reconnect,
      _delayOf = delayOf ?? backoffDelayOf;

  // 재연결 대기 상한 (초)
  static const int maximumDelaySeconds = 30;

  /// 시도 순번(1부터) > 대기 시간
  static Duration backoffDelayOf(int attemptCount) =>
      Duration(seconds: min(1 << min(attemptCount - 1, 5), maximumDelaySeconds));

  final Future<void> Function(int attemptCount) _reconnect;
  final Duration Function(int attemptCount) _delayOf;

  Timer? _timer;
  int _attemptCount = 0;
  bool _isRunning = false;
  // 시도 중에 들어온 끊김 신호 > 시도 끝나고 다시 예약
  bool _isRequestedWhileRunning = false;
  // cancel 마다 증가 > 취소 전 시도의 뒤처리 무시
  int _generation = 0;

  bool get isWaiting => _timer != null;

  /// 끊김 신호: 예약이 없으면 다음 대기 시간 뒤 시도
  void schedule() {
    if (_isRunning) {
      _isRequestedWhileRunning = true;
      return;
    }
    if (_timer != null) return;
    _attemptCount++;
    _timer = Timer(_delayOf(_attemptCount), () => unawaited(_run()));
  }

  /// 대기 건너뛰고 바로 시도 (앱 복귀, 채팅 화면 진입)
  Future<void> runNow() async {
    if (_isRunning) return;
    _timer?.cancel();
    _attemptCount = 1;
    await _run();
  }

  /// 연결 성공: 대기 시간 처음부터
  void reset() {
    _timer?.cancel();
    _timer = null;
    _attemptCount = 0;
    _isRequestedWhileRunning = false;
  }

  /// 로그아웃: 예약 취소, 진행 중 시도의 재예약도 버림
  void cancel() {
    _generation++;
    _isRunning = false;
    reset();
  }

  Future<void> _run() async {
    final generation = _generation;
    _timer = null;
    _isRunning = true;
    try {
      await _reconnect(_attemptCount);
    } catch (_) {
      _isRequestedWhileRunning = true;
    }
    if (generation != _generation) return;
    _isRunning = false;
    if (!_isRequestedWhileRunning) return;
    _isRequestedWhileRunning = false;
    schedule();
  }
}
