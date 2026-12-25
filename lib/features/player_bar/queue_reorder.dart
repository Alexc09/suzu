import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals;

import '../../core/queue/song_copies.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../data/database/app_database.dart' show Song;
import '../../data/logic/shuffle_orders.dart' show withoutRepeats;
import '../../data/repositories/library_repository.dart';
import '../../platform/models.dart';
import '../../platform/player_service.dart';
import 'list_order.dart';
import 'playback_session.dart';
import 'queue_edits.dart';
import 'shuffle_work.dart';
import 'song_queue_items.dart';

/// Works out an order of songs: see [shuffledOrder].
typedef WorkOutOrder =
    Future<List<int>> Function(List<int> songIds, ShuffleKind kind, {List<int> followsSongIds});

/// Puts the queue in a shuffled order or back in the order of its list, one change after another,
/// and keeps the session's shuffle kind true to the queue. A list that starts goes through this
/// too, as it takes the place of every change that still waits.
class QueueReorder {
  QueueReorder({
    required this._player,
    required this._edits,
    required this._library,
    required this._random,
    required this._shuffledOrder,
    required this._readSession,
    required this._writeSession,
    required this._isMounted,
  });

  final PlayerService _player;
  final QueueEdits _edits;
  final LibraryRepository _library;
  final Random _random;
  final WorkOutOrder _shuffledOrder;
  final PlaybackSession Function() _readSession;
  final void Function(PlaybackSession session) _writeSession;

  /// False once the session is closed: nothing may read or change it then.
  final bool Function() _isMounted;

  PlaybackSession get _session => _readSession();
  set _session(PlaybackSession session) => _writeSession(session);

  /// Shows [session], whose list is in the player now.
  void showSessionOfQueue(PlaybackSession session) {
    _queueKind = session.shuffleKind;
    _session = session;
  }

  /// Gives the player another list with [fillQueue] and then shows its [session].
  ///
  /// When that fails, the queue before plays on. A reorder still pending for it was dropped, so
  /// the session goes back to the shuffle kind that queue has.
  Future<void> startList(PlaybackSession session, Future<void> Function() fillQueue) async {
    final list = ++_startedListCount;
    _startingList = list;
    try {
      await fillQueue();
      // Shuffle tapped while the list was on its way is meant for this list: its reorder goes on.
      final tapped = _isReorderedSince(list) ? _session.shuffleKind : session.shuffleKind;
      _queueKind = session.shuffleKind;
      _session = session.copyWith(shuffleKind: tapped);
    } catch (_) {
      if (_isMounted() && _startedListCount == list && !_isReorderedSince(list)) {
        _session = _session.copyWith(shuffleKind: _queueKind);
      }
      rethrow;
    } finally {
      if (_startingList == list) _startingList = null;
    }
  }

  /// Whether [setShuffle] was called after [list] set out, and its reorder has not ended.
  bool _isReorderedSince(int list) => _pendingReorder != null && _pendingReorderList == list;

  /// The [_startedListCount] of the list that is on its way to the player: the session still is
  /// the one before.
  int? _startingList;

  /// Whether a list is on its way to the player.
  bool get isListStarting => _startingList != null;

  /// The player got another list by itself: what is pending for the one before is of no use.
  void dropPending() => _startedListCount++;

  /// Goes up when the player gets another list: an order still being worked out for the list
  /// before is of no use then.
  int _startedListCount = 0;

