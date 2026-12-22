import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:romrom_fe/services/logout_fcm_token_reader.dart';

void main() {
  group('readFcmTokenForLogout (#1021)', () {
    test('응답 없음 > 상한 시간 뒤 null (로그아웃 지연 방지)', () async {
      final neverCompletingToken = Completer<String?>();
      final stopwatch = Stopwatch()..start();

      final fcmToken = await readFcmTokenForLogout(
        readFcmToken: () => neverCompletingToken.future,
        timeout: const Duration(milliseconds: 50),
      );

      expect(fcmToken, isNull);
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 1)));
    });
  });
}
