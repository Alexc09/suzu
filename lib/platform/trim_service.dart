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

  /// Whether the app can cut this file without changing its type (MP3, WAV, AAC in
  /// M4A/MP4, most FLAC and Ogg files).
  final bool isSupported;
  final int durationMs;

  /// False on Android 10 and older, where the app can't change files.
  final bool canChangeFiles;

  /// The phone's Android version ("10", "16").
  final String androidVersion;
}

/// A song's waveform as read from its file: one level (0–255, 255 = the loudest) per [blockMs].
class TrimWaveformLevels {
  const TrimWaveformLevels({required this.levels, required this.blockMs, required this.durationMs});

  final Uint8List levels;
  final double blockMs;

  /// The length of the decoded sound; [TrimFileInfo.durationMs] can be far off.
  final int durationMs;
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

  /// Writing failed and so did putting the old file back; see [TrimOutcome.rescuedPath].
  restoreFailed,

  /// The app closed during an earlier save of this song, and the song is not put back yet.
  brokenEarlier,
}

/// What a trim did: [problem] null when the file was cut and saved.
class TrimOutcome {
  const TrimOutcome({
    this.problem,
    required this.durationMs,
    required this.sizeBytes,
    required this.dateModifiedSec,
    this.rescuedPath,
    this.androidDurationMs,
    this.cutStartMs = 0,
  });

  final TrimProblem? problem;

  /// After [TrimProblem.restoreFailed]: where the old file is, such as
  /// `Music/Rescued songs/Song.mp3`; null when the app keeps it and offers it again at its next
  /// start.
  final String? rescuedPath;

  /// The song's length after the trim (the old one when [problem] is set).
  final int durationMs;

  /// The cut file's; 0 while Android has not read it.
  final int sizeBytes;
  final int dateModifiedSec;

  /// The length Android gives the cut file (only a guess for an MP3 without a length header); null
  /// when not known.
  final int? androidDurationMs;

  /// How much was asked to be cut off the song's start; 0 when [problem] is set. The cut lands on the
  /// nearest edge the file type has, usually less than 0.05 s away.
  final int cutStartMs;

  bool get isSaved => problem == null;

  /// Android has read the cut file, so a scan finds these facts.
  bool get isReadByAndroid => sizeBytes > 0;
}

/// How many of Android's decoders may read one song side by side (tuning.json `trimSong`).
typedef TrimDecoders = ({int perCore, int max});

/// Cuts silence off a song's start or end and saves the file in place (Kotlin `trim/`), plus the
/// page's waveform and its own small preview player.
abstract interface class TrimService {
  Future<TrimFileInfo> readInfo(int mediaStoreId);

  /// The whole song's waveform (decodes the file, so it takes a moment), with up to
  /// [decoding]'s decoders side by side.
  Future<TrimWaveformLevels> loadWaveform(int mediaStoreId, {required TrimDecoders decoding});

  /// Asks for write access (one system prompt at most), then cuts the file to
  /// [startMs]–[endMs]. [shownMs] is the song's length as the user saw it: an [endMs] there keeps
  /// the song to its end, and a song that has another length is left as it is. [beforeWrite] runs
  /// when the cut is made and checked, right before the file changes.
  Future<TrimOutcome> trim(
    int mediaStoreId, {
    required int startMs,
    required int endMs,
    required int shownMs,
    required TrimDecoders decoding,
    required Future<void> Function() beforeWrite,
  });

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
