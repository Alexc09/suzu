import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../platform/models.dart';
import '../../platform/providers.dart';
import 'queue_host.dart';

/// One song in the queue.
@immutable
class QueueEntry {
  const QueueEntry({
    required this.queueIndex,
    required this.song,
    this.hasAddedTag = false,
  });

  /// Its place in the whole queue, for the player's commands.
  final int queueIndex;
  final Song song;

  /// An Up next song the user put there with Add to end of queue: its row shows the "Added by
  /// you" tag. Play next songs have no tag; their group heading already says it.
  final bool hasAddedTag;

  @override
  bool operator ==(Object other) =>
      other is QueueEntry &&
      other.queueIndex == queueIndex &&
      other.song == song &&
      other.hasAddedTag == hasAddedTag;

  @override
  int get hashCode => Object.hash(queueIndex, song, hasAddedTag);
}

@immutable
class QueueViewState {
  const QueueViewState({
    required this.current,
    required this.isPlaying,
    required this.addedByYou,
    required this.upNext,
    required this.hiddenUpNextCount,
    this.history = const [],
    this.historyCount = 0,
    this.isHistoryOpen = false,
  });

  final Song? current;
  final bool isPlaying;

  /// The last songs played before the current one (at most a page), oldest first.
  final List<QueueEntry> history;

  /// All songs played before the current one in this queue.
  final int historyCount;

  /// The History list is open (it starts closed each time the page opens).
  final bool isHistoryOpen;

  /// The "Added by you" group right after the current song.
  final List<QueueEntry> addedByYou;

  /// The shown part of the rest of the queue.
  final List<QueueEntry> upNext;

  /// Songs after [upNext] not shown yet.
  final int hiddenUpNextCount;

  bool get isEmpty => addedByYou.isEmpty && upNext.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is QueueViewState &&
      other.current == current &&
      other.isPlaying == isPlaying &&
      listEquals(other.history, history) &&
      other.historyCount == historyCount &&
      other.isHistoryOpen == isHistoryOpen &&
      listEquals(other.addedByYou, addedByYou) &&
      listEquals(other.upNext, upNext) &&
      other.hiddenUpNextCount == hiddenUpNextCount;

  @override
  int get hashCode => Object.hash(
    current,
    isPlaying,
    Object.hashAll(history),
    historyCount,
    isHistoryOpen,
    Object.hashAll(addedByYou),
    Object.hashAll(upNext),
    hiddenUpNextCount,
  );
}

/// Follows the player's queue and turns it into the Queue page's groups (spec §4.17). Song rows
/// are loaded once per song and kept while the page is open.
class QueueViewModel extends Notifier<QueueViewState?> {
  final Map<int, Song> _songs = {};
  late int _shownUpNext;
  bool _isHistoryOpen = false;
  PlayerState _playerState = PlayerState.empty;

  @override
  QueueViewState? build() {
    final player = ref.read(playerServiceProvider);
    final subscription = player.states.listen(_onPlayerState);
    ref.onDispose(subscription.cancel);
    ref.listen(queueSessionProvider, (_, _) => _publish());
    _playerState = player.state;
    _shownUpNext = pageSize;
    // After build returns, so the first state is not overwritten by build's null.
    scheduleMicrotask(() => unawaited(_loadMissingSongs()));
    return null;
  }

  void _onPlayerState(PlayerState playerState) {
    final isSameQueue =
        listEquals(playerState.queueSongIds, _playerState.queueSongIds) &&
        playerState.currentIndex == _playerState.currentIndex &&
        playerState.isPlaying == _playerState.isPlaying;
    _playerState = playerState;
    if (!isSameQueue) unawaited(_loadMissingSongs());
  }

  Future<void> _loadMissingSongs() async {
    final missing = _playerState.queueSongIds
        .where((id) => !_songs.containsKey(id))
        .toSet();
    if (missing.isNotEmpty) {
      final rows = await ref
          .read(libraryRepositoryProvider)
          .songsByIds(missing);
      if (!ref.mounted) return;
      for (final song in rows) {
        _songs[song.id] = song;
      }
    }
    _publish();
  }

