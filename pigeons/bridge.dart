// The bridge between Flutter and the Kotlin playback and library code.
// Contract: docs/architecture.md › "The bridge contract".
// Regenerate with: dart run pigeon --input pigeons/bridge.dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/platform/bridge/bridge.g.dart',
    dartOptions: DartOptions(),
    kotlinOut: 'android/app/src/main/kotlin/dev/musicplayer/music_player/bridge/Bridge.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'dev.musicplayer.music_player.bridge',
      errorClassName: 'BridgeError',
    ),
    dartPackageName: 'music_player',
  ),
)
/// A folder that holds audio, for the folder picker.
class MusicFolder {
  MusicFolder({required this.path, required this.relativePath, required this.songCount});

  /// Absolute folder path, without a trailing slash,
  /// e.g. `/storage/emulated/0/Music/K-Pop`.
  String path;

  /// Path from the storage root, with a trailing slash, e.g. `Music/K-Pop/`.
  String relativePath;

  /// Songs directly in this folder (not in its subfolders).
  int songCount;
}

class SongRecord {
  SongRecord({
    required this.mediaStoreId,
    required this.path,
    required this.relativePath,
    required this.fileName,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtist,
    required this.albumId,
    this.genre,
    this.trackNumber,
    this.year,
    required this.durationMs,
    required this.hasNoLength,
    required this.sizeBytes,
    required this.mimeType,
    required this.dateAddedSec,
    required this.dateModifiedSec,
  });

  int mediaStoreId;
  String path;
  String relativePath;
  String fileName;
  String title;
  String artist;
  String album;
  String albumArtist;
  int albumId;
  String? genre;
  int? trackNumber;
  int? year;
  int durationMs;

  /// Android has read the file and found no length in it. False with a length of 0: not read yet.
  bool hasNoLength;
  int sizeBytes;
  String mimeType;
  int dateAddedSec;
  int dateModifiedSec;
}

class QueueItem {
  QueueItem({
    required this.songId,
    required this.mediaStoreId,
    required this.uri,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
  });

  /// Our database id.
  int songId;
  int mediaStoreId;

  /// content:// URI of the song.
  String uri;
  String title;
  String artist;
  String album;
  int durationMs;
}

enum RepeatMode { off, all, one }

/// The states of the notification's Shuffle button: off, plain Shuffle, Shuffle by similarity.
enum ExtrasShuffle { off, random, similarity }

class PlayerState {
  PlayerState({
    required this.isPlaying,
    required this.currentIndex,
    this.currentSongId,
    required this.positionMs,
    this.positionAtUs,
    required this.durationMs,
    required this.bufferedMs,
    required this.repeatMode,
    required this.queueSongIds,
    this.errorMessage,
  });

  bool isPlaying;

  /// -1 when the queue is empty.
  int currentIndex;
  int? currentSongId;
  int positionMs;

  /// When [positionMs] was read, in microseconds of the monotonic clock (Kotlin's
  /// System.nanoTime() / 1000, the clock of Dart's Timeline.now and the frame times), so a view
  /// can allow for the time the state took to arrive. Null when not known.
  int? positionAtUs;
  int durationMs;
  int bufferedMs;
  RepeatMode repeatMode;
  List<int> queueSongIds;
  String? errorMessage;
}

/// A folder the user picked for exports, with lasting read and write access.
class ExportFolder {
  ExportFolder({required this.treeUri, this.storageRoot, this.relativePath, required this.label});

  /// The Storage Access Framework tree URI; pass it to `saveTextFiles`.
  String treeUri;

  /// The storage volume, e.g. `primary`; null when the folder is not on
  /// phone storage or an SD card (for example a cloud drive).
  String? storageRoot;

  /// Path from the storage root without slashes at either end, e.g.
  /// `Music/Exports` (empty for the root itself); null like [storageRoot].
  String? relativePath;

  /// A name to show for the folder: its own name as the system shows it.
  String label;
}

/// A text file to save or share. The text is written as UTF-8.
class TextFile {
  TextFile({required this.fileName, required this.utf8Text});

  String fileName;
  String utf8Text;
}

class SaveTextFilesResult {
  SaveTextFilesResult({required this.savedFileNames});

  /// The names the files were written under, in the order they were given.
  /// Characters Android does not allow in file names become `_`.
  List<String> savedFileNames;
}

@HostApi()
abstract class LibraryHostApi {
  bool hasAudioPermission();

  @async
  bool requestAudioPermission();

  /// Android refused music access for good: a request shows no dialog any more.
  bool isAudioPermissionBlocked();

  /// Android 13+'s notification permission, asked when song analysis is turned on (true below 13).
  @async
  bool requestNotificationPermission();

  @async
  List<MusicFolder> listMusicFolders();

  @async
  List<SongRecord> scanSongs(List<String> folderPaths);

  /// Shows Android's folder picker and returns the picked folder as a music place: its path
  /// from the storage root with a trailing slash, as MediaStore writes it (`Podcasts/`). Null
  /// when the user cancels. No lasting access to the folder is kept; songs are read through
  /// MediaStore. Error codes: `picker-busy`, `folder-not-supported` (a cloud drive or a whole
  /// storage volume).
  @async
  String? pickMusicPlace();

  @async
  Uint8List? loadArtwork(int mediaStoreId, int sizePx);

  /// These songs may show another cover now, although their own files need not have changed (it can
  /// be another file's of the album). The notification, widgets and car load only these again.
  void coversChanged(List<int> mediaStoreIds);
}

// Every player call is async because the Kotlin side first has to connect
// its MediaController to the playback service.
@HostApi()
abstract class PlayerHostApi {
  @async
  /// [openedFileId]: the queue plays this file that another app opened (its id, below zero), also
  /// when [items] holds the library song it is.
  void setQueue(
    List<QueueItem> items,
    int startIndex,
    int startPositionMs,
    bool playWhenReady,
    int? openedFileId,
  );

  @async
  void play();

  @async
  void pause();

  @async
  void seekTo(int positionMs);

  @async
  void skipToNext();

  @async
  void skipToPrevious();

  @async
  void skipToIndex(int index);

  @async
  void insertNext(List<QueueItem> items);

  @async
  void append(List<QueueItem> items);

  @async
  void moveItem(int from, int to);

  @async
  void removeItem(int index);

  /// Replaces every song from [fromIndex] to the end of the queue with
  /// [items], in one change. [fromIndex] must be after the current song (or
  /// 0 for an empty queue), so the current song keeps playing without a gap.
  @async
  void replaceUpcoming(int fromIndex, List<QueueItem> items);

  @async
  void setRepeatMode(RepeatMode mode);

  @async
  PlayerState getState();

  /// Puts back, paused, the queue the playback service saved before Android ended the app (its
  /// songs, the song it was on, the position and the repeat mode), when the player holds no queue.
  /// Songs deleted since are left out. False when nothing was put back: a queue plays already, or
  /// none was saved, or none of its songs is left. Never starts the sound.
  @async
  bool restoreSavedQueue();

  // --- Speed and pitch (milestone 2) ---
  /// Sets the playback speed (1.0 = normal) and pitch in semitones (0 = normal) for the whole
  /// session: the current song and every song after it, until changed again. Pitch does not
  /// change the speed. One call per change. A pitch that is not whole is a ready-made sound's
  /// record pitch, 12 × log2(speed).
  @async
  void setSpeedAndPitch(double speed, double pitchSemitones);

  /// What only the app knows about the song playing now, for the media notification, the lock
  /// screen and the home-screen widgets: [songId] is null with nothing playing; [isFavourite] is
  /// the heart; [shuffle] is the shuffle that is on, and [shuffleAfterTap] the one a tap on Shuffle
  /// turns on (Shuffle by similarity is left out when it can't run). Send it when one changes.
  void setNowPlayingExtras(
    int? songId,
    bool isFavourite,
    ExtrasShuffle shuffle,
    ExtrasShuffle shuffleAfterTap,
  );

  /// The app's colours for the home-screen widgets: [light] and [dark] each hold 8 ARGB colours
  /// (surfaceContainer, onSurface, onSurfaceVariant, primary, onPrimary, secondaryContainer,
  /// onSecondaryContainer, surfaceContainerHigh). [themeMode] is `SYSTEM`, `LIGHT` or `DARK`.
  /// They are kept, so the widgets keep them after the app closes.
  ///
  /// [light] and [dark] are the colours of [songId]'s cover (null: of no song). For another song
  /// Android makes them itself, from its cover, as [songStyle] says: `NONE` (the colours don't follow
  /// the song), `TONAL`, `AMOLED` or `PASTEL`. [ownLight] and [ownDark] are the theme's colours
  /// without a song.
  void setWidgetColours(
    List<int> light,
    List<int> dark,
    String themeMode,
    int? songId,
    String songStyle,
    List<int> ownLight,
    List<int> ownDark,
  );

  /// What a tap on a widget's cover or title asked the app to open (`now_playing`), or null. A file
  /// opened from another app asks with `file:<id>` (see [readOpenedFile]).
  /// Asking clears it, so the app opens it once. The app asks at start-up and when
  /// [PlayerEvents.onOpenRequested] arrives.
  String? takeOpenRequest();

  /// What is known about a file that another app opened with this one, from the id in the open
  /// request `file:<id>` (always below zero). Null when that file is no longer open.
  @async
  OpenedFile? readOpenedFile(int songId);

  /// The queue the playback service set up by itself and the app has not heard about: the
  /// widget's "Shuffle all" or anything started from Android Auto while the app was not running
  /// (also when Android ended the process since). Asking clears it. The app asks at start-up; while it runs it gets
  /// [PlayerEvents.onQueueReplacedByService] instead.
  @async
  ServiceQueueReplacement? takeQueueReplacement();

  /// Up to [maxCount] finished songs the playback service recorded, oldest first. They stay
  /// until [confirmFinishedPlays], so none is lost when Flutter is not running.
  @async
  List<FinishedPlay> takeFinishedPlays(int maxCount);

  /// Forgets these plays: Flutter has saved them.
  @async
  void confirmFinishedPlays(List<String> playKeys);
}

