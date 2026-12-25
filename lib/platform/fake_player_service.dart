import 'dart:async';

import '../core/shuffle/shuffle_choice.dart';
import 'models.dart';
import 'player_service.dart';

/// Starts a repeating timer. Tests pass one they can fire by hand.
typedef PeriodicTimerFactory = Timer Function(Duration period, void Function(Timer timer) onTick);

/// In-memory [PlayerService] that follows the same rules as the Kotlin side
/// (Media3's ExoPlayer and the PlayStatsTracker), for widget tests and screen
/// work: queue moves, skip and previous rules, repeat, end of queue, and play
/// stats. Position moves forward one [tickInterval] per timer tick while
/// playing, so tests drive time through [periodicTimer]. Finished songs wait in an inbox
/// until confirmed, like the playback service's; [now] stamps their start time.
class FakePlayerService implements PlayerService {
  FakePlayerService({PeriodicTimerFactory? periodicTimer, DateTime Function()? now})
    : _periodicTimer = periodicTimer ?? Timer.periodic,
      _now = now ?? DateTime.now;

  /// The Kotlin side sends state every 500 ms while playing.
  static const Duration tickInterval = Duration(milliseconds: 500);

  /// Like Media3: "previous" restarts the song when it is further in than this.
  static const int restartThresholdMs = 3000;

  final PeriodicTimerFactory _periodicTimer;
  final DateTime Function() _now;
  final List<FinishedPlay> _finishedPlays = [];
  int _playKeyCount = 0;
  final StreamController<PlayerState> _states = StreamController.broadcast();
  final StreamController<SongPlayEvent> _playEvents = StreamController.broadcast();
  final StreamController<SongFailure> _failures = StreamController.broadcast();
  final StreamController<NowPlayingExtrasTap> _extrasTaps = StreamController.broadcast(sync: true);
  final StreamController<void> _openRequests = StreamController.broadcast(sync: true);
  final StreamController<ServiceQueueChange> _queueChanges = StreamController.broadcast(sync: true);

  final List<QueueItem> _queue = [];
  int _currentIndex = PlayerState.noIndex;
  int _positionMs = 0;
  int _playedMs = 0;
  bool _playWhenReady = false;
  bool _hasEnded = false;
  RepeatMode _repeatMode = RepeatMode.off;
  Timer? _ticker;

  /// The queue as the fake holds it, for test assertions.
  List<QueueItem> get queue => List.unmodifiable(_queue);

  /// How many commands were sent, one per method call like a bridge call, so tests can check
  /// that a queue edit makes a fixed number of calls however long the queue is.
  int get commandCount => _commandCount;
  int _commandCount = 0;

  @override
  PlayerState get state => _buildState();

  @override
  Stream<PlayerState> get states => _states.stream;

  @override
  Stream<SongPlayEvent> get playEvents => _playEvents.stream;

  @override
  Stream<SongFailure> get failures => _failures.stream;

  @override
  Stream<NowPlayingExtrasTap> get extrasTaps => _extrasTaps.stream;

  @override
  Stream<void> get openRequests => _openRequests.stream;

  @override
  Stream<ServiceQueueChange> get queueChanges => _queueChanges.stream;

  ServiceQueueChange? _waitingQueueChange;

  /// Test helper: the playback service replaced the queue by itself, with the app running. Like
  /// Kotlin, it also puts [songIds] in the queue (in that order, from the first song).
  void emitQueueChange(ServiceQueueChange change, {required List<QueueItem> items}) {
    _queue
      ..clear()
      ..addAll(items);
    _currentIndex = items.isEmpty ? PlayerState.noIndex : 0;
    _positionMs = 0;
    _playWhenReady = true;
    _changed();
    _queueChanges.add(change);
  }

  /// Test helper: a change made while the app was not running, for [takeQueueChange].
  void leaveQueueChange(ServiceQueueChange change) => _waitingQueueChange = change;

  /// Test helper: a tap on Like or Shuffle in the notification or a widget.
  void emitExtrasTap(NowPlayingExtrasTap tap) => _extrasTaps.add(tap);

  /// Test helper: a widget tap asked the app to open [target] (`now_playing`).
  void requestOpen(String target) {
    _openRequest = target;
    _openRequests.add(null);
  }

  String? _openRequest;

  /// What the app last sent for the notification, lock screen and widgets.
  ({int? songId, bool isFavourite, ShuffleKind shuffle, ShuffleKind shuffleAfterTap})?
  lastNowPlayingExtras;
  ({List<int> light, List<int> dark, String themeMode})? lastWidgetColours;

