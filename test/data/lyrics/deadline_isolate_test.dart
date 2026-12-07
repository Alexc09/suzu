import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/deadline_isolate.dart';

// Top-level, so the closures sent to the isolate hold nothing of the test.
int Function() _tickForever(SendPort ticks) => () {
  while (true) {
    final pause = Stopwatch()..start();
    while (pause.elapsedMilliseconds < 5) {}
    ticks.send(null);
  }
};

void main() {
  const longDeadline = Duration(seconds: 30);

  test('gives the result', () async {
    expect(await runInIsolateWithDeadline(() => 6 * 7, deadline: longDeadline), 42);
  });

  test('an error in the job gives null, without waiting for the deadline', () async {
    final watch = Stopwatch()..start();
    final result = await runInIsolateWithDeadline<int>(
      () => throw StateError('test'),
      deadline: longDeadline,
    );
    expect(result, isNull);
    expect(watch.elapsed, lessThan(longDeadline));
  });

  test('a job stuck in a loop gives null at the deadline and is really stopped', () async {
    final ticks = ReceivePort();
    addTearDown(ticks.close);
    var tickCount = 0;
    ticks.listen((_) => tickCount++);
    final result = await runInIsolateWithDeadline(
      _tickForever(ticks.sendPort),
      deadline: const Duration(milliseconds: 300),
    );
    expect(result, isNull);
    await Future<void>.delayed(const Duration(milliseconds: 300)); // the kill has landed by now
    final countAfterKill = tickCount;
    expect(countAfterKill, greaterThan(0));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(tickCount, countAfterKill);
  });
}