/// A file that another app opened with this one. Texts are empty and numbers 0 when not known.
class OpenedFile {
  OpenedFile({
    required this.songId,
    required this.canOpen,
    this.mediaStoreId,
    required this.fileName,
    required this.sizeBytes,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
  });

  /// Below zero: the player's id for a file that is not a library song.
  int songId;

  /// False: the file is gone, or the app may not read it.
  bool canOpen;

  /// When the file's address is one of MediaStore's.
  int? mediaStoreId;
  String fileName;
  int sizeBytes;
  String title;
  String artist;
  String album;
  int durationMs;
}

/// A song that finished or was skipped, recorded by the playback service for play stats.
class FinishedPlay {
  FinishedPlay({
    required this.playKey,
    required this.songId,
    required this.startedAtMs,
    required this.playedMs,
    required this.isCompleted,
  });

  /// Unique per play, so a play taken twice is saved once.
  String playKey;
  int songId;

  /// Wall-clock time (ms since 1970) it first started playing.
  int startedAtMs;

  /// Time it really played, pauses and seeks left out.
  int playedMs;

  /// True when it played to the end; false when skipped.
  bool isCompleted;
}

@FlutterApi()
abstract class PlayerEvents {
  void onStateChanged(PlayerState state);

  /// Sent after the playback service recorded a finished song (see takeFinishedPlays).
  void onSongCompleted(int songId, int playedMs);

  /// Sent after the playback service recorded a skipped song (see takeFinishedPlays).
  void onSongSkipped(int songId, int playedMs);

  /// The song could not be played. isSkipped: the service moved on to the next song (false when
  /// it stopped: no next song, or every song in a row failed).
  void onSongFailed(int songId, bool isSkipped);

  /// Like (the heart) was tapped on the media notification, the lock screen or a widget: the app
  /// adds [songId] to Favourites, or takes it out, as its own heart does.
  void onLikeTapped(int songId);

  /// Shuffle was tapped on the media notification or the lock screen: the app goes on
  /// to the next of Shuffle, Shuffle by similarity and off.
  void onShuffleTapped();

  /// A tap on a widget asked the app to open something: call [PlayerHostApi.takeOpenRequest].
  void onOpenRequested();

  /// The playback service replaced the queue by itself (the widget's Shuffle all, or anything
  /// started from Android Auto): the app shows the new list.
  void onQueueReplacedByService(ServiceQueueReplacement change);
}

// Async because each call starts or waits on another screen, or writes files.
@HostApi()
abstract class SystemHostApi {
  /// Opens this app's page in the system Settings app.
  @async
  void openAppSettings();

  /// Shows the system folder picker, starting at [initialRelativePath] on
  /// phone storage when given. Null when the user cancels.
  @async
  ExportFolder? pickExportFolder(String? initialRelativePath);

  /// Writes every file into the picked folder, replacing a file of the same
  /// name. Error codes: see SystemBridge.
  @async
  SaveTextFilesResult saveTextFiles(String treeUri, List<TextFile> files);

  /// Opens the system share sheet with the files attached.
  @async
  void shareTextFiles(List<TextFile> files);

  /// The theme picked in Settings › Look › Theme (an `AppThemeChoice` name, such as `light` or
  /// `amoledBlack`). Android 13+ shows the start screen in that theme's page colour from the next
  /// time the app starts; older Android follows the phone's light or dark look and ignores it.
  void setStartScreenTheme(String appTheme);
}

/// One style guess: a Discogs-400 label (`Group---Style`) and its score 0–1.
class AnalysedStyle {
  AnalysedStyle({required this.label, required this.score});

  String label;
  double score;
}

/// Where the time for one song went, and what was analysed.
class AnalysisTimings {
  AnalysisTimings({
    required this.sampleRate,
    required this.audioDurationMs,
    required this.patchCount,
    required this.modelLoadMs,
    required this.decodeMs,
    required this.resampleMelMs,
    required this.effnetMs,
    required this.headsMs,
  });

  /// The file's own sample rate.
  int sampleRate;
  int audioDurationMs;

  /// EffNet windows (128 frames, about 2 s each, every 62 frames).
  int patchCount;

  /// Time to load the models; 0 when they were already loaded.
  int modelLoadMs;
  int decodeMs;
  int resampleMelMs;
  int effnetMs;
  int headsMs;
}

/// One song's AI tags, made on the phone.
class SongAnalysisResult {
  SongAnalysisResult({
    required this.embeddingFloat32Le,
    required this.styles,
    required this.hasVocals,
    required this.voiceProbability,
    required this.danceability,
    required this.moodHappy,
    required this.moodSad,
    required this.moodRelaxed,
    required this.moodAggressive,
    required this.party,
    required this.acoustic,
    required this.electronic,
    required this.instrumentScores,
    required this.timings,
  });

  /// 1,280 little-endian float32 values, as stored in `song_analysis`.
  Uint8List embeddingFloat32Le;

  /// The 3 best style guesses, best first.
  List<AnalysedStyle> styles;
  bool hasVocals;
  double voiceProbability;
  double danceability;
  double moodHappy;
  double moodSad;
  double moodRelaxed;
  double moodAggressive;
  double party;
  double acoustic;
  double electronic;

  /// All 40 Jamendo instrument scores by label (`piano` → 0.97).
  Map<String, double> instrumentScores;
  AnalysisTimings timings;
}

// Async: one song takes seconds; Kotlin runs it off the main thread, one
// song at a time.
@HostApi()
abstract class AnalysisHostApi {
  /// Analyses the song with this MediaStore id. Error codes: see
  /// AnalysisBridge.
  @async
  SongAnalysisResult analyseSong(int mediaStoreId);

  /// Adds songs to the background analysis job (songs already waiting, analysed but not yet
  /// taken, or known to fail are skipped) and schedules it. [onlyWhileCharging] replaces the
  /// job's charging rule.
  @async
  void startJob(List<int> mediaStoreIds, bool onlyWhileCharging);

  /// The user wants these songs analysed again: each gets a full analysis, also one that failed or
  /// that waited for a fill-in only. Ends a pause. A failure stays noted until the song is
  /// analysed, so after [cancelJob] it is as before. [onlyWhileCharging] as in [startJob].
  @async
  void startJobAgain(List<int> mediaStoreIds, bool onlyWhileCharging);

  /// Adds fill-ins for songs that already have their tags: [languageIds] are sung songs that
  /// need their language, [tempoKeyIds] need BPM and key. [lengthIds] have no length: only a whole
  /// analysis measures it, so they get one. Skips songs as [startJob] does.
  @async
  void startFillIn(
    List<int> lengthIds,
    List<int> languageIds,
    List<int> tempoKeyIds,
    List<int> loudnessIds,
    bool onlyWhileCharging,
  );

  /// Which detectors this build has, without loading any model.
  @async
  AnalysisPartVersions partVersions();

  @async
  void setOnlyWhileCharging(bool onlyWhileCharging);

  /// Songs in the library, as Home counts them, so the analysis notification shows the same
  /// "72 of 75 songs analysed" as Home.
  @async
  void setLibrarySongCount(int songCount);

  /// Stops after the current song; nothing runs until [resumeJob].
  @async
  void pauseJob();

  @async
  void resumeJob();

  /// Stops the job and forgets the waiting songs. Analysed songs not yet taken stay.
  @async
  void cancelJob();

  /// Takes these songs out of the queue: they got their tags another way (a restored backup).
  /// Every other waiting song, and a pause, stay as they are.
  @async
  void removeFromJob(List<int> mediaStoreIds);

  /// The files of these songs changed: what failed on the old files may be tried again, and a song
  /// being analysed right now is analysed once more. [isSoundSame] false (another song, a trim, a
  /// song put back): results of the old files that still wait here are dropped too, and the songs
  /// leave the queue, for Flutter to add them again with what they need now.
  @async
  void songFilesChanged(List<int> mediaStoreIds, bool isSoundSame);

  @async
  AnalysisJobStatus getJobStatus();

  /// Up to [maxCount] analysed songs, oldest first. They stay until [confirmResults].
  @async
  List<PhoneAnalysisResult> takeResults(int maxCount);

  /// Forgets these analysed songs: Flutter has saved them.
  @async
  void confirmResults(List<int> mediaStoreIds);
}

/// What the background analysis job is doing.
enum AnalysisJobActivity {
  /// Nothing waits to be analysed.
  idle,

  /// Analysing (or about to start).
  running,

  /// Songs wait, but the job only runs while charging and the phone is not charging.
  waitingForCharging,

  /// Songs wait, but the user paused the job.
  paused,
}

class AnalysisJobStatus {
  AnalysisJobStatus({
    required this.activity,
    required this.doneCount,
    required this.totalCount,
    required this.waitingResultCount,
    required this.failedIds,
    required this.fillInCount,
    required this.waitingFillInCount,
    required this.minutesLeft,
  });

  AnalysisJobActivity activity;

  /// Songs finished in this run (analysed or failed).
  int doneCount;

  /// Songs in this run; [totalCount] − [doneCount] are still waiting.
  int totalCount;

  /// Analysed songs not yet taken by Flutter.
  int waitingResultCount;

  /// MediaStore ids of the songs whose analysis failed; not tried again until the app is updated or
  /// their file changes. Also songs that are gone from the phone or have tags of an earlier analysis.
  List<int> failedIds;

  /// Songs waiting that already have their tags (only a part or the length is missing). Not counted in
  /// [doneCount] or [totalCount].
  int fillInCount;

  /// Fill-ins analysed but not yet taken by Flutter; part of [waitingResultCount].
  int waitingFillInCount;

  /// How long the waiting songs still take with the app open, already rounded for the screen (0 =
  /// less than a minute). Null while [activity] is running: not known yet. Always null otherwise.
  int? minutesLeft;
}

/// One song analysed by the background job.
class PhoneAnalysisResult {
  PhoneAnalysisResult({required this.mediaStoreId, required this.result, required this.extras});

  int mediaStoreId;