  /// Test helper: the playback service could not play [songId].
  void emitFailure(int songId, {bool isSkipped = true}) {
    if (!_failures.isClosed) _failures.add(SongFailure(songId: songId, isSkipped: isSkipped));
  }

  bool get _isPlaying => _playWhenReady && _queue.isNotEmpty && !_hasEnded;

  QueueItem? get _currentItem =>
      _currentIndex == PlayerState.noIndex ? null : _queue[_currentIndex];

  @override
  Future<void> setQueue(
    List<QueueItem> items, {
    int startIndex = 0,
    int startPositionMs = 0,
    bool playWhenReady = true,
    int? openedFileId,
  }) async {
    _commandCount++;
    this.openedFileId = openedFileId;
    if (items.isNotEmpty) RangeError.checkValidIndex(startIndex, items);
    final songIdBefore = _currentItem?.songId;
    _reportCurrentSongLeftQueue();
    _queue
      ..clear()
      ..addAll(items);
    _currentIndex = items.isEmpty ? PlayerState.noIndex : startIndex;
    if (_currentItem?.songId != songIdBefore) _songOfTheTimerIsOver();
    _positionMs = items.isEmpty ? 0 : startPositionMs;
    _playWhenReady = items.isEmpty ? false : playWhenReady;
    _hasEnded = false;
    _changed();
  }

  @override
  Future<void> play() async {
    // Media3's session restarts the current song when play is pressed after
    // the queue ended.
    if (_hasEnded) {
      _positionMs = 0;
      _hasEnded = false;
    }
    _playWhenReady = true;
    // Paused at the end of a song, ExoPlayer is still on it: the next song comes with the next Play.
    final item = _currentItem;
    if (item != null && item.durationMs > 0 && _positionMs >= item.durationMs) _goOnAfter(item);
    _changed();
  }

  @override
  Future<void> pause() async {
    _commandCount++;
    _playWhenReady = false;
    _changed();
  }

  @override
  Future<void> seekTo(int positionMs) async {
    _commandCount++;
    _commandCount++;
    final item = _currentItem;
    if (item == null) return;
    _positionMs = item.durationMs > 0 ? positionMs.clamp(0, item.durationMs) : positionMs;
    _hasEnded = false;
    _changed();
  }

  @override
  Future<void> skipToNext() async {
    final next = _nextIndex(wrapsAround: _repeatMode == RepeatMode.all);
    if (next == null) return;
    _moveTo(next, SongPlayOutcome.skipped);
    _changed();
  }

  @override
  Future<void> skipToPrevious() async {
    _commandCount++;
    if (_currentItem == null) return;
    final previous = _previousIndex();
    if (previous == null || _positionMs > restartThresholdMs) {
      _positionMs = 0;
      _hasEnded = false;
    } else {
      _moveTo(previous, SongPlayOutcome.skipped);
    }
    _changed();
  }

  @override
  Future<void> skipToIndex(int index) async {
    _commandCount++;
    _commandCount++;
    RangeError.checkValidIndex(index, _queue);
    if (index == _currentIndex) {
      _positionMs = 0;
      _hasEnded = false;
    } else {
      _moveTo(index, SongPlayOutcome.skipped);
    }
    _changed();
  }

  @override
  Future<void> insertNext(List<QueueItem> items) async {
    _commandCount++;
    final insertAt = _queue.isEmpty ? 0 : _currentIndex + 1;
    _queue.insertAll(insertAt, items);
    _startQueueIfItWasEmpty();
    _changed();
  }

  @override
  Future<void> append(List<QueueItem> items) async {
    _commandCount++;
    _queue.addAll(items);
    _startQueueIfItWasEmpty();
    _changed();
  }

  @override
  Future<void> moveItem(int from, int to) async {
    _commandCount++;
    RangeError.checkValidIndex(from, _queue);
    RangeError.checkValidIndex(to, _queue);
    _queue.insert(to, _queue.removeAt(from));
    if (from == _currentIndex) {
      _currentIndex = to;
    } else if (from < _currentIndex && to >= _currentIndex) {
      _currentIndex--;
    } else if (from > _currentIndex && to <= _currentIndex) {
      _currentIndex++;
    }
    _changed();
  }

  @override
  Future<void> removeItem(int index) async {
    _commandCount++;
    RangeError.checkValidIndex(index, _queue);
    if (index < _currentIndex) {
      _queue.removeAt(index);
      _currentIndex--;
    } else if (index > _currentIndex) {
      _queue.removeAt(index);
    } else {
      _removeCurrentSong();
    }
    _changed();
  }

