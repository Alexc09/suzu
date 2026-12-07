import 'dart:typed_data';

/// What the trim page needs to know about a song's file.
class TrimFileInfo {
  const TrimFileInfo({
    required this.fileType,
    required this.isSupported,
    required this.durationMs,
    this.canChangeFiles = true,
    this.androidVersion = '',
  });

  /// The file's extension in lower case (`mp3`, `wav`, `m4a`, `flac`…).
  final String fileType;

  /// Whether the app can cut this file without changing its type (MP3, WAV, AAC in M4A/MP4).
  final bool isSupported;
  final int durationMs;

  /// False on Android 10 and older, where the app can't change files.
  final bool canChangeFiles;

  /// The phone's Android version ("10", "16").
  final String androidVersion;
}

/// A song's waveform as read from its file: one level (0–255, 255 = the loudest) per [blockMs].
class TrimWaveformLevels {
  const TrimWaveformLevels({required this.levels, required this.blockMs});

  final Uint8List levels;
  final double blockMs;
}

/// The preview player's sound started or paused at [positionMs] of the song.
typedef TrimPreviewMoment = ({bool isPlaying, int positionMs});

/// Why a trim left the file as it was.
enum TrimProblem {
  unsupportedFileType,
  androidTooOld,
  storageNotWritable,
  notEnoughSpace,
  accessDenied,
  fileNotFound,
  badRange,
  cutFailed,
  verifyFailed,
  writeFailed,

  /// Writing failed and so did putting the old file back; a copy is kept in the app's files.
  restoreFailed,
}

/// What a trim did: [problem] null when the file was cut and saved.
class TrimOutcome {
  const TrimOutcome({
    this.problem,
    required this.durationMs,
    required this.sizeBytes,
    required this.dateModifiedSec,
  });

  final TrimProblem? problem;

  /// The song's length after the trim (the old one when [problem] is set).
  final int durationMs;
  final int sizeBytes;
  final int dateModifiedSec;

  bool get isSaved => problem == null;
}

/// Cuts silence off a song's start or end and saves the file in place (Kotlin `trim/`), plus the
/// page's waveform and its own small preview player.
abstract interface class TrimService {
  Future<TrimFileInfo> readInfo(int mediaStoreId);

  /// The whole song's waveform (decodes the file, so it takes a moment).
  Future<TrimWaveformLevels> loadWaveform(int mediaStoreId);

  /// Asks for write access (one system prompt at most), then cuts the file to
  /// [startMs]–[endMs]. An [endMs] at the song's length keeps it to its end.
  Future<TrimOutcome> trim(int mediaStoreId, {required int startMs, required int endMs});

  /// Plays [fromMs]–[toMs] on the preview player (not the app's queue).
  Future<void> startPreview(int mediaStoreId, {required int fromMs, required int toMs});
  Future<void> stopPreview();

  /// Sound starting (a moment after [startPreview]) and pausing.
  Stream<TrimPreviewMoment> get previewPlaying;

  /// The preview reached its end (or failed).
  Stream<void> get previewEnded;

  /// Where (in pixels of the screen) a swipe from the side moves a handle instead of going Back.
  /// Null gives the sides back to Android.
  Future<void> setHandleArea(({int left, int top, int right, int bottom})? area);
}