  /// The song's tags; null for a fill-in (the song already has its tags), unless it was for the length.
  SongAnalysisResult? result;
  SongExtras extras;
}

/// Language, BPM and key of one song. A version is the detector's version when that part was
/// worked out (an empty value then means "not sung" or "could not tell"), or 0 when it was not.
class SongExtras {
  SongExtras({
    required this.languageVersion,
    required this.language,
    required this.languageProbability,
    required this.tempoKeyVersion,
    required this.bpm,
    required this.bpmConfidence,
    required this.musicalKey,
    required this.keyStrength,
    required this.loudnessVersion,
    required this.loudnessLufs,
  });

  int languageVersion;

  /// Whisper language code (`ja`); null for instrumental songs.
  String? language;
  double? languageProbability;
  int tempoKeyVersion;
  double? bpm;
  double? bpmConfidence;

  /// `Eb major`.
  String? musicalKey;
  double? keyStrength;

  /// EBU R128 loudness meter version (milestone 3); 0 = not measured.
  int loudnessVersion;

  /// Integrated loudness in LUFS; null when measured but silent (below the −70 LUFS gate).
  double? loudnessLufs;
}

/// The language and BPM/key detectors this build has; 0 = none.
class AnalysisPartVersions {
  AnalysisPartVersions({required this.language, required this.tempoKey, required this.loudness});

  int language;
  int tempoKey;
  int loudness;
}

/// Kotlin → Flutter: the background analysis job's status, sent on every change.
@FlutterApi()
abstract class AnalysisEvents {
  void onJobStatusChanged(AnalysisJobStatus status);
}

// --- Battery helper (milestone 2) ---

/// Whether Android may limit this app in the background to save battery.
enum BatteryUse {
  /// Battery optimisation is on (Android's default): Android may stop the music after a while.
  optimised,

  /// The app is exempt from battery optimisation ("Unrestricted" / "Don't optimise").
  unrestricted,

  /// The user restricted the app's background use: Android stops it in the background.
  restricted,

  /// The app could not check.
  unknown,
}

class BatteryHelperInfo {
  BatteryHelperInfo({required this.batteryUse, required this.manufacturer});

  BatteryUse batteryUse;

  /// `Build.MANUFACTURER` as the phone reports it, e.g. `samsung`, `Xiaomi`, `Google`.
  String manufacturer;
}

// Async because opening a settings screen goes through the activity.
@HostApi()
abstract class BatteryHostApi {
  /// Reads the battery state now; call again when the user comes back to the app.
  BatteryHelperInfo getBatteryHelperInfo();

  /// Opens this app's page in the system Settings app, where "Battery" / "App battery usage"
  /// is; falls back to Android's battery optimisation list, then to the Settings app.
  @async
  void openBatterySettings();
}

// --- Lyrics (milestone 5) ---

/// One line of synced lyrics from a tag (ID3 SYLT).
class LyricsTimedLine {
  LyricsTimedLine({required this.startMs, required this.text});

  int startMs;

  /// As stored: taggers often start a line with "\n" to mark a new line.
  String text;
}

/// The lyrics the phone holds for one song, raw. Each field is null when that source has none.
class SongLyricsFound {
  SongLyricsFound({this.lrcFileText, this.embeddedText, this.embeddedTimedLines});

  /// The text of the `.lrc` file next to the song (same base name, `.lrc` ending in any case).
  String? lrcFileText;

  /// Unsynced lyrics from the tags: ID3 USLT, MP4 `©lyr`, Vorbis/FLAC LYRICS or UNSYNCEDLYRICS.
  String? embeddedText;

  /// Synced lyrics from the tags (ID3 SYLT, millisecond timing), in file order.
  List<LyricsTimedLine>? embeddedTimedLines;
}

@HostApi()
abstract class LyricsHostApi {
  /// Reads the song's `.lrc` file and tag lyrics. A missing or unreadable source is null,
  /// never an error.
  @async
  SongLyricsFound readLyrics(int mediaStoreId, String path);

  /// Whether `.lrc` files can be read: Android 9 and older with the music permission, or a
  /// folder the user picked for lyrics that still has its grant.
  @async
  bool canReadLyricsFiles();

  /// Opens the system folder picker in the Music folder and keeps read access to the folder
  /// the user picks. Returns whether a folder was picked. Error `picker-busy` when the picker
  /// is already showing.
  @async
  bool requestLyricsFilesAccess();
}

// --- Sound engine (milestone 3) ---
// Kotlin owns and saves the sound settings, because the playback service applies them (and
// switches them when the output changes) also while Flutter is not running.

/// What kind of output a [SoundOutput] is.
enum SoundOutputKind { phoneSpeaker, wired, usb, bluetooth, other }

/// One parametric equalizer point: a peaking filter.
class EqPoint {
  EqPoint({required this.frequencyHz, required this.gainDb, required this.q});

  double frequencyHz;
  double gainDb;
  double q;
}

enum EqFilterType { lowShelf, peak, highShelf }

/// One filter of an AutoEq headphone correction.
class EqFilter {
  EqFilter({required this.type, required this.frequencyHz, required this.gainDb, required this.q});

  EqFilterType type;
  double frequencyHz;
  double gainDb;
  double q;
}

/// The sound settings of one output (design tonal-sound.js `defaults`).
class OutputSound {
  OutputSound({
    required this.isEqOn,
    required this.preset,
    required this.bassDb,
    required this.trebleDb,
    required this.points,
    required this.isPreampAuto,
    required this.preampDb,
    required this.autoEqId,
    required this.autoEqFilters,
    required this.isLevellingOn,
    required this.targetLufs,
    required this.isSofteningOn,
  });

  bool isEqOn;

  /// `flat`, `bass`, `vocal`, `treble`, `classical`, `night` or `custom`.
  String preset;

  /// Low shelf at 105 Hz and high shelf at 8 kHz, Q 0.7.
  double bassDb;
  double trebleDb;

  /// Up to 10 peaking points.
  List<EqPoint> points;

  /// Auto: minus the curve's peak, rounded up to 0.5 dB (design §6.16).
  bool isPreampAuto;

  /// Used when [isPreampAuto] is false.
  double preampDb;

  /// Id of the AutoEq model in the app's bundled index, or null for none.
  String? autoEqId;

  /// That model's filters, copied in so the playback service needs no asset. Applied before the
  /// user's own filters. Empty for none.
  List<EqFilter> autoEqFilters;

  bool isLevellingOn;

  /// −18, −14 or −11 LUFS.
  double targetLufs;

  /// "Soften loud parts": works only while levelling is on.
  bool isSofteningOn;
}

class SoundOutput {
  SoundOutput({
    required this.id,
    required this.name,
    required this.kind,
    required this.isNew,
    required this.sound,
  });

  /// `phone`, `wired`, `usb`, or `bt:<Bluetooth name>` / `other:<device name>`.
  String id;

  /// The device's own name for Bluetooth and other devices; empty for the fixed outputs (Flutter
  /// shows their translated names).
  String name;
  SoundOutputKind kind;

  /// Connected for the first time and still on its starting settings (Flat).
  bool isNew;
  OutputSound sound;
}

class SoundState {
  SoundState({required this.activeOutputId, required this.outputs});

  /// The output music plays on now.
  String activeOutputId;

  /// Phone speaker, Wired and USB first, then the other devices, most recently connected first.
  List<SoundOutput> outputs;
}

/// Where a song's loudness comes from: the file's ReplayGain tag or the phone's measurement. The
/// other two have neither, so a typical loudness is assumed: the song was not measured yet, or
/// measuring it failed (silent, too short or damaged; the analysis job does not keep which).
enum LoudnessOrigin { tag, measured, notMeasuredYet, cantBeMeasured }

/// How loud a song is and what loudness levelling does to it on the output in use.
class LevelledSong {
  LevelledSong({
    required this.loudnessLufs,
    required this.origin,
    required this.isLevellingOn,
    required this.targetLufs,
    required this.gainDb,
    required this.missingDb,
    required this.isFromNextStart,
    required this.outputKind,
    required this.outputName,
    required this.isSofteningOn,
  });

  double loudnessLufs;
  LoudnessOrigin origin;

  /// The switch and target of the output in use.
  bool isLevellingOn;
  double targetLufs;

  /// How much the player turns the song up (above 0) or down; 0 while levelling is off.
  double gainDb;

  /// What the limits of the gain leave out: above 0 the song stays that much softer than the
  /// target, below 0 that much louder. 0 when the song reaches the target or levelling is off.
  double missingDb;

  /// The song is in the player with an older loudness (it was measured since), so this gain comes
  /// the next time it starts.
  bool isFromNextStart;

  /// The output in use, named as in [SoundOutput].
  SoundOutputKind outputKind;
  String outputName;

  /// Levelling and "Soften loud parts" are on: loud parts are turned down on top of [gainDb].
  bool isSofteningOn;
}

@HostApi()
abstract class SoundHostApi {
  @async
  SoundState getSoundState();

  /// Saves one output's settings and applies them at once if it plays now. Creates the output if
  /// it was forgotten (Undo). Clears [SoundOutput.isNew]. One call per change. Fails when it can't be
  /// written, as on a full phone: it plays all the same, and the next call writes it too.
  @async
  void setOutputSound(SoundOutput output);

  /// Forgets a Bluetooth or other device and its settings. Not for the fixed outputs or the
  /// output that plays now.
  @async
  void forgetOutput(String outputId);

  // Backup (milestone 4 leftovers).

  /// The whole sound settings file (`filesDir/sound_settings.json`) as JSON text, for a backup.
  @async
  String exportSoundSettings();

  /// Replaces every output's settings with [settingsJson] (text from [exportSoundSettings]) and
  /// applies the playing output's at once. Throws (`invalid-sound-settings`) for text that is not
  /// such a file; nothing changes then.
  @async
  void importSoundSettings(String settingsJson);

  /// Saves measured loudness (LUFS) by MediaStore id, as the analysis job does for a song it
  /// measured: a restored backup brings many songs' at once. Null removes a loudness that is no
  /// longer right (a trimmed song). Returns when it is on the disk.
  @async
  void saveMeasuredLoudness(Map<int, double?> lufsByMediaStoreId);

