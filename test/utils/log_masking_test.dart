import 'package:flutter_test/flutter_test.dart';
import 'package:romrom_fe/utils/log_masking.dart';

void main() {
  group('LogMasking.maskHeaders', () {
    test('Authorization 값만 *** 로 가리고 나머지는 유지', () {
      final masked = LogMasking.maskHeaders({'Authorization': 'Bearer abc', 'Content-Type': 'application/json'});
      expect(masked, {'Authorization': '***', 'Content-Type': 'application/json'});
    });
  });

  group('LogMasking.maskJsonValue', () {
    test('token·password 키 값만 중첩 Map/List 까지 재귀로 가림', () {
      final masked = LogMasking.maskJsonValue({
        'refreshToken': 'r',
        'nested': {'accessToken': 'a', 'name': 'n'},
        'list': [
          {'password': 'p'},
        ],
      });
      expect(masked, {
        'refreshToken': '***',
        'nested': {'accessToken': '***', 'name': 'n'},
        'list': [
          {'password': '***'},
        ],
      });
    });
  });
}
