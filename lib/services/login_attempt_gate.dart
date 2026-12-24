import 'dart:async';

import 'package:flutter/widgets.dart';

/// 로그인 시도 1건: 순번, 잠금 해제 여부
class LoginAttempt {
  LoginAttempt._(this._gate, this._sequence);

  final LoginAttemptGate _gate;
  final int _sequence;
  bool _isReleased = false;

  /// 결과를 기다리다 잠금을 푼 시도 (추가 로그인 창을 띄우지 않음)
  bool get isReleased => _isReleased;

  /// 인증 결과 도착: 후처리 권한 요청 (한 번에 1건만 true)
  bool claim() => _gate._claim(this);
}

/// 로그인 시도 관리: 중복 시작 차단, 늦은 결과 처리 (버튼 3개 공용)
class LoginAttemptGate {
  LoginAttemptGate({this.onClaimed});

  /// 후처리 시작 알림 (화면 다시 잠그기)
  VoidCallback? onClaimed;

  int _lastSequence = 0;
  int _settledSequence = 0; // 로그인 성공 시점까지의 순번 (이전 시도 결과는 버림)
  LoginAttempt? _latest;
  LoginAttempt? _claimed;

  /// 새 시도. 진행 중이면 null
  LoginAttempt? start() {
    final latest = _latest;
    if (_claimed != null || (latest != null && !latest._isReleased)) return null;
    return _latest = LoginAttempt._(this, ++_lastSequence);
  }

  bool _claim(LoginAttempt attempt) {
    if (attempt._sequence <= _settledSequence) return false;
    if (_claimed != null) return identical(_claimed, attempt);
    _claimed = attempt;
    attempt._isReleased = false;
    onClaimed?.call();
    return true;
  }

  /// 결과 없이 돌아옴: 후처리 전인 시도만 해제
  bool release(LoginAttempt attempt) {
    if (_claimed != null || !identical(_latest, attempt)) return false;
    attempt._isReleased = true;
    return true;
  }

  /// 이 시도의 결과를 화면에 반영할지 (밀려난 시도의 취소·오류는 무시)
  bool shouldHandle(LoginAttempt attempt) {
    if (attempt._sequence <= _settledSequence) return false;
    return identical(_claimed ?? _latest, attempt);
  }

  /// 시도 종료. 성공이면 남은 이전 시도 무효화
  void finish(LoginAttempt attempt, {required bool isSuccess}) {
    if (isSuccess) _settledSequence = _lastSequence;
    if (identical(_claimed, attempt)) _claimed = null;
    if (identical(_latest, attempt)) _latest = null;
  }
}

/// 다른 앱에 갔다가 돌아온 뒤 [gracePeriod] 안에 끝나지 않으면 알림 (iOS 카카오톡은 그냥 돌아오면 결과가 없음)
class LoginReturnWatcher {
  LoginReturnWatcher({required VoidCallback onReturnedWithoutResult, this.gracePeriod = const Duration(seconds: 3)}) {
    _listener = AppLifecycleListener(
      // 시스템 로그인 시트는 inactive 까지만 감: 앱을 실제로 벗어난 경우만
      onHide: () => _hasLeftApp = true,
      onResume: () {
        if (!_hasLeftApp) return;
        _timer?.cancel();
        _timer = Timer(gracePeriod, onReturnedWithoutResult);
      },
    );
  }

  final Duration gracePeriod;
  late final AppLifecycleListener _listener;
  Timer? _timer;
  bool _hasLeftApp = false;
  bool _isDisposed = false;

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _timer?.cancel();
    _listener.dispose();
  }
}