  /// Replaces every song's BPM by MediaStore id, for the delay effect: playback needs it also while
  /// Flutter is not running. Returns when it is on the disk.
  @async
  void replaceSongTempos(Map<int, double> bpmByMediaStoreId);

  /// How loud a song is and what levelling does to it, playing or not. Reads the file's tags.
  /// Null when the file can't be read.
  @async
  LevelledSong? getLevelledSong(int songId, int mediaStoreId);
}

/// Kotlin → Flutter: sent when the output changes or a new device connects.
@FlutterApi()
abstract class SoundEvents {
  void onSoundStateChanged(SoundState state);

  /// The answers of [SoundHostApi.getLevelledSong] may be different now: another output, switch,
  /// target or measurement, or the player started a song. [mediaStoreId]: the only song it is
  /// about (measured, failed or queued again); null when it may be any song.
  void onLevellingChanged(int? mediaStoreId);
}

// Sound effects: one set for every song and output.

enum ReverbRoom { smallRoom, stage, hall }

/// Amounts are percent, 0 = off.
class SoundEffects {
  SoundEffects({
    required this.isOn,
    required this.reverb,
    required this.room,
    required this.delay,
    required this.chorus,
    required this.flanger,
    required this.lowerVocals,
    required this.stereoWidth,
    required this.lofi,
    required this.compressor,
    required this.eightD,
    required this.filter,
    required this.phaser,
    required this.settings,
  });

  /// False plays the original and keeps the amounts.
  bool isOn;
  int reverb;
  ReverbRoom room;
  int delay;
  int chorus;
  int flanger;
  int lowerVocals;

  /// -100 (mono) to 100 (double), 0 = original.
  int stereoWidth;
  int lofi;

  /// 0-100 each; 0 = off.
  int compressor;
  int eightD;
  int filter;
  int phaser;

  /// Each effect's own settings ("More controls") by name (`reverbDecay`, `delayFeedback`, ...), only those that
  /// differ from the standard; names the app does not know are dropped.
  Map<String, double> settings;
}

@HostApi()
abstract class EffectsHostApi {
  SoundEffects getSoundEffects();

  /// Plays with [effects] at once and saves them shortly after; many calls per second are fine.
  void setSoundEffects(SoundEffects effects);

  /// Answers once the effects that play are on the disk. Fails when they could not be written, as on
  /// a full phone: they play on, and the next [setSoundEffects] or call of this tries again.
  @async
  void whenSoundEffectsSaved();

  /// Whether the playing song is mono; the last one's answer while nothing plays.
  bool isSongMono();
}

/// Kotlin → Flutter: sent when the answer of [EffectsHostApi.isSongMono] changes.
@FlutterApi()
abstract class EffectsEvents {
  void onSongMonoChanged(bool isMono);
}

/// The levels of the sound that is heard now, for moving pictures ("Suzu on your desk").
@HostApi()
abstract class SoundLevelsHostApi {
  /// Sends [SoundLevelsEvents.onSoundLevels] from now on, while music plays.
  void startSoundLevels();

  void stopSoundLevels();
}

/// Kotlin → Flutter, about 20 times a second between start and stop; nothing while paused.
@FlutterApi()
abstract class SoundLevelsEvents {
  /// Twelve bands from low to high, each 0 to 1.
  void onSoundLevels(Float64List levels);
}

// ---------------------------------------------------------------------------
// Backup folder (milestone 4): binary files in a folder picked with
// `SystemHostApi.pickExportFolder`. Backups use it; other features may write
// their own files there too. Error codes: see BackupFolderBridge.

/// A file directly in the folder (subfolders are not listed).
class FolderFileInfo {
  FolderFileInfo({required this.name, required this.sizeBytes, required this.modifiedAtMs});

  String name;
  int sizeBytes;

  /// Milliseconds since 1970 (UTC); 0 when the provider does not say.
  int modifiedAtMs;
}

// Async because each call reads or writes storage.
@HostApi()
abstract class BackupFolderHostApi {
  /// Writes [bytes] into the folder at [treeUri] as [fileName], replacing a
  /// file of the same name. Returns the name the file was written under.
  @async
  String writeFile(String treeUri, String fileName, Uint8List bytes);

  /// As [writeFile], with the bytes of the app's own file at [sourcePath]: for files too big to
  /// send in one piece.
  @async
  String writeFileFrom(String treeUri, String fileName, String sourcePath);

  /// The files directly in the folder.
  @async
  List<FolderFileInfo> listFiles(String treeUri);

  /// Copies [fileName] in the folder into the app's cache and returns the copy's path; the caller
  /// deletes it. Null when the file holds more than [maxBytes], of which nothing stays.
  @async
  String? copyFile(String treeUri, String fileName, int maxBytes);

  /// Deletes [fileName] from the folder. Nothing happens when it is not there.
  @async
  void deleteFile(String treeUri, String fileName);
}

// ---------------------------------------------------------------------------
// A file picked in Android's file picker (lib/platform/android_file_picker_service.dart).

@HostApi()
abstract class PickedFileHostApi {
  /// Copies the picked file at the content address [uri] into the app's cache and returns the copy's
  /// path; the caller deletes it. Null when the file holds more than [maxBytes], of which nothing
  /// stays. Error code `picked-file-unreadable`.
  @async
  String? copyPickedFile(String uri, int maxBytes);
}

// ---------------------------------------------------------------------------
// Automatic backup while the app is closed: a daily WorkManager job (Kotlin `backup/`) starts a
// Flutter engine with no screen that runs `backgroundBackupMain` (lib/main.dart).
// docs/architecture.md › "Backup and restore".

/// What one run of the background backup did.
enum BackgroundBackupOutcome {
  /// A backup was saved in the folder.
  saved,

  /// Automatic backup is off, no folder is picked, or the last backup is recent enough.
  notDue,

  /// The folder could not be written (gone, access taken back, storage full).
  failed,
}

/// Called by the app's screen.
@HostApi()
abstract class AutomaticBackupHostApi {
  /// Starts the daily background check when [isOn] (automatic backup is on and a folder is
  /// picked), or cancels it.
  void setAutomaticBackup(bool isOn);

  /// Returns once no background backup is running, so the app reads its settings after the
  /// job wrote them. Returns at once when none runs.
  @async
  void waitForBackgroundBackup();
}

/// Called by `backgroundBackupMain` in the engine with no screen.
@HostApi()
abstract class BackgroundBackupJobHostApi {
  void reportFinished(BackgroundBackupOutcome outcome);
}

// ---------------------------------------------------------------------------
// Tag editor (milestone 4): read and safely change the tags inside music files.
// Kotlin `tageditor/` (TagLib), docs/architecture.md › "Tag editor".

/// Why a song's file can't be read or changed. Each file is fully saved or left as it was.
enum TagFileProblem {
  /// Not MP3, M4A/MP4, FLAC, OGG/OGA or OPUS (for example WAV, WMA or raw AAC).
  unsupportedFileType,

  /// Android 10 and older: the app may only change files from Android 11 on.
  androidTooOld,

  /// The file's storage is not mounted or can't be written (for example a removed SD card).
  storageNotWritable,

  /// Less free space in the app's cache than twice the file's size.
  notEnoughSpace,

  /// The user did not allow the app to change the file.
  accessDenied,

  /// The media store has no such song, or the file is gone.
  fileNotFound,

  /// The file's tags could not be read.
  readFailed,

  /// Writing the new tags failed; the file was left as it was.
  writeFailed,

  /// The written copy did not read back as expected; the file was left as it was.
  verifyFailed,

  /// Writing the file failed and putting the old file back failed too. The result's
  /// `rescuedPath` says where a copy of the old file is.
  restoreFailed,

  /// The app closed during an earlier save of this song, and the song is not put back yet
  /// (`SongRescueHostApi`). The file was left as it is.
  brokenEarlier,
}

/// One picture inside a song file (ID3 APIC, MP4 `covr`, FLAC/Ogg PICTURE), byte for byte.
class FilePicture {
  FilePicture({
    required this.data,
    required this.mimeType,
    required this.pictureType,
    required this.description,
  });

  Uint8List data;

  /// For example `image/jpeg` or `image/png`.
  String mimeType;

  /// TagLib's picture type name, for example "Front Cover".
  String pictureType;
  String description;
}

/// The editable tags of one song's file, as read from the file.
class SongFileTags {
  SongFileTags({
    required this.mediaStoreId,
    required this.tags,
    this.problem,
    this.pictureCount = 0,
  });

  int mediaStoreId;

  /// TITLE, ARTIST, ALBUM, ALBUMARTIST, GENRE, DATE and TRACKNUMBER, each with every value the
  /// file holds (several for multi-value artists or genres). A missing key means no value.
  /// The values are strings; the list is typed `Object?` because Pigeon's Dart side casts only
  /// the outer map, and a `List<String>` here fails at run time (`List<Object?>` arrives).
  Map<String, List<Object?>> tags;

  /// Set when the file could not be read, or is known not to be changeable (file type, Android
  /// version). [tags] is then empty.
  TagFileProblem? problem;

  /// How many pictures the file holds (0 when it could not be read).
  int pictureCount;
}

/// One picture of a song's file, its bytes in a file of the app's cache folder.
class PictureFile {
  PictureFile({
    required this.path,
    required this.sizeBytes,
    required this.mimeType,
    required this.pictureType,
    required this.description,
  });

  String path;
  int sizeBytes;

  /// These three as in [FilePicture].
  String mimeType;
  String pictureType;
  String description;
}

/// The pictures of one song's file, in file order, in a folder of their own that Flutter deletes
/// after use. No folder when the song has none.
class SongPictureFiles {
  SongPictureFiles({this.folder, required this.pictures});

  String? folder;
  List<PictureFile> pictures;
}

/// The new values for one song's file. Only the keys given change; an empty list removes the
/// tag. Every other tag in the file (covers, lyrics, anything else) stays.
class SongTagEdit {
  SongTagEdit({required this.mediaStoreId, required this.newTags, this.newPictures});

