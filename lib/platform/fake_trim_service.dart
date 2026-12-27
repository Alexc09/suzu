import 'dart:async';
import 'dart:typed_data';

import 'trim_service.dart';

/// [TrimService] for tests: files are made-up entries, trims are recorded, the outcome can be set.
class FakeTrimService implements TrimService {
  FakeTrimService({Map<int, TrimFileInfo>? files}) : files = files ?? {};

  final Map<int, TrimFileInfo> files;

  /// The decoded length of songs whose [files] length is wrong.
  final Map<int, int> decodedMs = {};

  /// The next trims' problem (null saves).
  TrimProblem? nextProblem;
  String? nextRescuedPath;

  /// How much shorter than asked the next saved files are, as real cuts can be.
  int savedShortfallMs = 0;

  /// When set, the waveform waits for it (to show the loading state).
  Completer<void>? waveformGate;

  /// The waveform can't be read.
  bool isWaveformBroken = false;

  /// When set, a trim waits for it (to show "Trimming…").
  Completer<void>? trimGate;

  /// The problems that come up only once the file is written.
  static const _writeProblems = {TrimProblem.writeFailed, TrimProblem.restoreFailed};

  /// How long one block of the made-up waveform is, about the real one's.
  static const double blockMs = 23;

  final List<({int mediaStoreId, int startMs, int endMs, int shownMs})> trims = [];
  final List<({int mediaStoreId, int fromMs, int toMs})> previews = [];
  int stopCount = 0;
  ({int left, int top, int right, int bottom})? handleArea;
  final _previewPlaying = StreamController<TrimPreviewMoment>.broadcast();
  final _previewEnded = StreamController<void>.broadcast();

  @override
  Future<TrimFileInfo> readInfo(int mediaStoreId) async =>
      files[mediaStoreId] ?? (throw StateError('No file for $mediaStoreId'));

  @override
  Future<TrimWaveformLevels> loadWaveform(
    int mediaStoreId, {
    required TrimDecoders decoding,
  }) async {
    await waveformGate?.future;
    if (isWaveformBroken) throw Exception('decode-failed');
    final durationMs = decodedMs[mediaStoreId] ?? files[mediaStoreId]!.durationMs;
    final blockCount = (durationMs / blockMs).ceil();
    return TrimWaveformLevels(
      levels: Uint8List.fromList([for (var i = 0; i < blockCount; i++) 25 * (i % 11)]),
      blockMs: blockMs,
      durationMs: durationMs,
    );
  }

  @override
  Future<TrimOutcome> trim(
    int mediaStoreId, {
    required int startMs,
    required int endMs,
    required int shownMs,
    required TrimDecoders decoding,
    required Future<void> Function() beforeWrite,
  }) async {
    trims.add((mediaStoreId: mediaStoreId, startMs: startMs, endMs: endMs, shownMs: shownMs));
    await trimGate?.future;
    final file = files[mediaStoreId]!;
    final problem = nextProblem;
    if (problem == null || _writeProblems.contains(problem)) await beforeWrite();
    if (problem != null) {
      return TrimOutcome(
        problem: problem,
        durationMs: file.durationMs,
        sizeBytes: 1000,
        dateModifiedSec: 1,
        rescuedPath: nextRescuedPath,
      );
    }
    final newLength = endMs - startMs - savedShortfallMs;
    files[mediaStoreId] = TrimFileInfo(
      fileType: file.fileType,
      isSupported: file.isSupported,
      durationMs: newLength,
    );
    return TrimOutcome(
      durationMs: newLength,
      sizeBytes: 900,
      dateModifiedSec: 2,
      cutStartMs: startMs,
    );
  }

  @override
  Future<void> startPreview(int mediaStoreId, {required int fromMs, required int toMs}) async =>
      previews.add((mediaStoreId: mediaStoreId, fromMs: fromMs, toMs: toMs));

  @override
  Future<void> stopPreview() async => stopCount++;

  /// The preview player's sound started at [positionMs] of the song.
  void beginPreviewSound(int positionMs) =>
      _previewPlaying.add((isPlaying: true, positionMs: positionMs));

  /// The preview player reached its end.
  void endPreview() => _previewEnded.add(null);

  @override
  Stream<TrimPreviewMoment> get previewPlaying => _previewPlaying.stream;

  @override
  Stream<void> get previewEnded => _previewEnded.stream;

  @override
  Future<void> setHandleArea(({int left, int top, int right, int bottom})? area) async =>
      handleArea = area;
}
