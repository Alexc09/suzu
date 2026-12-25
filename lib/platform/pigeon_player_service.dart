import 'dart:async';

import '../core/shuffle/list_source.dart';
import '../core/shuffle/shuffle_choice.dart';
import 'bridge/bridge.g.dart' as pg;
import 'bridge/bridge_converters.dart';
import 'models.dart';
import 'player_service.dart';

/// [PlayerService] backed by the Kotlin playback service.
class PigeonPlayerService implements PlayerService {
  PigeonPlayerService({
    pg.PlayerHostApi? hostApi,
    pg.QueueEditHostApi? queueEditApi,
    pg.SleepTimerHostApi? sleepTimerApi,
  }) : _hostApi = hostApi ?? pg.PlayerHostApi(),
       _queueEditApi = queueEditApi ?? pg.QueueEditHostApi(),
       _sleepTimerApi = sleepTimerApi ?? pg.SleepTimerHostApi() {
    pg.PlayerEvents.setUp(_PlayerEventsReceiver(this));
    pg.SleepTimerEvents.setUp(_SleepTimerEventsReceiver(this));
  }

  final pg.PlayerHostApi _hostApi;
  final pg.QueueEditHostApi _queueEditApi;
  final pg.SleepTimerHostApi _sleepTimerApi;
  final StreamController<PlayerState> _states = StreamController.broadcast();
  final StreamController<SongPlayEvent> _playEvents = StreamController.broadcast();
  final StreamController<SongFailure> _failures = StreamController.broadcast();
  final StreamController<NowPlayingExtrasTap> _extrasTaps = StreamController.broadcast();
  final StreamController<void> _openRequests = StreamController.broadcast();
  final StreamController<ServiceQueueChange> _queueChanges = StreamController.broadcast();
  final StreamController<SleepTimerState> _sleepTimers = StreamController.broadcast();
  PlayerState _state = PlayerState.empty;
  SleepTimerState _sleepTimer = const SleepTimerOff();

  @override
  PlayerState get state => _state;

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

  @override
  Future<void> setQueue(
    List<QueueItem> items, {
    int startIndex = 0,
    int startPositionMs = 0,
    bool playWhenReady = true,
    int? openedFileId,
  }) => _hostApi.setQueue(
    items.map(queueItemToBridge).toList(),
    startIndex,
    startPositionMs,
    playWhenReady,
    openedFileId,
  );

  @override
  Future<void> play() => _hostApi.play();

  @override
  Future<void> pause() => _hostApi.pause();

  @override
  Future<void> seekTo(int positionMs) => _hostApi.seekTo(positionMs);

  @override
  Future<void> skipToNext() => _hostApi.skipToNext();

  @override
  Future<void> skipToPrevious() => _hostApi.skipToPrevious();

  @override
  Future<void> skipToIndex(int index) => _hostApi.skipToIndex(index);

  @override
  Future<void> insertNext(List<QueueItem> items) =>
      _hostApi.insertNext(items.map(queueItemToBridge).toList());

  @override
  Future<void> append(List<QueueItem> items) =>
      _hostApi.append(items.map(queueItemToBridge).toList());

  @override
  Future<void> moveItem(int from, int to) => _hostApi.moveItem(from, to);

  @override
  Future<void> removeItem(int index) => _hostApi.removeItem(index);

  @override
  Future<void> replaceUpcoming(int fromIndex, List<QueueItem> items) =>
      _hostApi.replaceUpcoming(fromIndex, items.map(queueItemToBridge).toList());

  @override
  Future<void> replaceRange(int fromIndex, int toIndex, List<QueueItem> items) =>
      _queueEditApi.replaceRange(fromIndex, toIndex, items.map(queueItemToBridge).toList());

  @override
  Future<void> replaceAroundCurrent(
    int currentIndex, {
    required List<QueueItem> before,
    required int fromIndex,
    required List<QueueItem> upcoming,
  }) => _queueEditApi.replaceAroundCurrent(
    currentIndex,
    before.map(queueItemToBridge).toList(),
    fromIndex,
    upcoming.map(queueItemToBridge).toList(),
  );

  @override
  Future<void> updateSongFacts(List<QueueItem> items) =>
      _queueEditApi.updateSongFacts(items.map(queueItemToBridge).toList());

  @override
  Future<void> setRepeatMode(RepeatMode mode) => _hostApi.setRepeatMode(repeatModeToBridge(mode));

  @override
  Future<void> setSpeedAndPitch(double speed, double pitchSemitones) =>
      _hostApi.setSpeedAndPitch(speed, pitchSemitones);

  @override
  SleepTimerState get sleepTimer => _sleepTimer;

  @override
  Stream<SleepTimerState> get sleepTimers => _sleepTimers.stream;

  @override
  Future<SleepTimerState> getSleepTimer() async {
    _publishSleepTimer(await _sleepTimerApi.getSleepTimer());
    return _sleepTimer;
  }

  @override
  Future<void> startSleepTimer(int minutes) => _sleepTimerApi.startSleepTimer(minutes);

  @override
  Future<void> startSleepTimerAtEndOfSong() => _sleepTimerApi.startSleepTimerAtEndOfSong();

  @override
  Future<void> turnOffSleepTimer() => _sleepTimerApi.turnOffSleepTimer();

  @override
  Future<void> setNowPlayingExtras({
    required int? songId,
    required bool isFavourite,
    required ShuffleKind shuffle,
    required ShuffleKind shuffleAfterTap,
  }) => _hostApi.setNowPlayingExtras(
    songId,
    isFavourite,
    shuffleToBridge(shuffle),
    shuffleToBridge(shuffleAfterTap),
  );

