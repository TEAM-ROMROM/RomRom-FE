import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:romrom_fe/utils/single_flight.dart';

void main() {
  group('SingleFlight', () {
    test('첫 task throw > 세 호출 모두 같은 에러, 이후 run 은 task 새로 호출', () async {
      final singleFlight = SingleFlight<int>();
      final taskCompleter = Completer<int>();
      final taskError = StateError('reissue failed');
      var taskCallCount = 0;

      Future<int> failingTask() {
        taskCallCount++;
        return taskCompleter.future;
      }

      final futures = [singleFlight.run(failingTask), singleFlight.run(failingTask), singleFlight.run(failingTask)];
      taskCompleter.completeError(taskError);

      for (final future in futures) {
        await expectLater(future, throwsA(same(taskError)));
      }

      final nextResult = await singleFlight.run(() async {
        taskCallCount++;
        return 7;
      });

      expect(taskCallCount, 2);
      expect(nextResult, 7);
    });
  });
}