  int mediaStoreId;
  Map<String, List<String>> newTags;

  /// The file's pictures after the write: null keeps them, an empty list removes the cover.
  List<FilePicture>? newPictures;
}

/// What happened to one file.
class SongTagWriteResult {
  SongTagWriteResult({required this.mediaStoreId, this.problem, this.rescuedPath});

  int mediaStoreId;

  /// Null when the file was saved.
  TagFileProblem? problem;

  /// After `restoreFailed`: where the old file is, such as `Music/Rescued songs/Song.mp3`. Null
  /// when it could not be put there: the app keeps it and offers it again at its next start.
  String? rescuedPath;
}

// Async because each call reads or writes files, or shows the system prompt.
@HostApi()
abstract class TagEditorHostApi {
  /// The editable tags of each song, in the order given.
  @async
  List<SongFileTags> readTags(List<int> mediaStoreIds);

  /// Asks the user once (Android 11+, `MediaStore.createWriteRequest`) to let the app change
  /// these songs' files. Returns the ids the app may now change (all of them, or none when
  /// the user said no; none before Android 11).
  @async
  List<int> requestWriteAccess(List<int> mediaStoreIds);

  /// Writes one song's new tags through a checked copy, then has the media store read the file
  /// again. One call per file, so Flutter can show progress.
  @async
  SongTagWriteResult writeTags(SongTagEdit edit);

  /// Every picture in the song's file (for the tag backup and Undo), copied to files: together
  /// they can be too big for one answer. Throws when the song's file can't be read.
  @async
  SongPictureFiles readPictures(int mediaStoreId);

  /// Android's photo picker: the picked image as a front cover, or null when none was picked.
  /// Throws `picker-busy` when another system screen is open.
  @async
  FilePicture? pickCoverImage();
}

// ---------------------------------------------------------------------------
// Delete songs (select-delete): move song files to Android's trash and back, and drop songs
// before the current one from the queue. Kotlin `trash/` and `bridge/SongTrashBridge`,
// docs/architecture.md › "Delete songs".

/// What happened to a move to the trash or back.
class SongTrashResult {
  SongTrashResult({required this.changedIds, required this.isSupported});

  /// The songs that are now in the asked state (in the trash, or back out of it), in the
  /// order given. Songs the user did not allow, or that the media store no longer has, are
  /// left out.
  List<int> changedIds;

  /// False before Android 11, which has no trash: nothing was changed.
  bool isSupported;
}

/// Android 12's "Media management" special app access (`MANAGE_MEDIA`). While it is on,
/// `createTrashRequest` moves files in and out of the trash without Android's prompt.
enum MediaManagementAccess {
  /// Android 11 and older: there is no such access, so every move asks.
  notAvailable,

  /// The user has not turned it on: each move shows Android's prompt.
  off,

  /// Turned on: moves go through without a prompt.
  on,
}

// Async because each call may show Android's own "Allow … to move to trash?" prompt.
@HostApi()
abstract class SongTrashHostApi {
  /// Moves these songs' files to Android's trash (kept 30 days, then deleted). Files the app
  /// may already change move at once; the rest go in one system prompt
  /// (`MediaStore.createTrashRequest`). Error `picker-busy` while another prompt is open.
  @async
  SongTrashResult moveToTrash(List<int> mediaStoreIds);

  /// Takes these songs' files back out of the trash, the same way (at once where the app may
  /// change the file, one system prompt for the rest).
  @async
  SongTrashResult restoreFromTrash(List<int> mediaStoreIds);

  /// Whether "Media management" is on now; call again when the user comes back to the app.
  MediaManagementAccess getMediaManagementAccess();

  /// Opens Android's "Media management" page for this app (`Settings.ACTION_REQUEST_MANAGE_MEDIA`),
  /// or this app's page in the Settings app where a phone has no such page. Android 12+ only.
  @async
  void openMediaManagementSettings();
}

// Queue edits that keep the current song playing. Implemented by the player bridge.
@HostApi()
abstract class QueueEditHostApi {
  /// Replaces the songs from [fromIndex] up to (not including) [toIndex] with [items] in one
  /// change (Media3 `replaceMediaItems`). The range must not hold the current song, so it
  /// keeps playing; use it to drop or put back songs before the current one.
  @async
  void replaceRange(int fromIndex, int toIndex, List<QueueItem> items);

  /// Sets the songs before the current one, which is at [currentIndex], to [before], and those
  /// from [fromIndex] to the end of the queue to [upcoming]. The current song and the ones between
  /// it and [fromIndex] stay, so it plays on without a gap.
  @async
  void replaceAroundCurrent(
    int currentIndex,
    List<QueueItem> before,
    int fromIndex,
    List<QueueItem> upcoming,
  );

  /// Gives these songs, wherever they are in the queue, their new title, artist and album in one
  /// change. The current song plays on.
  @async
  void updateSongFacts(List<QueueItem> items);
}

// ---- Android Auto and Bluetooth (milestone 6) ----

/// The car's browse tree data and the Bluetooth auto-play switch. Kotlin owns both: the car and
/// a Bluetooth connection may need them while Flutter is not running.
@HostApi()
abstract class CarHostApi {
  /// Saves the car library snapshot (JSON, format in docs/architecture.md › Android Auto) and
  /// refreshes what the car shows. Error code `car-library-invalid` for a snapshot Kotlin can't
  /// read; the old one is kept.
  @async
  void setCarLibrary(String snapshotJson);

  /// Settings › Car and Bluetooth › "Start playing when Bluetooth connects". Off by default.
  @async
  bool isBluetoothAutoPlayOn();

  @async
  void setBluetoothAutoPlay(bool isOn);
}

// ---- Settings › Playback ----

/// What the Kotlin player does between songs and around pauses (Settings › Playback). Flutter
/// saves the choices (they are backed up) and sends all of them after each change and at start;
/// Kotlin keeps a copy, because the playback service also runs while Flutter is not running.
class PlaybackSettings {
  PlaybackSettings({
    required this.isGapless,
    required this.songFadeMs,
    required this.pauseFadeMs,
    required this.isResumeAfterCallOn,
    required this.isPlayOnHeadphonesOn,
    required this.isSkipSilenceOn,
    required this.isKeepQueueOn,
  });

  /// On: the encoder's silence at the start and end of each file is cut (Media3's gapless
  /// playback). Off: it is kept, so a short gap can be heard between songs.
  bool isGapless;

  /// Fade between songs: the whole change from one song to the next, in ms (0 = off). The end
  /// of a song fades out over the first half, the next song fades in over the second half.
  int songFadeMs;

  /// Fade on pause and play: how long the volume eases out before a pause and in after play,
  /// in ms (0 = a hard stop).
  int pauseFadeMs;

  /// Music paused by a phone call plays again when the call ends.
  bool isResumeAfterCallOn;

  /// Plugging in wired or USB headphones starts the loaded music.
  bool isPlayOnHeadphonesOn;

  /// Long quiet parts at the start and end of songs are skipped.
  bool isSkipSilenceOn;

  /// The queue also comes back after the user closed the app or dismissed the media card. Only an
  /// emptied queue is forgotten then.
  bool isKeepQueueOn;
}

@HostApi()
abstract class PlaybackSettingsHostApi {
  /// Applies [settings] to the player at once and keeps them for the playback service. Fails when they
  /// can't be written, as on a full phone: the player follows them all the same.
  @async
  void setPlaybackSettings(PlaybackSettings settings);
}

/// A queue the playback service replaced by itself.
class ServiceQueueReplacement {
  ServiceQueueReplacement({
    required this.songIds,
    required this.source,
    this.listKind,
    this.listId,
    this.listName,
  });

  /// The app's song ids in queue order.
  List<int> songIds;

  /// `widgetShuffleAll` (the home-screen widget) or `carShuffleAll` (Android Auto): the whole
  /// library in random order. `carList`: a list or song started from Android Auto.
  String source;

  /// Which list, for `carList`: the name of a Dart ListSource (`playlist`).
  String? listKind;

  /// Which playlist, smart playlist or mix (its index) it is.
  int? listId;

  /// The list's name as the app shows it. Null or empty when the app has its own word for it
  /// (Favourites, an unknown artist).
  String? listName;
}

// ---------------------------------------------------------------------------
// Trim song: cut silence off a song's start or end and save the file in place (same MediaStore
// id). Kotlin `trim/` and `bridge/TrimBridge`, docs/architecture.md › "Trim song".

/// What the trim page needs to know about a song's file before it shows the waveform.
class TrimSongInfo {
  TrimSongInfo({
    required this.fileType,
    required this.isSupported,
    required this.durationMs,
    required this.canChangeFiles,
    required this.androidVersion,
  });

  /// The file's extension in lower case (`mp3`, `wav`, `m4a`, `flac`…).
  String fileType;

  /// Whether the app can cut this file without changing its type.
  bool isSupported;

  /// The song's length as the media store knows it.
  int durationMs;

  /// False on Android 10 and older, where the app can't change files.
  bool canChangeFiles;

  /// The phone's Android version as people know it (`10`, `16`).
  String androidVersion;
}

/// A song's waveform in blocks of about 23 ms: small enough (155 KB for an hour) to cross the
/// bridge once and stay with the page, which zooms and scrolls without asking again.
class TrimWaveformData {
  TrimWaveformData({required this.levels, required this.blockMs, required this.durationMs});

  /// The loudest sample of each block, 0–255, where 255 is the song's loudest one.
  Uint8List levels;

  /// How long one block is.
  double blockMs;

  /// The length of the decoded sound. The media store's can be far off (an MP3 of changing
  /// bitrate without a header).
  int durationMs;
}

/// Why a trim left the file as it was.
enum TrimProblem {
  /// A file type the app can't cut (see `TrimSongInfo.isSupported`).
  unsupportedFileType,

  /// Android 10 and older: the app may only change files from Android 11 on.
  androidTooOld,

  /// The file's storage is not mounted or can't be written.
  storageNotWritable,

