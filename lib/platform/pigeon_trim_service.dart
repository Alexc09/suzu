import 'dart:async';

import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
import 'pigeon_system_service.dart';
import 'trim_service.dart';

/// [TrimService] backed by the Kotlin TrimBridge.
class PigeonTrimService implements TrimService {
  PigeonTrimService({pg.TrimHostApi? hostApi}) : _hostApi = hostApi ?? pg.TrimHostApi() {
    pg.TrimEvents.setUp(_TrimEventsReceiver(() => _previewEnded.add(null)));
  }

  final pg.TrimHostApi _hostApi;
  final _previewEnded = StreamController<void>.broadcast();

  @override
  Future<TrimFileInfo> readInfo(int mediaStoreId) async {
    final info = await _hostApi.readTrimInfo(mediaStoreId);
    return TrimFileInfo(
      fileType: info.fileType,
      isSupported: info.isSupported,
      durationMs: info.durationMs,
    );
  }

  @override
  Future<List<double>> loadPeaks(int mediaStoreId, int binCount) async =>
      List.unmodifiable(await _hostApi.loadPeaks(mediaStoreId, binCount));

  @override
  Future<TrimOutcome> trim(int mediaStoreId, {required int startMs, required int endMs}) async {
    try {
      return trimOutcomeFromBridge(await _hostApi.trimSong(mediaStoreId, startMs, endMs));
    } on PlatformException catch (error) {
      // Another system prompt is showing: nothing was allowed this time.
      if (error.code == PigeonSystemService.pickerBusyCode) {
        return const TrimOutcome(
          problem: TrimProblem.accessDenied,
          durationMs: 0,
          sizeBytes: 0,
          dateModifiedSec: 0,
        );
      }
      rethrow;
    }
  }

  @override
  Future<void> startPreview(int mediaStoreId, {required int fromMs, required int toMs}) =>
      _hostApi.startPreview(mediaStoreId, fromMs, toMs);

  @override
  Future<void> stopPreview() => _hostApi.stopPreview();

  @override
  Stream<void> get previewEnded => _previewEnded.stream;

  void dispose() {
    pg.TrimEvents.setUp(null);
    _previewEnded.close();
  }
}

class _TrimEventsReceiver implements pg.TrimEvents {
  _TrimEventsReceiver(this._onEnded);

  final void Function() _onEnded;

  @override
  void onPreviewEnded() => _onEnded();
}

TrimOutcome trimOutcomeFromBridge(pg.TrimResult result) => TrimOutcome(
  problem: switch (result.problem) {
    null => null,
    pg.TrimProblem.unsupportedFileType => TrimProblem.unsupportedFileType,
    pg.TrimProblem.androidTooOld => TrimProblem.androidTooOld,
    pg.TrimProblem.storageNotWritable => TrimProblem.storageNotWritable,
    pg.TrimProblem.notEnoughSpace => TrimProblem.notEnoughSpace,
    pg.TrimProblem.accessDenied => TrimProblem.accessDenied,
    pg.TrimProblem.fileNotFound => TrimProblem.fileNotFound,
    pg.TrimProblem.badRange => TrimProblem.badRange,
    pg.TrimProblem.cutFailed => TrimProblem.cutFailed,
    pg.TrimProblem.verifyFailed => TrimProblem.verifyFailed,
    pg.TrimProblem.writeFailed => TrimProblem.writeFailed,
    pg.TrimProblem.restoreFailed => TrimProblem.restoreFailed,
  },
  durationMs: result.durationMs,
  sizeBytes: result.sizeBytes,
  dateModifiedSec: result.dateModifiedSec,
);
