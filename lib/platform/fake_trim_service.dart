import 'dart:async';

import 'trim_service.dart';

/// [TrimService] for tests: files are made-up entries, trims are recorded, the outcome can be set.
class FakeTrimService implements TrimService {
  FakeTrimService({Map<int, TrimFileInfo>? files}) : files = files ?? {};

  final Map<int, TrimFileInfo> files;

  /// The next trims' problem (null saves).
  TrimProblem? nextProblem;

  /// When set, peaks wait for it (to show the loading state).
  Completer<void>? peaksGate;

  final List<({int mediaStoreId, int startMs, int endMs})> trims = [];
  final List<({int mediaStoreId, int fromMs, int toMs})> previews = [];
  int stopCount = 0;
  final _previewEnded = StreamController<void>.broadcast();

  @override
  Future<TrimFileInfo> readInfo(int mediaStoreId) async =>
      files[mediaStoreId] ?? (throw StateError('No file for $mediaStoreId'));

  @override
  Future<List<double>> loadPeaks(int mediaStoreId, int binCount) async {
    await peaksGate?.future;
    return [for (var i = 0; i < binCount; i++) (i % 10) / 10];
  }

  @override
  Future<TrimOutcome> trim(int mediaStoreId, {required int startMs, required int endMs}) async {
    trims.add((mediaStoreId: mediaStoreId, startMs: startMs, endMs: endMs));
    final file = files[mediaStoreId]!;
    final problem = nextProblem;
    if (problem != null) {
      return TrimOutcome(
        problem: problem,
        durationMs: file.durationMs,
        sizeBytes: 1000,
        dateModifiedSec: 1,
      );
    }
    final newLength = endMs - startMs;
    files[mediaStoreId] = TrimFileInfo(
      fileType: file.fileType,
      isSupported: file.isSupported,
      durationMs: newLength,
    );
    return TrimOutcome(durationMs: newLength, sizeBytes: 900, dateModifiedSec: 2);
  }

  @override
  Future<void> startPreview(int mediaStoreId, {required int fromMs, required int toMs}) async =>
      previews.add((mediaStoreId: mediaStoreId, fromMs: fromMs, toMs: toMs));

  @override
  Future<void> stopPreview() async => stopCount++;

  /// The preview player reached its end.
  void endPreview() => _previewEnded.add(null);

  @override
  Stream<void> get previewEnded => _previewEnded.stream;
}