  @override
  Future<void> setRepeatMode(RepeatMode mode) async {
    _commandCount++;
    _repeatMode = mode;
    _changed();
  }

  @override
  Future<void> replaceUpcoming(int fromIndex, List<QueueItem> items) async {
    _commandCount++;
    final firstAllowedIndex = _queue.isEmpty ? 0 : _currentIndex + 1;
    RangeError.checkValueInInterval(fromIndex, firstAllowedIndex, _queue.length, 'fromIndex');
    _queue
      ..removeRange(fromIndex, _queue.length)
      ..addAll(items);
    _startQueueIfItWasEmpty();
    _changed();
  }

  @override
  Future<void> updateSongFacts(List<QueueItem> items) async {
    _commandCount++;
    final newById = {for (final item in items) item.songId: item};
    for (final (index, item) in _queue.indexed.toList()) {
      _queue[index] = newById[item.songId] ?? item;
    }
    _changed();
  }

  @override
  Future<void> replaceRange(int fromIndex, int toIndex, List<QueueItem> items) async {
    _commandCount++;
    RangeError.checkValidRange(fromIndex, toIndex, _queue.length);
    if (_queue.isNotEmpty && _currentIndex >= fromIndex && _currentIndex < toIndex) {
      throw ArgumentError('The range $fromIndex..$toIndex holds the current song.');
    }
    _queue.replaceRange(fromIndex, toIndex, items);
    if (_queue.isNotEmpty && toIndex <= _currentIndex) {
      _currentIndex += items.length - (toIndex - fromIndex);
    }
    _startQueueIfItWasEmpty();
    _changed();
  }

  @override
  Future<void> replaceAroundCurrent(
    int currentIndex, {
    required List<QueueItem> before,
    required int fromIndex,
    required List<QueueItem> upcoming,
  }) async {
    _commandCount++;
    if (_queue.isEmpty || currentIndex != _currentIndex) {
      throw ArgumentError('The current song is at $_currentIndex, not at $currentIndex.');
    }
    RangeError.checkValueInInterval(fromIndex, currentIndex + 1, _queue.length, 'fromIndex');
    _queue
      ..replaceRange(fromIndex, _queue.length, upcoming)
      ..replaceRange(0, currentIndex, before);
    _currentIndex = before.length;
    _changed();
  }

  /// The last speed and pitch sent (1.0 and 0 until then), like ExoPlayer's playback
  /// parameters: they stay for every song until changed.
  double get speed => _speed;
  double get pitchSemitones => _pitchSemitones;
  double _speed = 1;
  double _pitchSemitones = 0;

  /// How many speed and pitch calls were sent.
  int get speedAndPitchCallCount => _speedAndPitchCallCount;
  int _speedAndPitchCallCount = 0;

  @override
  Future<void> setSpeedAndPitch(double speed, double pitchSemitones) async {
    if (speed <= 0) {
      throw ArgumentError.value(speed, 'speed', 'must be above 0');
    }
    _commandCount++;
    _speedAndPitchCallCount++;
    _speed = speed;
    _pitchSemitones = pitchSemitones;
  }

  final StreamController<SleepTimerState> _sleepTimers = StreamController.broadcast(sync: true);
  SleepTimerState _sleepTimer = const SleepTimerOff();
  Timer? _sleepCountdown;

  @override
  SleepTimerState get sleepTimer => _sleepTimer;

  @override
  Stream<SleepTimerState> get sleepTimers => _sleepTimers.stream;

  @override
  Future<SleepTimerState> getSleepTimer() async => _sleepTimer;

  /// Counts down here, as in the playback service: it goes on when nobody listens. The fake has no
  /// volume, so the fade is over at once.
  @override
  Future<void> startSleepTimer(int minutes) async {
    final length = Duration(minutes: minutes);
    _setSleepTimer(SleepTimerAfterMinutes(minutes, endsAt: _now().add(length)));
    _sleepCountdown = Timer(length, () {
      _setSleepTimer(const SleepTimerOff());
      _playWhenReady = false;
      _changed();
    });
  }

  @override
  Future<void> startSleepTimerAtEndOfSong() async {
    if (_currentItem != null) _setSleepTimer(const SleepTimerEndOfSong());
  }

  @override
  Future<void> turnOffSleepTimer() async => _setSleepTimer(const SleepTimerOff());

