import '../core/shuffle/shuffle_choice.dart';
import 'models.dart';

/// The player and its queue, which live in the Kotlin playback service.
///
/// Shuffle is not here on purpose: the shuffled order is worked out in Dart
/// and sent with [setQueue].
abstract interface class PlayerService {
  /// The latest state ([PlayerState.empty] until the first update).
  PlayerState get state;

  /// Every new state: on each change, and every 500 ms while playing.
  Stream<PlayerState> get states;

  /// A song finished or was skipped and is waiting in [takeFinishedPlays].
  Stream<SongPlayEvent> get playEvents;

  /// A song could not be played. The playback service has already moved on to the next song
  /// when [SongFailure.isSkipped] is true.
  Stream<SongFailure> get failures;

  /// Taps on Like and Shuffle in the media notification, the lock screen and the home-screen
  /// widgets.
  Stream<NowPlayingExtrasTap> get extrasTaps;

  /// A widget tap asked the app to open something: call [takeOpenRequest].
  Stream<void> get openRequests;

  /// The service replaced the queue by itself (the widget's or Android Auto's Shuffle all) while
  /// the app runs. Already delivered: [takeQueueChange] does not return it again.
  Stream<ServiceQueueChange> get queueChanges;

  /// A change like that made while the app was not running, once; null when there is none. Ask
  /// at start-up.
  Future<ServiceQueueChange?> takeQueueChange();

  /// Replaces the queue. An empty [items] list clears it and stops. [openedFileId] is set when it
  /// plays a file that another app opened, also as the library song it is.
  Future<void> setQueue(
    List<QueueItem> items, {
    int startIndex = 0,
    int startPositionMs = 0,
    bool playWhenReady = true,
    int? openedFileId,
  });

  Future<void> play();
  Future<void> pause();
  Future<void> seekTo(int positionMs);

  /// Next song; does nothing on the last song unless repeat is [RepeatMode.all].
  Future<void> skipToNext();

  /// Previous song, or the start of this song when more than 3 s in.
  Future<void> skipToPrevious();
  Future<void> skipToIndex(int index);

  /// Inserts right after the current song.
  Future<void> insertNext(List<QueueItem> items);
  Future<void> append(List<QueueItem> items);
  Future<void> moveItem(int from, int to);
  Future<void> removeItem(int index);

  /// Replaces every song from [fromIndex] to the end of the queue with [items] in one change.
  /// [fromIndex] must be after the current song (0 when the queue is empty), so the current
  /// song keeps playing. Use this instead of a loop of [moveItem] or [removeItem]: each queue
  /// change re-posts the media notification and sends the whole state back.
  Future<void> replaceUpcoming(int fromIndex, List<QueueItem> items);

  /// Replaces the songs from [fromIndex] up to (not including) [toIndex] with [items] in one
  /// change. The range must not hold the current song, so it keeps playing (Delete from phone
  /// drops deleted songs before it; Undo puts them back).
  Future<void> replaceRange(int fromIndex, int toIndex, List<QueueItem> items);

  /// Sets the songs before the current one, at [currentIndex], to [before], and those from
  /// [fromIndex] to the end of the queue to [upcoming], in one change. The current song and those
  /// between it and [fromIndex] stay, so the music plays on without a gap (shuffle on and off).
  Future<void> replaceAroundCurrent(
    int currentIndex, {
    required List<QueueItem> before,
    required int fromIndex,
    required List<QueueItem> upcoming,
  });

  /// Gives these songs, wherever they are in the queue, their new title, artist and album (after
  /// a tag edit) in one change. The current song plays on.
  Future<void> updateSongFacts(List<QueueItem> items);
  Future<void> setRepeatMode(RepeatMode mode);

  /// Sets the speed (1.0 = normal) and the pitch in semitones (0 = normal) for the whole
  /// session: this song and every song after it. Pitch does not change the speed. Send one
  /// call per change.
  Future<void> setSpeedAndPitch(double speed, double pitchSemitones);

  /// The sleep timer as the playback service last told it (off until the first answer). It runs
  /// there, so it also stops the music after the app was closed.
  SleepTimerState get sleepTimer;

  /// Each change of [sleepTimer]: started, turned off, or over.
  Stream<SleepTimerState> get sleepTimers;

  /// Asks for the sleep timer now (also updates [sleepTimer]).
  Future<SleepTimerState> getSleepTimer();

  /// The music fades out and pauses after [minutes]. Replaces a timer that is on.
  Future<void> startSleepTimer(int minutes);

  /// The music pauses when the song playing now ends, or at once when it is skipped. Replaces a
  /// timer that is on. Does nothing without a song.
  Future<void> startSleepTimerAtEndOfSong();

  Future<void> turnOffSleepTimer();

  /// What only the app knows about the song playing now, for the notification, the lock screen
  /// and the widgets ([songId] null with nothing playing).
  Future<void> setNowPlayingExtras({
    required int? songId,
    required bool isFavourite,
    required ShuffleKind shuffle,
    required ShuffleKind shuffleAfterTap,
  });

  /// The app's colours for the widgets: [light] and [dark] hold 8 ARGB ints each; [themeMode] is
  /// `SYSTEM`, `LIGHT` or `DARK`. They are the colours of [songId]'s cover; Android makes those of
  /// another song itself, as [songStyle] says (`NONE`, `TONAL`, `AMOLED`, `PASTEL`), from the theme's
  /// colours without a song, [ownLight] and [ownDark].
  Future<void> setWidgetColours({
    required List<int> light,
    required List<int> dark,
    required String themeMode,
    required int? songId,
    required String songStyle,
    required List<int> ownLight,
    required List<int> ownDark,
  });

  /// What a widget tap or another app asked this app to open (`now_playing`, `file:<id>`), or null.
  /// Asking clears it.
  Future<String?> takeOpenRequest();

  /// What is known about a file that another app opened with this one (the open request
  /// `file:<id>`); null when it is no longer open.
  Future<OpenedFile?> readOpenedFile(int songId);

  /// Asks the player for its state now (also updates [state]).
  Future<PlayerState> getState();

  /// Puts back, paused, the queue the playback service saved before Android ended the app (songs,
  /// current song, position, repeat mode) when the player holds no queue. Songs deleted since are
  /// left out. False when nothing was put back. Never starts the sound.
  Future<bool> restoreSavedQueue();

  /// Up to [maxCount] songs the playback service recorded as finished or skipped, oldest
  /// first, including those from while the app was closed. They stay until
  /// [confirmFinishedPlays].
  Future<List<FinishedPlay>> takeFinishedPlays(int maxCount);

  /// Forgets these plays: they are saved.
  Future<void> confirmFinishedPlays(List<String> playKeys);

  void dispose();
}