  /// See `PlayerController.setShuffle`.
  Future<bool> setShuffle(ShuffleKind kind) {
    if (kind == ShuffleKind.off && !_session.isShuffleOn) return Future.value(true);
    final list = _startedListCount;
    // One for a list before this one drops itself, so there is no need to wait for it.
    final earlier = _pendingReorderList == list ? _pendingReorder : null;
    _session = _session.copyWith(shuffleKind: kind);
    // With none waiting it starts now, in the caller's zone, as any other queue change.
    final reorder = earlier == null
        ? _reorderForShuffle(kind, list)
        : earlier.then((_) => _reorderForShuffle(kind, list));
    late final Future<void> pending;
    pending = reorder.then((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(_pendingReorder, pending)) _pendingReorder = null;
    });
    _pendingReorder = pending;
    _pendingReorderList = list;
    return reorder;
  }

  /// The last reorder of [setShuffle] that has not ended; the next one waits for it.
  Future<void>? _pendingReorder;

  /// The [_startedListCount] that [_pendingReorder] is for.
  int _pendingReorderList = 0;

  /// The kind the queue is really in; the session is ahead of it while a reorder is pending.
  ShuffleKind _queueKind = ShuffleKind.off;

  Future<bool> _reorderForShuffle(ShuffleKind kind, int list) async {
    // Another list plays, or a later change took its place: that one reorders.
    bool isObsolete() => !_isMounted() || _startedListCount != list || _session.shuffleKind != kind;
    if (isObsolete()) return false;
    try {
      final isReordered = await (kind == ShuffleKind.off
          ? _putInListOrder(isObsolete)
          : _shuffleQueue(kind, isObsolete));
      if (isReordered) _queueKind = kind;
      return isReordered;
    } catch (_) {
      if (!isObsolete()) _session = _session.copyWith(shuffleKind: _queueKind);
      rethrow;
    }
  }

  /// Returns false when it became obsolete, and then leaves the queue alone.
  Future<bool> _shuffleQueue(ShuffleKind kind, bool Function() isObsolete) async {
    // One reorder runs at a time, so this is the kind the queue has until this one is done.
    // A list that was on its way at the tap can still come in between, so each read asks again.
    bool isWholeList() => _queueKind == ShuffleKind.off;
    final rows = <int, Song>{};
    late QueueSections queue;
    late SongsAround around;
    Future<ShufflePart?> read() async {
      final sections = await _readSections();
      if (sections == null) return null;
      queue = sections;
      around = isWholeList()
          ? wholeListToMix(queue, _session.listSongIds)
          : (before: queue.heard, upcoming: queue.upcoming);
      await _addRowsOf(around, rows);
      return ShufflePart(
        firstIndex: queue.firstUpcomingIndex,
        followsSongIds: [queue.playing.songId, ..._idsOf(queue.next)],
        songIds: _idsOf(around.upcoming),
        songIdsBefore: _idsOf(queue.heard),
      );
    }

    final part = await read();
    if (part == null) return true;
    return orderQueueAsItIs(
      part,
      edits: _edits,
      // An empty queue is one more change: there is nothing left to put in order.
      read: () async => await read() ?? _nothingToShuffle,
      workOut: (part) => _shuffledOrder(part.songIds, kind, followsSongIds: part.followsSongIds),
      isObsolete: isObsolete,
      write: (part, order) async {
        if (part == _nothingToShuffle) return;
        final songIds = withoutRepeats(order, part.followsSongIds.last, _random);
        await _setSongsAround(queue, (
          before: around.before,
          upcoming: placesInOrder(around.upcoming, songIds),
        ), rows);
      },
    );
  }

  static const ShufflePart _nothingToShuffle = ShufflePart(
    firstIndex: 0,
    followsSongIds: [],
    songIds: [],
  );

  /// As [_shuffleQueue], but there is no order to work out, so nothing can change meanwhile.
  Future<bool> _putInListOrder(bool Function() isObsolete) => _edits.run(() async {
    // The shuffle this turns off was dropped before its turn.
    if (_queueKind == ShuffleKind.off) return !isObsolete();
    final queue = await _readSections();
    if (isObsolete()) return false;
    if (queue == null) return true;
    final around = inListOrder(queue, _session.listSongIds);
    final rows = <int, Song>{};
    await _addRowsOf(around, rows);
    if (isObsolete()) return false;
    await _setSongsAround(queue, around, rows);
    return true;
  });

  static List<int> _idsOf(List<QueuePlace> places) => [for (final place in places) place.songId];

  /// The queue as it is now; null when it is empty.
  Future<QueueSections?> _readSections() async {
    final playerState = await _player.getState();
    if (!playerState.hasQueue || playerState.currentSongId == null) return null;
    return QueueSections.of(
      _session.placesOf(playerState.queueSongIds),
      currentIndex: playerState.currentIndex,
      nextCount: _addedRun(playerState),
    );
  }

  /// Adds the rows of the songs of [around] to [rows], without the songs a scan no longer found.
  Future<void> _addRowsOf(SongsAround around, Map<int, Song> rows) async {
    final missing = {..._idsOf(around.before), ..._idsOf(around.upcoming)}
      ..removeWhere(rows.containsKey);
    if (missing.isEmpty) return;
    for (final song in await _library.songsByIds(missing)) {
      if (!song.isMissing) rows[song.id] = song;
    }
  }

  /// Puts [around] in [queue], as it is now, in one change that leaves the song that plays and the
  /// ones put to play next alone. A song without a row in [rows] is gone, and is left out.
  Future<void> _setSongsAround(QueueSections queue, SongsAround around, Map<int, Song> rows) async {
    List<QueuePlace> present(List<QueuePlace> places) => [
      for (final place in places)
        if (rows.containsKey(place.songId)) place,
    ];
    final before = listEquals(around.before, queue.heard) ? queue.heard : present(around.before);
    final upcoming = present(around.upcoming);
    List<QueueItem> itemsOf(List<QueuePlace> places) => [
      for (final place in places) queueItemForSong(rows[place.songId]!),
    ];
    final isSameBefore = listEquals(_idsOf(before), _idsOf(queue.heard));
    if (isSameBefore && listEquals(_idsOf(upcoming), _idsOf(queue.upcoming))) return;
    if (isSameBefore) {
      await _player.replaceUpcoming(queue.firstUpcomingIndex, itemsOf(upcoming));
    } else {
      await _player.replaceAroundCurrent(
        queue.currentIndex,
        before: itemsOf(before),
        fromIndex: queue.firstUpcomingIndex,
        upcoming: itemsOf(upcoming),
      );
    }
    _session = _session.withPlaces([...before, queue.playing, ...queue.next, ...upcoming]);
  }

  int _addedRun(PlayerState playerState) => addedByYouRunLength(
    queueSongIds: playerState.queueSongIds,
    currentIndex: playerState.currentIndex,
    playNextCopies: _session.playNextCopies,
  );
}