  /// Less free space in the app's cache than twice the file's size.
  notEnoughSpace,

  /// The user did not allow the app to change the file.
  accessDenied,

  /// The media store has no such song, or the file is gone.
  fileNotFound,

  /// The kept part is shorter than 1 s, or the times are outside the song.
  badRange,

  /// The file's audio could not be read or cut (for example an MP3 with no valid frames).
  cutFailed,

  /// The cut copy did not decode, or its length was not the expected one.
  verifyFailed,

  /// Writing the file failed; the old file was put back.
  writeFailed,

  /// Writing the file failed and putting the old file back failed too. The result's
  /// `rescuedPath` says where a copy of the old file is.
  restoreFailed,

  /// The app closed during an earlier save of this song, and the song is not put back yet
  /// (`SongRescueHostApi`). The file was left as it is.
  brokenEarlier,
}

/// What a trim did.
class TrimResult {
  TrimResult({
    this.problem,
    required this.durationMs,
    required this.sizeBytes,
    required this.dateModifiedSec,
    this.rescuedPath,
    this.androidDurationMs,
  });

  /// Null when the file was cut and saved.
  TrimProblem? problem;

  /// The song's new length (the old one when [problem] is set).
  int durationMs;

  /// The cut file's, from the media store; 0 while it has not read that file.
  int sizeBytes;
  int dateModifiedSec;

  /// As in [SongTagWriteResult].
  String? rescuedPath;

  /// The media store's length of the cut file, which the next scan finds (only a guess for an MP3
  /// without a length header); null when [problem] is set or it has not read the file.
  int? androidDurationMs;
}

// Async because each call decodes or writes files, or shows the system prompt.
/// How many platform decoders may read one song side by side (tuning.json `trimSong`): one
/// decoder's speed is mostly the time each packet takes to go to Android's decoder and back.
class TrimDecoding {
  TrimDecoding({required this.decodersPerCore, required this.maxDecoders});

  int decodersPerCore;
  int maxDecoders;
}

@HostApi()
abstract class TrimHostApi {
  /// The song's file type, whether it can be cut, and its length.
  @async
  TrimSongInfo readTrimInfo(int mediaStoreId);

  /// The whole song's waveform. [decoding] says how many decoders may read it side by side.
  @async
  TrimWaveformData loadWaveform(int mediaStoreId, TrimDecoding decoding);

  /// Asks for write access (one system prompt, not again when already granted), cuts the song
  /// to [startMs]–[endMs] through a checked copy in the cache, writes it over the file and has
  /// the media store read it again. [shownMs] is the song's length as the page showed it: an
  /// [endMs] there keeps the song to its end, and a song of another length is left as it is.
  @async
  TrimResult trimSong(int mediaStoreId, int startMs, int endMs, int shownMs, TrimDecoding decoding);

  /// Plays [fromMs]–[toMs] of the song on a small player of its own (not the app's queue).
  @async
  void startPreview(int mediaStoreId, int fromMs, int toMs);

  @async
  void stopPreview();

  /// The part of the app's view (in pixels) where a swipe from the side drags a trim handle
  /// instead of going Back. An empty box gives the sides back to Android.
  void setHandleArea(int left, int top, int right, int bottom);
}

/// Kotlin → Flutter: what the preview player does.
@FlutterApi()
abstract class TrimEvents {
  /// Sound started or paused at [positionMs] of the song (starting takes a moment).
  void onPreviewPlaying(bool isPlaying, int positionMs);

  /// The preview reached its end or failed.
  void onPreviewEnded();

  /// The cut is made and checked, and the song's file is written next: the player moves on first.
  @async
  void onBeforeWrite();
}

// ---------------------------------------------------------------------------
// Export › "Playlist and its songs": one .zip with the playlist file and copies of the song
// files. Kotlin `zip/`; error codes: see SongZipBridge.

/// One song file to put in the zip.
class ZipSong {
  ZipSong({required this.mediaStoreId, required this.nameInZip});

  int mediaStoreId;

  /// A plain file name without folders; no two in one zip are the same.
  String nameInZip;
}

class SongZipRequest {
  SongZipRequest({
    required this.zipName,
    required this.playlistFileName,
    required this.playlistText,
    required this.songs,
    this.treeUri,
  });

  /// `Long drive.zip`. When the folder has that name, Android adds a number.
  String zipName;
  String playlistFileName;
  String playlistText;
  List<ZipSong> songs;

  /// The folder from `SystemHostApi.pickExportFolder`; null for Download.
  String? treeUri;
}

@HostApi()
abstract class SongZipHostApi {
  /// Whether the app may write into Download without asking (Android 10 and newer). Otherwise
  /// the user picks a folder.
  bool canSaveToDownload();

  /// The size of each song's file now, in the order given; null for a file that can't be read.
  @async
  List<int?> songFileSizes(List<int> mediaStoreIds);

  /// Writes the zip and returns the name it got. On any failure, and on [cancelZip], no file is
  /// left behind.
  @async
  String saveZip(SongZipRequest request);

  /// Stops [saveZip], which then fails with `zip-cancelled`; too late, and it ends as saved.
  void cancelZip();

  /// The name of a zip that was not finished because the app closed, once; its half file is
  /// deleted. Null when there is none.
  @async
  String? takeInterruptedZip();
}

/// Kotlin → Flutter, while [SongZipHostApi.saveZip] runs.
@FlutterApi()
abstract class SongZipEvents {
  /// Song bytes copied so far.
  void onZipProgress(int copiedBytes);
}

// ---------------------------------------------------------------------------
// Songs the app's end broke while they were trimmed or their tags saved. Kotlin `songwrite/`,
// docs/architecture.md › "Writing a song's file".

/// A song that is cut off, whose old file the app still has.
class BrokenSong {
  BrokenSong({required this.mediaStoreId, required this.fileName, required this.path});

  int mediaStoreId;
  String fileName;

  /// The file's full path, as in [SongRecord].
  String path;
}

enum SongPutBackOutcome {
  /// The song is as it was before the save.
  putBack,

  /// The user did not allow the app to change the file; asked again at the next start.
  accessDenied,

  /// The file is gone or can't be written. See [SongPutBackResult.rescuedPath].
  failed,
}

class SongPutBackResult {
  SongPutBackResult({required this.outcome, this.rescuedPath, this.otherFilePath});

  SongPutBackOutcome outcome;

  /// As in [SongTagWriteResult].
  String? rescuedPath;

  /// Where the file is now that lay in the song's place and was not the song, such as
  /// `Music/Rescued songs/Song.mp3` (the user copied it there); null when there was none.
  String? otherFilePath;
}

@HostApi()
abstract class SongRescueHostApi {
  /// The broken songs. Songs that turn out to be whole are tidied up without a word.
  @async
  List<BrokenSong> findBrokenSongs();

  /// Asks for write access (Android's prompt), writes the old file back and checks it.
  @async
  SongPutBackResult putSongBack(int mediaStoreId);
}

/// Kotlin → Flutter, during [SongRescueHostApi.putSongBack].
@FlutterApi()
abstract class SongRescueEvents {
  /// The user allowed it, and the song's file is written next: the player moves on first.
  @async
  void onBeforePutBack();
}

// ---------------------------------------------------------------------------
// Android's "High contrast text". Flutter's engine does not report it on Android
// (`MediaQuery.highContrastOf` is always false there).

@HostApi()
abstract class ContrastHostApi {
  bool isHighContrastText();
}

/// Kotlin → Flutter: the user turned the setting on or off.
@FlutterApi()
abstract class ContrastEvents {
  void onHighContrastTextChanged(bool isOn);
}

// ---------------------------------------------------------------------------
// Android's "Time to take action" (Settings › Accessibility), for people who need messages with a
// button to stay longer.

@HostApi()
abstract class TimeToActHostApi {
  /// How long a message with a button that normally stays [normalMs] should stay: [normalMs] or
  /// longer.
  int recommendedMs(int normalMs);
}

// ---------------------------------------------------------------------------
// The app's language, for the texts Kotlin shows: notifications, widgets, Android Auto. Kotlin
// `language/AppLanguage`.

@HostApi()
abstract class AppLanguageHostApi {
  /// [languageTag]: the one picked in Settings › App language ("de"); null follows the phone.
  /// Kotlin keeps it for when Flutter does not run.
  void setAppLanguage(String? languageTag);
}

// ---------------------------------------------------------------------------
// Chords to play along: one song's chords, beats and key, found on the phone when the user asks.
// Kotlin `analysis/chords/` and `bridge/ChordBridge`, docs/architecture.md › "Chords".

enum ChordModelChoice { fast, detailed }

/// Pitch classes: 0 = C … 11 = B. [rootPitchClass] null = no chord. [quality] "" = major.
class ChordData {
  ChordData({
    required this.startMs,
    required this.endMs,
    required this.rootPitchClass,
    required this.quality,
    required this.bassPitchClass,
  });

  int startMs;
  int endMs;
  int? rootPitchClass;
  String quality;
  int? bassPitchClass;
}

class SongChordsData {
  SongChordsData({
    required this.chords,
    required this.beatsMs,
    required this.keyPitchClass,
    required this.isMinorKey,
  });

  List<ChordData> chords;
  List<int> beatsMs;
  int? keyPitchClass;
  bool isMinorKey;
}

enum ChordFailureReason { modelMissing, unreadableSong, notEnoughMemory, other }

@HostApi()
abstract class ChordHostApi {
  /// The app listens to [ChordEvents] from now on. Chords finished before, while nothing listened
  /// (the app was closed, the work went on), are sent now, each once.
  void startEvents();

  /// Returns at once; the events tell the rest. One song at a time, in the order asked. Again for
  /// the same song and model while it waits or runs does nothing. [title] is for the notification.
  void analyse(int songId, String uri, String title, ChordModelChoice model);

  /// Stops the song's analysis, both models. Sends no event.
  void cancel(int songId);
}

/// Kotlin → Flutter.
@FlutterApi()
abstract class ChordEvents {
  /// [done] is 0..1, sent for each percent.
  void onProgress(int songId, ChordModelChoice model, double done);