  void _publish() {
    if (!ref.mounted) return;
    final queue = _playerState.queueSongIds;
    final currentIndex = _playerState.currentIndex;
    if (currentIndex == PlayerState.noIndex) {
      state = const QueueViewState(
        current: null,
        isPlaying: false,
        addedByYou: [],
        upNext: [],
        hiddenUpNextCount: 0,
      );
      return;
    }
    final session = ref.read(queueSessionProvider);
    final historyStart = max(0, currentIndex - pageSize);
    final history = [
      for (var i = historyStart; i < currentIndex; i++)
        if (_songs[queue[i]] case final song?) QueueEntry(queueIndex: i, song: song),
    ];
    final addedEntries = <QueueEntry>[];
    var index = currentIndex + 1;
    for (; index < queue.length && session.addedByYouSongIds.contains(queue[index]); index++) {
      final song = _songs[queue[index]];
      if (song != null) addedEntries.add(QueueEntry(queueIndex: index, song: song));
    }
    final upNext = <QueueEntry>[];
    final upNextEnd = index + _shownUpNext;
    for (; index < queue.length && index < upNextEnd; index++) {
      final song = _songs[queue[index]];
      if (song != null) {
        upNext.add(
          QueueEntry(
            queueIndex: index,
            song: song,
            hasAddedTag: session.addedToEndSongIds.contains(song.id),
          ),
        );
      }
    }
    state = QueueViewState(
      current: _songs[queue[currentIndex]],
      isPlaying: _playerState.isPlaying,
      history: history,
      historyCount: currentIndex,
      isHistoryOpen: _isHistoryOpen,
      addedByYou: addedEntries,
      upNext: upNext,
      hiddenUpNextCount: queue.length - index,
    );
  }

  /// Up next shows this many songs, then "Show 30 more" adds as many (tuning.json `queue.pageSize`,
  /// spec §4.17).
  int get pageSize => ref.read(tuningProvider).queue.pageSize;

  void showMore() {
    _shownUpNext += pageSize;
    _publish();
  }

  /// Opens or closes the History list.
  void toggleHistory() {
    _isHistoryOpen = !_isHistoryOpen;
    _publish();
  }

  /// "Clear" on the "Added by you" heading: takes every Play next song out of the queue. Returns
  /// how many went and one undo that puts them all back in their places. Stops early if the
  /// queue moves under it (a song ended meanwhile).
  Future<(int count, QueueUndo undo)> clearAddedByYou() async {
    final entries = state?.addedByYou ?? const <QueueEntry>[];
    final host = ref.read(queueHostProvider);
    final player = ref.read(playerServiceProvider);
    final undos = <QueueUndo>[];
    // From the last one back, so the places of the others stay the same.
    for (final entry in entries.reversed) {
      final queue = player.state.queueSongIds;
      if (entry.queueIndex >= queue.length || queue[entry.queueIndex] != entry.song.id) break;
      undos.add(await host.removeAt(entry.queueIndex));
    }
    return (
      undos.length,
      () async {
        // Each undo puts its song back at its old place: first place first.
        for (final undo in undos.reversed) {
          await undo();
        }
      },
    );
  }

  Future<void> playAt(QueueEntry entry) =>
      ref.read(playerServiceProvider).skipToIndex(entry.queueIndex);

  /// Moves a song inside its group; [toIndex] is a place in the whole queue.
  Future<void> move(QueueEntry entry, int toIndex) =>
      ref.read(playerServiceProvider).moveItem(entry.queueIndex, toIndex);

  Future<QueueUndo> remove(QueueEntry entry) =>
      ref.read(queueHostProvider).removeAt(entry.queueIndex);

  Future<QueueUndo> playNext(QueueEntry entry) =>
      ref.read(queueHostProvider).playNext(entry.song.id);

  /// The Shuffle row: opens the Shuffle sheet.
  Future<void> chooseShuffle(BuildContext context) =>
      ref.read(queueHostProvider).chooseShuffle(context);

  /// The empty queue's "Shuffle whole library".
  Future<void> shuffleWholeLibrary(BuildContext context) =>
      ref.read(queueHostProvider).shuffleWholeLibrary(context);

  /// Fills an empty queue with songs that sound like the current one (spec §4.17 "Empty").
  Future<void> playMoreLikeThis() async {
    final current = _playerState.currentSongId;
    if (current == null) return;
    // The page may close while the songs are looked up.
    final host = ref.read(queueHostProvider);
    final ids = await ref
        .read(soundRepositoryProvider)
        .moreLikeThisQueue(
          current,
          ref.read(tuningProvider).moreLikeThis.emptyQueueSongCount,
        );
    if (ids.isNotEmpty) await host.playAllNext(ids);
  }
}

final queueViewModelProvider =
    NotifierProvider.autoDispose<QueueViewModel, QueueViewState?>(
      QueueViewModel.new,
    );

/// Cover size asked from the library for queue rows (64 dp at most, about 3×).
const int queueArtworkPx = 192;

/// How many songs the library holds, for the empty queue's "Shuffle whole library" hint.
final queueLibrarySongCountProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.read(libraryRepositoryProvider).presentSongCount(),
);