  void _setSleepTimer(SleepTimerState timer) {
    _sleepCountdown?.cancel();
    _sleepCountdown = null;
    _sleepTimer = timer;
    if (!_sleepTimers.isClosed) _sleepTimers.add(timer);
  }

  /// The song that the sleep timer waits for ended, was skipped or left the queue: the timer is
  /// off and the music pauses.
  void _songOfTheTimerIsOver() {
    if (_sleepTimer is! SleepTimerEndOfSong) return;
    _setSleepTimer(const SleepTimerOff());
    _playWhenReady = false;
  }

  @override
  Future<void> setNowPlayingExtras({
    required int? songId,
    required bool isFavourite,
    required ShuffleKind shuffle,
    required ShuffleKind shuffleAfterTap,
  }) async {
    lastNowPlayingExtras = (
      songId: songId,
      isFavourite: isFavourite,
      shuffle: shuffle,
      shuffleAfterTap: shuffleAfterTap,
    );
  }

  @override
  Future<void> setWidgetColours({
    required List<int> light,
    required List<int> dark,
    required String themeMode,
    required int? songId,
    required String songStyle,
    required List<int> ownLight,
    required List<int> ownDark,
  }) async {
    lastWidgetColours = (light: light, dark: dark, themeMode: themeMode);
  }

  @override
  Future<ServiceQueueChange?> takeQueueChange() async {
    final change = _waitingQueueChange;
    _waitingQueueChange = null;
    return change;
  }

  @override
  Future<String?> takeOpenRequest() async {
    final request = _openRequest;
    _openRequest = null;
    return request;
  }

  /// Test helper: the files other apps opened, by id.
  final Map<int, OpenedFile> openedFiles = {};

  /// The opened file that the queue was made for, as [setQueue] got it.
  int? openedFileId;

  @override
  Future<OpenedFile?> readOpenedFile(int songId) async => openedFiles[songId];

  @override
  Future<PlayerState> getState() async {
    _commandCount++;
    return _buildState();
  }

  /// Test helper: the queue the playback service saved before Android ended the app, which
  /// [restoreSavedQueue] puts back.
  ({List<QueueItem> items, int index, int positionMs, RepeatMode repeatMode})? savedQueue;

  @override
  Future<bool> restoreSavedQueue() async {
    final saved = savedQueue;
    if (saved == null || _queue.isNotEmpty) return false;
    _repeatMode = saved.repeatMode;
    await setQueue(
      saved.items,
      startIndex: saved.index,
      startPositionMs: saved.positionMs,
      playWhenReady: false,
    );
    return true;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _ticker = null;
    _sleepCountdown?.cancel();
    _sleepTimers.close();
    _states.close();
    _playEvents.close();
    _failures.close();
    _extrasTaps.close();
    _openRequests.close();
    _queueChanges.close();
  }

  void _onTick(Timer timer) {
    final item = _currentItem;
    if (!_isPlaying || item == null) return;
    final stepMs = tickInterval.inMilliseconds;
    _positionMs += stepMs;
    _playedMs += stepMs;
    // Like ExoPlayer: a song whose length is not known (0) just goes on.
    if (item.durationMs > 0 && _positionMs >= item.durationMs) _finishCurrentSong(item);
    _changed();
  }

  void _finishCurrentSong(QueueItem item) {
    final isPausingHere = _sleepTimer is SleepTimerEndOfSong;
    _songOfTheTimerIsOver();
    final isLast = _repeatMode == RepeatMode.off && _nextIndex(wrapsAround: false) == null;
    if (isPausingHere && !isLast) {
      // Like ExoPlayer's pauseAtEndOfMediaItems: it stays at the end of the song until Play.
      _positionMs = item.durationMs;
      return;
    }
    _goOnAfter(item);
  }

  /// [item] has ended: the next song, the same one again, or the end of the queue.
  void _goOnAfter(QueueItem item) {
    switch (_repeatMode) {
      case RepeatMode.one:
        _moveTo(_currentIndex, SongPlayOutcome.completed);
      case RepeatMode.all:
        _moveTo(_nextIndex(wrapsAround: true)!, SongPlayOutcome.completed);
      case RepeatMode.off:
        final next = _nextIndex(wrapsAround: false);
        if (next != null) {
          _moveTo(next, SongPlayOutcome.completed);
        } else {
          _positionMs = item.durationMs;
          _hasEnded = true;
          _emitPlayEvent(item.songId, SongPlayOutcome.completed);
        }
    }
  }

