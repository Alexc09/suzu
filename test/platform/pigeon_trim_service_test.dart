import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/pigeon_trim_service.dart';
import 'package:music_player/platform/trim_service.dart';

void main() {
  test('every bridge problem maps to the problem of the same name, and none to a saved trim', () {
    for (final problem in pg.TrimProblem.values) {
      final outcome = trimOutcomeFromBridge(
        pg.TrimResult(problem: problem, durationMs: 1, sizeBytes: 2, dateModifiedSec: 3),
        startMs: 5000,
      );
      expect(outcome.problem!.name, problem.name);
      expect((outcome.isSaved, outcome.cutStartMs), (false, 0));
    }
    expect(TrimProblem.values.length, pg.TrimProblem.values.length);
    final saved = trimOutcomeFromBridge(
      pg.TrimResult(
        durationMs: 201500,
        sizeBytes: 4000,
        dateModifiedSec: 1700000100,
        androidDurationMs: 190000,
      ),
      startMs: 5000,
    );
    expect((saved.androidDurationMs, saved.isReadByAndroid), (190000, true));
    expect(saved.cutStartMs, 5000);
    expect(
      (saved.isSaved, saved.durationMs, saved.sizeBytes, saved.dateModifiedSec),
      (true, 201500, 4000, 1700000100),
    );
  });
}
