import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:romrom_fe/utils/latest_value_save_queue.dart';

/// 저장 대역: 값별 결과 지정(기본 성공), 요청마다 대기 gate, 저장 순서 기록
class _RecordingSaver {
  final List<int> savedValues = [];
  final Set<int> failingValues = {};
  final Map<int, Completer<void>> gateByValue = {};

  Future<bool> save(int value) async {
    savedValues.add(value);
    final gate = gateByValue[value];
    if (gate != null) await gate.future;
    if (failingValues.contains(value)) throw Exception('save failed $value');
    return true;
  }
}

void main() {
  group('LatestValueSaveQueue', () {
    test('진행 중 요청 있으면 마지막 값만 대기 > 끝난 뒤 저장 (중간 값 건너뜀)', () async {
      final saver = _RecordingSaver()..gateByValue[1] = Completer<void>();
      final saveQueue = LatestValueSaveQueue<int>(saveValue: saver.save);

      final firstSave = saveQueue.save(1);
      final secondSave = saveQueue.save(2);
      final thirdSave = saveQueue.save(3);
      saver.gateByValue[1]!.complete();
      final saveResult = await firstSave;

      expect(await secondSave, isNull, reason: '대기열로 합쳐진 요청은 결과 없음');
      expect(await thirdSave, isNull);
      expect(saver.savedValues, [1, 3]);
      expect(saveResult?.lastSavedValue, 3);
      expect(saveResult?.isLatestSaveFailed, false);
    });
  });
}