  /// Makes [index] the current song and reports how the old one ended.
  void _moveTo(int index, SongPlayOutcome previousOutcome) {
    final previous = _currentItem;
    if (previous != null) _emitPlayEvent(previous.songId, previousOutcome);
    _currentIndex = index;
    if (previousOutcome == SongPlayOutcome.skipped) _songOfTheTimerIsOver();
    _positionMs = 0;
    _hasEnded = false;
  }

  /// Like the Kotlin tracker: a song that left the queue counts as skipped
  /// only if it played at all.
  void _reportCurrentSongLeftQueue() {
    final current = _currentItem;
    if (current != null && _playedMs > 0) {
      _emitPlayEvent(current.songId, SongPlayOutcome.skipped);
    }
    _playedMs = 0;
  }

  void _removeCurrentSong() {
    _reportCurrentSongLeftQueue();
    final wasLast = _currentIndex == _queue.length - 1;
    _queue.removeAt(_currentIndex);
    _songOfTheTimerIsOver();
    _positionMs = 0;
    if (_queue.isEmpty) {
      _currentIndex = PlayerState.noIndex;
    } else if (wasLast) {
      if (_repeatMode == RepeatMode.all) {
        _currentIndex = 0;
      } else {
        _currentIndex = _queue.length - 1;
        _hasEnded = true;
      }
    }
  }

  void _startQueueIfItWasEmpty() {
    if (_currentIndex == PlayerState.noIndex && _queue.isNotEmpty) {
      _currentIndex = 0;
      _positionMs = 0;
      _hasEnded = false;
    }
  }

  int? _nextIndex({required bool wrapsAround}) {
    if (_currentItem == null) return null;
    if (_currentIndex < _queue.length - 1) return _currentIndex + 1;
    return wrapsAround ? 0 : null;
  }

  int? _previousIndex() {
    if (_currentIndex > 0) return _currentIndex - 1;
    return _repeatMode == RepeatMode.all ? _queue.length - 1 : null;
  }

  /// Puts a finished song in the inbox as if the playback service recorded it, for tests.
  void addFinishedPlay({
    required int songId,
    required int playedMs,
    required SongPlayOutcome outcome,
    DateTime? startedAt,
  }) {
    _finishedPlays.add(
      FinishedPlay(
        playKey: 'fake-${++_playKeyCount}',
        songId: songId,
        startedAt: startedAt ?? _now().subtract(Duration(milliseconds: playedMs)),
        playedMs: playedMs,
        outcome: outcome,
      ),
    );
  }

  /// Plays not yet confirmed, for test assertions.
  List<FinishedPlay> get waitingPlays => List.unmodifiable(_finishedPlays);

  @override
  Future<List<FinishedPlay>> takeFinishedPlays(int maxCount) async {
    _commandCount++;
    if (maxCount <= 0) throw ArgumentError.value(maxCount, 'maxCount');
    final oldestFirst = [..._finishedPlays]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return oldestFirst.take(maxCount).toList();
  }

  @override
  Future<void> confirmFinishedPlays(List<String> playKeys) async {
    _commandCount++;
    final confirmed = playKeys.toSet();
    _finishedPlays.removeWhere((play) => confirmed.contains(play.playKey));
  }

  void _emitPlayEvent(int songId, SongPlayOutcome outcome) {
    final playedMs = _playedMs;
    _playedMs = 0;
    addFinishedPlay(songId: songId, playedMs: playedMs, outcome: outcome);
    if (_playEvents.isClosed) return;
    _playEvents.add(SongPlayEvent(songId: songId, playedMs: playedMs, outcome: outcome));
  }

  void _changed() {
    _updateTicker();
    if (!_states.isClosed) _states.add(_buildState());
  }

  /// Ticks run only while playing, like the Kotlin side.
  void _updateTicker() {
    if (_isPlaying && _ticker == null) {
      _ticker = _periodicTimer(tickInterval, _onTick);
    } else if (!_isPlaying && _ticker != null) {
      _ticker!.cancel();
      _ticker = null;
    }
  }

  PlayerState _buildState() {
    final item = _currentItem;
    return PlayerState(
      isPlaying: _isPlaying,
      currentIndex: _currentIndex,
      currentSongId: item?.songId,
      positionMs: _positionMs,
      durationMs: item?.durationMs ?? 0,
      bufferedMs: item?.durationMs ?? 0,
      repeatMode: _repeatMode,
      queueSongIds: List.unmodifiable(_queue.map((queued) => queued.songId)),
    );
  }
}