  void onFinished(int songId, ChordModelChoice model, SongChordsData chords);

  void onFailed(int songId, ChordModelChoice model, ChordFailureReason reason);
}

/// What "Analyse chords for all songs" is doing.
enum LibraryChordsActivity { idle, running, waitingForCharging, waitingForSongAnalysis }

class LibraryChordsSongData {
  LibraryChordsSongData({required this.mediaStoreId, required this.durationMs});

  int mediaStoreId;
  int durationMs;
}

class LibraryChordsStatusData {
  LibraryChordsStatusData({
    required this.activity,
    required this.model,
    required this.doneCount,
    required this.totalCount,
    required this.failedIds,
    required this.givenUpIds,
    required this.waitingResultCount,
    required this.fastWorkPerMusic,
    required this.detailedWorkPerMusic,
  });

  LibraryChordsActivity activity;

  /// Of the run now, or of the last one.
  ChordModelChoice model;

  /// Songs of the run that are done, the failed ones too. Kept when the run has ended by itself; both counts are 0
  /// after Stop.
  int doneCount;
  int totalCount;

  /// MediaStore ids: songs of this run without a result, and songs no run tries again in this app build because
  /// the app ended on them.
  List<int> failedIds;
  List<int> givenUpIds;

  /// Results to take with [LibraryChordsHostApi.takeResults].
  int waitingResultCount;

  /// This phone's time of work for each second of music; null until some songs were measured.
  double? fastWorkPerMusic;
  double? detailedWorkPerMusic;
}

class LibraryChordsResultData {
  LibraryChordsResultData({
    required this.mediaStoreId,
    required this.durationMs,
    required this.model,
    required this.chords,
  });

  int mediaStoreId;

  /// The song's length when its analysis started.
  int durationMs;
  ChordModelChoice model;
  SongChordsData chords;
}

/// The chords of all songs, one after another. The run and its results are on disk, so it goes on without the app and
/// after a restart. Songs the user opens ([ChordHostApi]) and the song analysis go first.
@HostApi()
abstract class LibraryChordsHostApi {
  /// A new run over [songs], in place of the one before.
  @async
  void start(List<LibraryChordsSongData> songs, ChordModelChoice model, bool onlyWhileCharging);

  /// All songs without chords now: the run follows the library. Does nothing without a run.
  @async
  void follow(List<LibraryChordsSongData> songs);

  @async
  void setOnlyWhileCharging(bool onlyWhileCharging);

  /// False while the AI features are off: the run waits.
  @async
  void setAllowed(bool isAllowed);

  @async
  void stop();

  /// As [AnalysisHostApi]'s.
  @async
  void songFilesChanged(List<int> mediaStoreIds, bool isSoundSame);

  @async
  LibraryChordsStatusData getStatus();

  /// Up to [maxCount] results, oldest first. They stay until [confirmResults].
  @async
  List<LibraryChordsResultData> takeResults(int maxCount);

  @async
  void confirmResults(List<int> mediaStoreIds);
}

/// Kotlin → Flutter.
@FlutterApi()
abstract class LibraryChordsEvents {
  void onStatusChanged(LibraryChordsStatusData status);
}

// ---------------------------------------------------------------------------
// "Save as a song file": a song as a new file, with the sound as it is heard now. The save goes on
// without this screen, one at a time.

/// Why a song file could not be saved. A call that fails for one of these has it as the details of
/// its error.
enum SongFileProblemData {
  nameTaken,
  noSpace,
  folderUnavailable,
  songUnreadable,
  notSupported,
  tooLarge,
  writeFailed,
}

class SongFilePlanData {
  SongFilePlanData({
    required this.extension,
    required this.kbps,
    required this.expectedBytes,
    required this.neededBytes,
    required this.freeBytes,
    required this.problem,
  });

  /// Of the new file, without the dot. For a song that can't be saved, the song's own ("wma"); empty
  /// when that is not known either.
  String extension;

  /// Null for a lossless file.
  int? kbps;

  /// 0, like [neededBytes], for a song that can't be saved.
  int expectedBytes;
  int neededBytes;
  int? freeBytes;
  SongFileProblemData? problem;
}

class SongFileRequestData {
  SongFileRequestData({
    required this.mediaStoreId,
    required this.songId,
    required this.title,
    required this.nameWithoutExtension,
    required this.treeUri,
    required this.withEqualizer,
  });

  int mediaStoreId;
  int songId;
  String title;
  String nameWithoutExtension;

  /// Null for Music/Suzu.
  String? treeUri;
  bool withEqualizer;
}

/// Running, saved ([savedBytes]), failed ([problem]), or else cancelled.
class SongFileStatusData {
  SongFileStatusData({
    required this.songId,
    required this.fileName,
    required this.percent,
    required this.isRunning,
    required this.problem,
    required this.savedMediaStoreId,
    required this.savedBytes,
    required this.folder,
    required this.hasEqualizer,
  });

  int songId;

  /// The name asked for; of a saved file the one it has.
  String fileName;

  /// 0 to 100. Null while the song does not say how long it is, and after a save that did not work.
  int? percent;
  bool isRunning;
  SongFileProblemData? problem;
  int? savedMediaStoreId;
  int? savedBytes;

  /// Null for Music/Suzu.
  ExportFolder? folder;
  bool hasEqualizer;
}

@HostApi()
abstract class SongFileHostApi {
  @async
  SongFilePlanData plan(int mediaStoreId, String? treeUri);

  /// The names of all files in the folder.
  @async
  List<String> namesIn(String? treeUri);

  /// Takes the sound as it is now. After a save that failed with its file finished, the same request
  /// (maybe with another name or folder) only copies that file. False while another save runs.
  @async
  bool start(SongFileRequestData request);

  /// Answers after the last [SongFileEvents.onSongFileStatus] of the save.
  @async
  void cancel();

  /// The save that is running, or null.
  @async
  SongFileStatusData? getStatus();

  /// The end of the last save was seen, and nobody will try it again.
  @async
  void closed();

  /// The name of a file that the app's end cut off, once.
  @async
  String? takeInterrupted();
}

/// Kotlin → Flutter.
@FlutterApi()
abstract class SongFileEvents {
  /// Each step, and the end once.
  void onSongFileStatus(SongFileStatusData status);
}

// ---------------------------------------------------------------------------
// A full backup: the small backup and every song in one zip, in the picked folder. The work goes on
// without this screen, one at a time.

class FullBackupSongData {
  FullBackupSongData({
    required this.mediaStoreId,
    required this.path,
    required this.title,
    required this.isMissing,
  });

  int mediaStoreId;
  String path;

  /// To name the song if it can't be read.
  String title;

  /// The last scan did not find it: its file was deleted, or its card was out.
  bool isMissing;
}

/// How large a full backup may be in ways other than bytes. The same when one is written and read.
class FullBackupLimitsData {
  FullBackupLimitsData({
    required this.maxEntries,
    required this.maxListBytes,
    required this.maxNamePartBytes,
    required this.maxNameParts,
  });

  /// Files in the zip.
  int maxEntries;

  /// The zip's list of files.
  int maxListBytes;

  /// The name of one file or folder.
  int maxNamePartBytes;

  /// Folders above each other, with the file itself.
  int maxNameParts;
}

class FullBackupRequestData {
  FullBackupRequestData({
    required this.smallZipPath,
    required this.treeUri,
    required this.songs,
    required this.songBytes,
    required this.limits,
    required this.maxMusicListBytes,
  });

  /// The usual backup, in the app's own storage.
  String smallZipPath;
  String treeUri;
  List<FullBackupSongData> songs;

  /// All songs that are not missing together, as the library knows it.
  int songBytes;
  FullBackupLimitsData limits;

  /// The list of songs, `music.json`: no restore reads a larger one.
  int maxMusicListBytes;
}

/// How a full backup ended. Only after [saved] is there a new file in the folder.
enum FullBackupEndData {
  saved,

  /// With `neededBytes` and, when the storage says it, `freeBytes`.
  noRoom,

  /// The card holds no file as large as `neededBytes` (4 GB or more).
  cardLimit,

  /// The folder is gone, the app may no longer use it, or it can't rename files.
  folderGone,

  /// Not one song could be read; they are in `leftOut`.
  noSongReadable,

  /// By the user.
  stopped,

  /// Android ended the work or the app.
  cutOff,
  failed,
}

class FullBackupLeftOutData {
  FullBackupLeftOutData({required this.path, required this.title, required this.reason});

  String path;
  String title;

  /// Android's own words, in English.
  String reason;
}

/// Running while [end] is null.
class FullBackupStateData {
  FullBackupStateData({
    required this.end,
    required this.folder,
    required this.songCount,
    required this.songsDone,
    required this.percent,
    required this.fileName,
    required this.savedBytes,
    required this.leftOut,
    required this.neededBytes,
    required this.freeBytes,
  });

  FullBackupEndData? end;

  /// Null only for a [FullBackupEndData.cutOff] of which no more is known.
  ExportFolder? folder;

  /// While running all songs that were asked for; after [FullBackupEndData.saved] those in the
  /// backup; else null.
  int? songCount;

  /// Null after the end.
  int? songsDone;

  /// 0 to 100. Null after the end, and while running until the room is checked and the copying starts.
  int? percent;

  /// Of the saved file; of a cut-off one the name it was to get, if it is known.
  String? fileName;
  int? savedBytes;

  /// Empty but for [FullBackupEndData.saved] and [FullBackupEndData.noSongReadable].
  List<FullBackupLeftOutData> leftOut;
  int? neededBytes;
  int? freeBytes;
}

@HostApi()
abstract class FullBackupHostApi {
  /// True: the file at `smallZipPath` was taken over (moved) and the backup runs. False while
  /// another one runs; the file is then still there. Fails when the file can't be taken over.
  @async
  bool startBackup(FullBackupRequestData request);

  /// Answers after the last [FullBackupEvents.onFullBackupChanged] of the backup.
  @async
  void stop();

