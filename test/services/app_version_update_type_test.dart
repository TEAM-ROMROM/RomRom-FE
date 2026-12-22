import 'package:flutter_test/flutter_test.dart';
import 'package:romrom_fe/enums/app_update_type.dart';
import 'package:romrom_fe/utils/app_version_comparison.dart';

/// 현재 버전 <-> 서버 최소·최신 버전 > 강제·권장·불필요
void main() {
  test('최소 버전 미달 > 강제', () {
    expect(
      resolveUpdateType(currentVersion: '1.9.0', minimumVersion: '1.10.0', latestVersion: '1.10.129'),
      UpdateType.force,
    );
  });

  test('설치 버전 형식 오류 > 판정 생략 (차단하지 않음)', () {
    expect(resolveUpdateType(currentVersion: '', minimumVersion: '1.10.0', latestVersion: '1.10.10'), UpdateType.none);
  });
}