  @override
  Future<void> setWidgetColours({
    required List<int> light,
    required List<int> dark,
    required String themeMode,
    required int? songId,
    required String songStyle,
    required List<int> ownLight,
    required List<int> ownDark,
  }) => _hostApi.setWidgetColours(light, dark, themeMode, songId, songStyle, ownLight, ownDark);

  @override
  Future<String?> takeOpenRequest() => _hostApi.takeOpenRequest();

  @override
  Future<OpenedFile?> readOpenedFile(int songId) async {
    final file = await _hostApi.readOpenedFile(songId);
    return file == null ? null : openedFileFromBridge(file);
  }

  @override
  Future<ServiceQueueChange?> takeQueueChange() async {
    final change = await _hostApi.takeQueueReplacement();
    // One that came before anybody listened: Kotlin has forgotten it, but it is the newer one unless
    // Kotlin has another.
    final unheard = _unheardQueueChange;
    _unheardQueueChange = null;
    return change == null ? unheard : _queueChangeOf(change);
  }

  @override
  Future<PlayerState> getState() async {
    _publish(playerStateFromBridge(await _hostApi.getState()));
    return _state;
  }

  @override
  Future<bool> restoreSavedQueue() => _hostApi.restoreSavedQueue();

  @override
  Future<List<FinishedPlay>> takeFinishedPlays(int maxCount) async => [
    for (final play in await _hostApi.takeFinishedPlays(maxCount)) finishedPlayFromBridge(play),
  ];

  @override
  Future<void> confirmFinishedPlays(List<String> playKeys) =>
      _hostApi.confirmFinishedPlays(playKeys);

  @override
  void dispose() {
    pg.PlayerEvents.setUp(null);
    pg.SleepTimerEvents.setUp(null);
    _sleepTimers.close();
    _states.close();
    _playEvents.close();
    _failures.close();
    _extrasTaps.close();
    _openRequests.close();
    _queueChanges.close();
  }

  void _publish(PlayerState newState) {
    _state = newState;
    if (!_states.isClosed) _states.add(newState);
  }

  void _publishSleepTimer(pg.SleepTimerData timer) {
    _sleepTimer = sleepTimerFromBridge(timer, DateTime.now());
    if (!_sleepTimers.isClosed) _sleepTimers.add(_sleepTimer);
  }

  void _publishPlayEvent(SongPlayEvent event) {
    if (!_playEvents.isClosed) _playEvents.add(event);
  }

  void _publishFailure(SongFailure failure) {
    if (!_failures.isClosed) _failures.add(failure);
  }

  void _publishExtrasTap(NowPlayingExtrasTap tap) {
    if (!_extrasTaps.isClosed) _extrasTaps.add(tap);
  }

  /// Null for a source this app version does not know.
  static ServiceQueueChange? _queueChangeOf(pg.ServiceQueueReplacement change) {
    final source = ServiceQueueSource.fromWireName(change.source);
    if (source == null) return null;
    final listKind = change.listKind;
    return ServiceQueueChange(
      songIds: change.songIds,
      source: source,
      list: listKind == null
          ? null
          : (
              source: ListSource.values.asNameMap()[listKind] ?? ListSource.other,
              id: change.listId,
              name: change.listName,
            ),
    );
  }

  ServiceQueueChange? _unheardQueueChange;

  void _publishQueueChange(pg.ServiceQueueReplacement replacement) {
    final change = _queueChangeOf(replacement);
    if (change == null || _queueChanges.isClosed) return;
    if (!_queueChanges.hasListener) _unheardQueueChange = change;
    _queueChanges.add(change);
  }

  void _publishOpenRequest() {
    if (!_openRequests.isClosed) _openRequests.add(null);
  }
}

/// Receives Kotlin's events; kept private so the callbacks are not part of
/// [PlayerService].
class _PlayerEventsReceiver implements pg.PlayerEvents {
  _PlayerEventsReceiver(this._service);

  final PigeonPlayerService _service;

  @override
  void onStateChanged(pg.PlayerState state) => _service._publish(playerStateFromBridge(state));

  @override
  void onSongCompleted(int songId, int playedMs) => _service._publishPlayEvent(
    SongPlayEvent(songId: songId, playedMs: playedMs, outcome: SongPlayOutcome.completed),
  );

  @override
  void onSongSkipped(int songId, int playedMs) => _service._publishPlayEvent(
    SongPlayEvent(songId: songId, playedMs: playedMs, outcome: SongPlayOutcome.skipped),
  );

  @override
  void onSongFailed(int songId, bool isSkipped) =>
      _service._publishFailure(SongFailure(songId: songId, isSkipped: isSkipped));

  @override
  void onLikeTapped(int songId) => _service._publishExtrasTap(LikeTapped(songId));

  @override
  void onShuffleTapped() => _service._publishExtrasTap(const ShuffleTapped());

  @override
  void onOpenRequested() => _service._publishOpenRequest();

  @override
  void onQueueReplacedByService(pg.ServiceQueueReplacement change) =>
      _service._publishQueueChange(change);
}

class _SleepTimerEventsReceiver implements pg.SleepTimerEvents {
  _SleepTimerEventsReceiver(this._service);

  final PigeonPlayerService _service;

  @override
  void onSleepTimerChanged(pg.SleepTimerData timer) => _service._publishSleepTimer(timer);
}
