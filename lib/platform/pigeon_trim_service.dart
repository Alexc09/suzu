import 'dart:async';

import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
import 'pigeon_system_service.dart';
import 'trim_service.dart';

/// [TrimService] backed by the Kotlin TrimBridge.
class PigeonTrimService implements TrimService {
  PigeonTrimService({pg.TrimHostApi? hostApi}) : _hostApi = hostApi ?? pg.TrimHostApi() {
    pg.TrimEvents.setUp(_TrimEventsReceiver(_previewPlaying.add, () => _previewEnded.add(null)));
  }

  final pg.TrimHostApi _hostApi;
  final _previewPlaying = StreamController<TrimPreviewMoment>.broadcast();
  final _previewEnded = StreamController<void>.broadcast();

  @override
  Future<TrimFileInfo> readInfo(int mediaStoreId) async {
    final info = await _hostApi.readTrimInfo(mediaStoreId);
    return TrimFileInfo(
      fileType: info.fileType,
      isSupported: info.isSupported,
      durationMs: info.durationMs,
      canChangeFiles: info.canChangeFiles,
      androidVersion: info.androidVersion,
    );
  }

  @override
  Future<TrimWaveformLevels> loadWaveform(
    int mediaStoreId, {
    required TrimDecoders decoding,
  }) async {
    final data = await _hostApi.loadWaveform(mediaStoreId, _decoding(decoding));
    return TrimWaveformLevels(levels: data.levels, blockMs: data.blockMs);
  }

  @override
  Future<TrimOutcome> trim(
    int mediaStoreId, {
    required int startMs,
    required int endMs,
    required TrimDecoders decoding,
  }) async {
    try {
      return trimOutcomeFromBridge(
        await _hostApi.trimSong(mediaStoreId, startMs, endMs, _decoding(decoding)),
      );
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

  static pg.TrimDecoding _decoding(TrimDecoders decoding) =>
      pg.TrimDecoding(decodersPerCore: decoding.perCore, maxDecoders: decoding.max);

  @override
  Stream<TrimPreviewMoment> get previewPlaying => _previewPlaying.stream;

  @override
  Stream<void> get previewEnded => _previewEnded.stream;

  @override
  Future<void> setHandleArea(({int left, int top, int right, int bottom})? area) =>
      _hostApi.setHandleArea(area?.left ?? 0, area?.top ?? 0, area?.right ?? 0, area?.bottom ?? 0);

  void dispose() {
    pg.TrimEvents.setUp(null);
    _previewPlaying.close();
    _previewEnded.close();
  }
}

class _TrimEventsReceiver implements pg.TrimEvents {
  _TrimEventsReceiver(this._onPlaying, this._onEnded);

  final ValueChanged<TrimPreviewMoment> _onPlaying;
  final void Function() _onEnded;

  @override
  void onPreviewPlaying(bool isPlaying, int positionMs) =>
      _onPlaying((isPlaying: isPlaying, positionMs: positionMs));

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
    pg.TrimProblem.brokenEarlier => TrimProblem.brokenEarlier,
  },
  durationMs: result.durationMs,
  sizeBytes: result.sizeBytes,
  dateModifiedSec: result.dateModifiedSec,
  rescuedPath: result.rescuedPath,
);