  /// The backup that is running, or how the last one ended, also in an earlier run of the app, until
  /// [forgetEnd]. Null when there is nothing to tell.
  @async
  FullBackupStateData? state();

  /// The user has seen the end. Nothing happens while a backup runs.
  @async
  void forgetEnd();
}

/// Kotlin → Flutter.
@FlutterApi()
abstract class FullBackupEvents {
  /// The start, each step and the end; at most 200 for each backup. Also, soon after the app's start,
  /// that an earlier one was cut off.
  void onFullBackupChanged(FullBackupStateData state);
}

// ---------------------------------------------------------------------------
// Songs back from a full backup. Everything but the songs goes the way of a usual backup, from the
// small one inside. One job at a time: a restore is refused while a backup runs, and the other way
// round. Error code of all calls: `song-restore`.

/// How large the parts of a picked backup may be, as anybody can have made it.
class SongRestoreLimitsData {
  SongRestoreLimitsData({
    required this.zip,
    required this.maxMusicListBytes,
    required this.maxBackupBytes,
    required this.maxAnalysisBytes,
    required this.maxEmbeddingsBytes,
    required this.maxChordsBytes,
  });

  FullBackupLimitsData zip;

  /// `music.json`, the list of songs.
  int maxMusicListBytes;

  /// `backup.json`.
  int maxBackupBytes;

  /// `analysis.json`.
  int maxAnalysisBytes;

  /// `embeddings.bin`.
  int maxEmbeddingsBytes;

  /// `chords.json`.
  int maxChordsBytes;
}

enum OpenedBackupKind {
  /// With songs. All other fields of [OpenedBackupData] belong to it.
  full,

  /// A backup without songs: read it as always.
  small,
  noBackup,
  damaged,

  /// Made by a newer version of the app.
  newerVersion,

  /// A cloud app gives the file only from front to back, so its songs can't be reached. It can still
  /// be a [small] one: try that first.
  notSeekable,
}

/// What a restore would do now. The first five are all songs in the backup together.
class SongRestoreCountsData {
  SongRestoreCountsData({
    required this.toAdd,
    required this.hereAlready,
    required this.inTheWay,
    required this.twins,
    required this.notRestorable,
    required this.toOtherFolder,
    required this.songBytes,
    required this.neededBytes,
    required this.freeBytes,
    required this.hasRoom,
  });

  int toAdd;
  int hereAlready;

  /// Another file has the song's place and stays; the song is left out.
  int inTheWay;

  /// Twice in the backup, byte for byte, for one place: written once.
  int twins;

  /// Damaged, no songs, or not for this version.
  int notRestorable;

  /// Of [toAdd]: they go below Music, as Android doesn't let the app write to their old folder.
  int toOtherFolder;

  /// Of the songs to add.
  int songBytes;

  /// With some spare room.
  int neededBytes;

  /// Null when the phone doesn't say it.
  int? freeBytes;
  bool hasRoom;
}

class OpenedBackupData {
  OpenedBackupData({
    required this.kind,
    required this.smallZipPath,
    required this.counts,
    required this.damagedFiles,
    required this.neverInBackup,
  });

  OpenedBackupKind kind;

  /// A usual backup in the cache, to be read as always. The caller deletes it, unless
  /// [SongRestoreHostApi.startRestore] took it.
  String? smallZipPath;
  SongRestoreCountsData? counts;

  /// Names of the app's own files that are damaged and so not in the small backup.
  List<String> damagedFiles;

  /// Songs that could not be read when the backup was made.
  int neverInBackup;
}

class SongRestoreRequestData {
  SongRestoreRequestData({
    required this.uri,
    required this.smallZipPath,
    required this.songCount,
    required this.limits,
  });

  /// The picked backup, as in [SongRestoreHostApi.openBackup].
  String uri;

  /// [OpenedBackupData.smallZipPath].
  String smallZipPath;

  /// [SongRestoreCountsData.toAdd].
  int songCount;
  SongRestoreLimitsData limits;
}

/// How a restore of songs ended. Songs that are back stay in every case. Only after [songsBack] do
/// playlists wait ([SongRestoreHostApi.unfinishedRestore]).
enum SongRestoreEndData {
  /// Every song is through: here, or left out with its reason.
  songsBack,

  /// With `neededBytes` and, when the phone says it, `freeBytes`.
  noRoom,

  /// The backup can't be read any more: a card taken out, or the app may no longer read the file.
  zipGone,

  /// By the user.
  stopped,

  /// Android ended the work or the app.
  cutOff,
  failed,
}

/// Running while [end] is null.
class SongRestoreStateData {
  SongRestoreStateData({
    required this.end,
    required this.songsDone,
    required this.songCount,
    required this.percent,
    required this.addedSongs,
    required this.neededBytes,
    required this.freeBytes,
  });

  SongRestoreEndData? end;

  /// Of the songs to add. Null after the end, like [songCount] and [percent] (0 to 100).
  int? songsDone;
  int? songCount;
  int? percent;

  /// Songs that this restore put on the phone. Null while it runs, and when nobody could count them.
  int? addedSongs;
  int? neededBytes;
  int? freeBytes;
}

/// The songs of a backup are back, its playlists are not restored yet.
class UnfinishedRestoreData {
  UnfinishedRestoreData({
    required this.id,
    required this.smallZipPath,
    required this.pieceCount,
    required this.added,
    required this.hereAlready,
    required this.leftOut,
  });

  String id;

  /// A usual backup, to be read as always. Not to be deleted: see
  /// [SongRestoreHostApi.forgetUnfinishedRestore].
  String smallZipPath;

  /// Of [SongRestoreHostApi.placedSongs].
  int pieceCount;

  /// With [hereAlready] and [leftOut] all songs in the backup.
  int added;
  int hereAlready;
  int leftOut;
}

/// Why a song of the backup is not on the phone.
enum SongLeftOutReason {
  /// Its bytes in the backup are not those that were saved.
  damaged,

  /// The file is no song.
  noSong,

  /// Its place or kind is one that this version of the app doesn't restore.
  notSupported,

  /// Another file has its place: `fileInTheWay`.
  inTheWay,

  /// Android did not take it.
  writeFailed,

  /// It could not be read when the backup was made. `fileInTheWay` is then the file at its old path,
  /// if there is one.
  neverInBackup,
}

/// A song of the backup: on this phone at [pathHere], or left out because of [reason].
class PlacedSongData {
  PlacedSongData({
    required this.path,
    required this.pathHere,
    required this.isNew,
    required this.reason,
    required this.fileInTheWay,
  });

  /// On the phone that made the backup, as in its list of songs.
  String path;

  /// Can have another folder or file name than [path].
  String? pathHere;

  /// This restore put it there.
  bool isNew;
  SongLeftOutReason? reason;
  String? fileInTheWay;
}

@HostApi()
abstract class SongRestoreHostApi {
  /// False before Android 10: a full backup can then be opened, and restored without its songs.
  bool canRestoreSongs();

  /// The address for [openBackup] of [fileName] in the backup folder; null when it is not there.
  @async
  String? addressInFolder(String treeUri, String fileName);

  /// Looks into the backup at the content address [uri] and at the phone, and changes nothing. Can
  /// take seconds. Fails when the file or the phone's list of files can't be read.
  @async
  OpenedBackupData openBackup(String uri, SongRestoreLimitsData limits);

  /// True: the small backup was taken over (moved) and the restore runs. False while a restore or a
  /// backup runs; the small backup is then still there. Fails when it can't be taken over.
  @async
  bool startRestore(SongRestoreRequestData request);

  /// Answers after the last [SongRestoreEvents.onSongRestoreChanged] of the restore.
  @async
  void stopRestore();

  /// The restore that is running, or how the last one ended, also in an earlier run of the app, until
  /// [forgetRestoreEnd]. Null when there is nothing to tell.
  @async
  SongRestoreStateData? restoreState();

  /// The user has seen the end. Nothing happens while a restore runs. An unfinished restore stays.
  @async
  void forgetRestoreEnd();

  /// Null when no playlists wait. Stays the same until [forgetUnfinishedRestore], or until a later
  /// restore brought all its songs back.
  @async
  UnfinishedRestoreData? unfinishedRestore();

  /// The songs of piece [index] (0 to `pieceCount` - 1) of the unfinished restore [id], in the order
  /// of the backup. In pieces, as there can be tens of thousands.
  @async
  List<PlacedSongData> placedSongs(String id, int index);

  /// The playlists of [id] are restored, or the user doesn't want them. Deletes the small backup and
  /// the list of songs. Nothing happens for another id.
  @async
  void forgetUnfinishedRestore(String id);
}

/// Kotlin → Flutter.
@FlutterApi()
abstract class SongRestoreEvents {
  /// The start, each step and the end; at most 200 for each restore. Also, soon after the app's start,
  /// what became of an earlier one.
  void onSongRestoreChanged(SongRestoreStateData state);
}

// ---------------------------------------------------------------------------
// The sleep timer. It runs in the playback service, so it also stops the music after the app was
// closed; the app starts it, shows it and turns it off.

enum SleepTimerKind { off, afterMinutes, endOfSong }

class SleepTimerData {
  SleepTimerData({required this.kind, required this.minutes, required this.remainingMs});

  SleepTimerKind kind;

  /// The choice the timer started with; 0 for the other kinds.
  int minutes;

  /// How long until the music fades out; 0 for the other kinds.
  int remainingMs;
}

@HostApi()
abstract class SleepTimerHostApi {
  /// The music fades out and pauses after [minutes]. Replaces a timer that is on.
  @async
  void startSleepTimer(int minutes);

  /// The music pauses when the song playing now ends, or at once when it is skipped. Replaces a
  /// timer that is on. Does nothing without a song.
  @async
  void startSleepTimerAtEndOfSong();

  @async
  void turnOffSleepTimer();

  @async
  SleepTimerData getSleepTimer();
}

/// Kotlin → Flutter.
@FlutterApi()
abstract class SleepTimerEvents {
  /// Started, turned off, or over.
  void onSleepTimerChanged(SleepTimerData timer);
}
