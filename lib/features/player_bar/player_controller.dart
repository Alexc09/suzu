import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show debugPrint, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart' show Song;
import '../../core/queue/song_copies.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../data/logic/shuffle_orders.dart';
import '../../data/providers.dart';
import '../../data/settings/playback_session_store.dart';
import '../../data/settings/settings_providers.dart';
import '../../platform/models.dart';
import '../../platform/player_service.dart';
import '../../platform/providers.dart';
import 'list_order.dart';
import 'playback_session.dart';
import 'queue_edits.dart';
import 'queue_song_edits.dart';
import 'shuffle_work.dart';
import 'song_queue_items.dart';

export 'playback_session.dart' show PlaybackSession;
export 'queue_song_edits.dart' show SongIsPlayingException;

/// The random source for shuffle. Tests fix it.
final playerRandomProvider = Provider<Random>((ref) => Random());

/// Plays lists of songs and keeps the [PlaybackSession]. Every screen that starts music goes
/// through this, so "Playing from", shuffle and "Added by you" stay right.
class PlayerController extends Notifier<PlaybackSession> with QueueSongEdits {
  @override
  PlayerService get player => ref.read(playerServiceProvider);

  @override
  PlaybackSession build() {
    final subscription = ref.read(playerServiceProvider).states.listen(_onPlayerState);
    ref.onDispose(subscription.cancel);
    listenSelf(_save);
    unawaited(_startRestoring());
    return const PlaybackSession();
  }

  Future<void> _startRestoring() {
    late final Future<void> restoring;
    restoring = _restoreSaved()
        .catchError(
          // Without it "Playing from" stays empty until the next list plays; nothing else breaks.
          (Object error) => debugPrint('Could not restore the playback session: $error'),
        )
        .whenComplete(() {
          if (identical(_restoring, restoring)) _restoring = null;
        });
    return _restoring = restoring;
  }

  Future<void>? _restoring;

  /// Whether the player is still as empty as it was when the app opened, and nothing was asked for.
  bool get mayQueueStillComeBack =>
      _listRequestCount == 0 &&
      _startingList == null &&
      state.listName == null &&
      !player.state.hasQueue;

  /// Asks once more for the queue and the session of the last run, after the start-up scan found
  /// their songs under the new ids Android gave them. Paused, as at the start. The playback service
  /// has none left when the user closed the app or dismissed the card.
  Future<void> restoreAfterScan() async {
    await restored;
    if (ref.mounted && mayQueueStillComeBack) await _startRestoring();
  }

  /// Ends when the queue and the session of the last run are back, or there are none.
  Future<void> get restored => _restoring ?? Future.value();

  QueueEdits get _edits => ref.read(queueEditsProvider);

  /// See [QueueEdits.run]. An edit right after the app opened waits for the last queue: it belongs
  /// to that one, and its marks would be lost when the saved session comes back.
  @override
  Future<T> editQueue<T>(Future<T> Function() edit) {
    final restoring = _restoring;
    return restoring == null ? _edits.run(edit) : restoring.then((_) => _edits.run(edit));
  }

  /// Goes up with every list asked for. Working out a shuffled order takes a moment, and a list
  /// asked for meanwhile wins.
  int _listRequestCount = 0;

  /// Goes up when the player gets another list: an order still being worked out for the list
  /// before is of no use then.
  int _startedListCount = 0;

  PlaybackSessionStore get _store => ref.read(playbackSessionStoreProvider);

  /// Saves each new session, so "Playing from", shuffle and "Added by you" come back with the
  /// queue after the app restarts (the queue lives on in the Kotlin playback service).
  void _save(PlaybackSession? previous, PlaybackSession next) {
    final listName = next.listName;
    if (listName == null || previous == next) return;
    _store
        .save(
          SavedPlaybackSession(
            listName: listName,
            shuffleKind: next.shuffleKind,
            isWholeLibrary: next.isWholeLibrary,
            listSongIds: next.listSongIds,
            addedByYouSongIds: [for (final copy in next.playNextCopies) copy.songId],
            addedToEndSongIds: [for (final copy in next.addedToEndCopies) copy.songId],
            addedByYouCopyNumbers: [for (final copy in next.playNextCopies) copy.copy],
            addedToEndCopyNumbers: [for (final copy in next.addedToEndCopies) copy.copy],
            source: next.source,
            listId: next.listId,
            listKey: next.listKey,
          ),
        )
        .catchError((Object error) => debugPrint('Could not save the playback session: $error'));
  }

  /// Puts back the saved session when the player still holds a queue from it, unless something
  /// was played meanwhile. After Android ended the app the player starts empty: the queue the
  /// playback service saved comes back first, paused, so the app shows what played last.
  Future<void> _restoreSaved() async {
    var playerState = await player.getState();
    if (!ref.mounted) return;
    if (!playerState.hasQueue && await player.restoreSavedQueue()) {
      if (!ref.mounted) return;
      playerState = await player.getState();
    }
    final saved = await _store.read();
    if (saved == null || !ref.mounted) return;
    if (state.listName != null || _startingList != null || !playerState.hasQueue) return;
    final savedSongIds = {
      ...saved.listSongIds,
      ...saved.addedByYouSongIds,
      ...saved.addedToEndSongIds,
    };
    // A queue with none of the saved songs came from elsewhere (for example the car).
    if (!playerState.queueSongIds.any(savedSongIds.contains)) return;
    final upcoming = copiesIn(playerState.queueSongIds).skip(playerState.currentIndex + 1).toList();
    _showSessionOfQueue(
      PlaybackSession(
        listName: saved.listName,
        shuffleKind: saved.shuffleKind,
        isWholeLibrary: saved.isWholeLibrary,
        listSongIds: saved.listSongIds,
        playNextCopies: savedCopies(
          saved.addedByYouSongIds,
          saved.addedByYouCopyNumbers,
          // Play next puts a song before its other copies.
          orElse: (copies) => copies.first,
          upcoming: upcoming,
        ),
        addedToEndCopies: savedCopies(
          saved.addedToEndSongIds,
          saved.addedToEndCopyNumbers,
          orElse: (copies) => copies.last,
          upcoming: upcoming,
        ),
        source: saved.source,
        listId: saved.listId,
        listKey: saved.listKey,
      ),
    );
  }

  /// Shows [session], whose list is in the player now.
  void _showSessionOfQueue(PlaybackSession session) {
    _queueKind = session.shuffleKind;
    state = session;
  }

  /// Gives the player another list with [fillQueue] and then shows its [session].
  ///
  /// When that fails, the queue before plays on. A reorder still pending for it was dropped, so
  /// the session goes back to the shuffle kind that queue has.
  Future<void> _startList(PlaybackSession session, Future<void> Function() fillQueue) async {
    final list = ++_startedListCount;
    _startingList = list;
    try {
      await fillQueue();
      _showSessionOfQueue(session);
    } catch (_) {
      final isReorderedSince = _pendingReorder != null && _pendingReorderList == list;
      if (ref.mounted && _startedListCount == list && !isReorderedSince) {
        state = state.copyWith(shuffleKind: _queueKind);
      }
      rethrow;
    } finally {
      if (_startingList == list) _startingList = null;
    }
  }

  /// The [_startedListCount] of the list that is on its way to the player: the session still is
  /// the one before.
  int? _startingList;

  /// The playlist the session plays from is [listId] and is called [listName] now: it was renamed,
  /// or the session was saved before ids were kept. Does nothing when another list plays by now.
  void followPlaylist(ListSource source, {required int listId, required String listName}) {
    if (state.source != source || (state.listId ?? listId) != listId) return;
    state = state.copyWith(listId: listId, listName: listName);
  }

  /// The chord progression [id] that the session plays from is called [listName] now. Does nothing
  /// when another list plays by now.
  void followProgression(String id, {required String listName}) {
    if (state.source != ListSource.progression || state.listKey != id) return;
    state = state.copyWith(listName: listName);
  }

  /// A song that starts playing is no longer "added by you": it left the group. Another copy of it
  /// that still comes keeps its mark.
  void _onPlayerState(PlayerState playerState) {
    final current = playerState.currentSongId;
    if (current == null) return;
    addedMeanwhile.remove({current});
    if (state.playNextCopies.isEmpty && state.addedToEndCopies.isEmpty) return;
    final copy = copyAt(playerState.queueSongIds, playerState.currentIndex);
    final leavesAddedGroup = state.playNextCopies.contains(copy);
    final leavesEndMarks = state.addedToEndCopies.contains(copy);
    if (!leavesAddedGroup && !leavesEndMarks) return;
    state = state.copyWith(
      playNextCopies: leavesAddedGroup ? ({...state.playNextCopies}..remove(copy)) : null,
      addedToEndCopies: leavesEndMarks ? ({...state.addedToEndCopies}..remove(copy)) : null,
    );
  }

  /// [copy] only sounded while the player was off another song's file: it has the marks it had in
  /// the session before, [as], again.
  void markAgain(SongCopy copy, {required PlaybackSession as}) => state = state.copyWith(
    playNextCopies: as.playNextCopies.contains(copy) ? {...state.playNextCopies, copy} : null,
    addedToEndCopies: as.addedToEndCopies.contains(copy) ? {...state.addedToEndCopies, copy} : null,
  );

  /// Replaces the queue with [songIds] and plays from [startIndex] (at [startPositionMs]), in list
  /// order. Playing a new list turns shuffle off and clears the "added" marks.
  Future<void> playSongs(
    List<int> songIds, {
    required String listName,
    int startIndex = 0,
    int startPositionMs = 0,
    ListSource source = ListSource.other,
    int? listId,
    String? listKey,
    int? openedFileId,
  }) async {
    if (songIds.isEmpty) throw ArgumentError('There are no songs to play.');
    RangeError.checkValidIndex(startIndex, songIds, 'startIndex');
    final songs = await _songsToPlay(songIds);
    final order = [for (final song in songs) song.id];
    // Songs that are gone are left out, and the start moves with them. By place, not by song: a
    // playlist can have the same song twice.
    final present = order.toSet();
    final keptBeforeStart = songIds.take(startIndex).where(present.contains).length;
    _listRequestCount++;
    await _edits.run(
      () => _startList(
        PlaybackSession(
          listName: listName,
          listSongIds: order,
          source: source,
          listId: listId,
          listKey: listKey,
        ),
        () => player.setQueue(
          [for (final song in songs) queueItemForSong(song)],
          startIndex: min(keptBeforeStart, order.length - 1),
          startPositionMs: startPositionMs,
          openedFileId: openedFileId,
        ),
      ),
    );
  }

  /// Plays the song [songId] at once, as the list [listName], and adds the songs of [findRest] to
  /// that list when they are there. They are left out when the user changed the queue or the song
  /// meanwhile. When [findRest] fails or finds none, the song plays alone.
  Future<void> playSongThen(
    int songId,
    Future<List<int>> Function() findRest, {
    required String listName,
    required ListSource source,
    required String listKey,
  }) async {
    await playSongs([songId], listName: listName, source: source, listKey: listKey);
    if (!ref.mounted) return;
    final started = state;
    // Another list came right after it.
    if (started.listKey != listKey || !listEquals(started.listSongIds, [songId])) return;
    try {
      final rest = await findRest();
      if (rest.isEmpty || !ref.mounted) return;
      await editQueue(() async {
        final songs = songsInOrder(
          rest,
          await playableSongs(ref.read(libraryRepositoryProvider), rest),
        );
        final queue = (await player.getState()).queueSongIds;
        if (!ref.mounted || state != started || !listEquals(queue, [songId])) return;
        await player.append([for (final song in songs) queueItemForSong(song)]);
        if (!ref.mounted || state != started) return;
        _showSessionOfQueue(
          PlaybackSession(
            listName: listName,
            listSongIds: [songId, for (final song in songs) song.id],
            source: source,
            listKey: listKey,
          ),
        );
      });
    } catch (error) {
      debugPrint('Could not add songs after song $songId: $error');
    }
  }

  /// Plays [songId] from [positionMs]: its copy in the queue nearest to the song playing now, or, when
  /// it is not in the queue, the song alone, as a list called [listName].
  Future<void> playSongFrom(int songId, {required int positionMs, required String listName}) async {
    final isInQueue = await editQueue(() async {
      final PlayerState(:queueSongIds, :currentIndex) = player.state;
      final copies = [
        for (final (index, id) in queueSongIds.indexed)
          if (id == songId) index,
      ];
      if (copies.isEmpty) return false;
      await player.skipToIndex(
        copies.reduce((a, b) => (b - currentIndex).abs() < (a - currentIndex).abs() ? b : a),
      );
      await player.seekTo(positionMs);
      await player.play();
      return true;
    });
    if (!isInQueue) {
      await playSongs([songId], listName: listName, startPositionMs: positionMs);
    }
  }

  /// Replaces the queue with [songIds] in a [kind] shuffled order and plays from its first song
  /// (spec §6.11), so every other song of the list follows. One bridge call for the whole list.
  /// [isWholeLibrary] says the list holds every song (kept for the Shuffle sheet's note).
  ///
  /// Songs the user adds while the order is worked out come along. When another list was asked
  /// for meanwhile, that one plays, and this does nothing and returns false. [addedSince] is the
  /// [AddedMeanwhile.mark] of the user's tap, for a caller that read something first.
  Future<bool> playShuffled(
    List<int> songIds, {
    required String listName,
    required ShuffleKind kind,
    bool isWholeLibrary = false,
    ListSource source = ListSource.other,
    int? listId,
    String? listKey,
    int? addedSince,
  }) async {
    final since = addedSince ?? addedMeanwhile.mark;
    final songs = await _songsToPlay(songIds);
    final listIds = [for (final song in songs) song.id];
    final request = ++_listRequestCount;
    final order = await _shuffledOrder(listIds, kind);
    return _edits.run(() async {
      if (_isListReplaced(request)) return false;
      var added = addedMeanwhile.songs(player.state.queueSongIds, since: since);
      // The first song of the list plays now, so it can't be next.
      added = (next: added.next..remove(order.first), toEnd: added.toEnd);
      final rows = await _withRowsOf(added, songs);
      if (_isListReplaced(request)) return false;
      const playedCount = 1;
      final queue = withAddedSongs(order, added, playedCount: playedCount);
      await _startList(
        PlaybackSession(
          listName: listName,
          shuffleKind: kind,
          isWholeLibrary: isWholeLibrary,
          listSongIds: listIds,
          source: isWholeLibrary ? ListSource.library : source,
          listId: isWholeLibrary ? null : listId,
          listKey: isWholeLibrary ? null : listKey,
        ).withAddedMeanwhile(added, queue: queue, firstIndex: playedCount),
        () => player.setQueue(queueItemsInOrder(queue, rows)),
      );
      return true;
    });
  }

  bool _isListReplaced(int request) => !ref.mounted || request != _listRequestCount;

  @override
  final AddedMeanwhile addedMeanwhile = AddedMeanwhile();

  /// [songs] with the rows of [added] that are not among them.
  Future<List<Song>> _withRowsOf(AddedSongs added, List<Song> songs) async {
    final missing = {...added.next, ...added.toEnd}.difference({for (final song in songs) song.id});
    if (missing.isEmpty) return songs;
    return [...songs, ...await ref.read(libraryRepositoryProvider).songsByIds(missing)];
  }

  /// The playback service replaced the queue by itself with every library song in random order
  /// (the widget's or Android Auto's Shuffle all). The player already plays it; this only brings
  /// the session in step: the list is the whole library (in the library's own order, so turning
  /// shuffle off puts that order back), shuffle is on (plain random), "Playing from" is
  /// [listName], and the "added" marks are gone.
  Future<void> adoptServiceShuffleAll({required String listName}) async {
    final request = ++_listRequestCount;
    _startedListCount++;
    final library = await _librarySongs();
    if (_isListReplaced(request)) return;
    _showSessionOfQueue(
      PlaybackSession(
        listName: listName,
        shuffleKind: ShuffleKind.random,
        isWholeLibrary: true,
        listSongIds: [for (final song in library) song.id],
        source: ListSource.library,
      ),
    );
  }

  /// The playback service replaced the queue with [songIds], a list started from Android Auto. As
  /// [playSongs], but the player already has the queue.
  void adoptServiceList(
    List<int> songIds, {
    required String listName,
    required ListSource source,
    int? listId,
  }) {
    _listRequestCount++;
    _startedListCount++;
    _showSessionOfQueue(
      PlaybackSession(listName: listName, listSongIds: songIds, source: source, listId: listId),
    );
  }

  /// Plays every library song in a [kind] shuffled order, as [listName] (the whole library's
  /// name). Does nothing and returns false for an empty library, or as in [playShuffled], which
  /// also explains [addedSince].
  Future<bool> playWholeLibraryShuffled({
    required String listName,
    required ShuffleKind kind,
    int? addedSince,
  }) async {
    final since = addedSince ?? addedMeanwhile.mark;
    final library = await _librarySongs();
    if (library.isEmpty) return false;
    return playShuffled(
      [for (final song in library) song.id],
      listName: listName,
      kind: kind,
      isWholeLibrary: true,
      addedSince: since,
    );
  }

  /// The songs of [songIds] that are in the library, in order. Throws when none is.
  Future<List<Song>> _songsToPlay(List<int> songIds) async {
    if (songIds.isEmpty) throw ArgumentError('There are no songs to play.');
    final songs = songsInOrder(
      songIds,
      await playableSongs(ref.read(libraryRepositoryProvider), songIds.toSet()),
    );
    if (songs.isEmpty) {
      throw StateError('None of the ${songIds.length} songs are in the library.');
    }
    return songs;
  }

  Future<List<Song>> _librarySongs() =>
      ref.read(libraryRepositoryProvider).watchPresentSongs().first;

  /// Shuffles the list that plays with [kind], or puts it back in its own order (Queue and Now
  /// playing › Shuffle). The song that plays goes on, and the "Added by you" group stays right
  /// after it. One bridge call.
  ///
  /// - From off, the whole list is mixed: every other song of it comes, also the ones before the
  ///   song that plays ([wholeListToMix]).
  /// - From one kind to the other, or the same kind again, only the songs still to come are put in
  ///   a new order, so the songs heard in this shuffle do not come again.
  /// - Off puts the list's own order around the song that plays ([inListOrder]).
  ///
  /// The session shows [kind] at once, so every Shuffle button changes on the tap; the returned
  /// future ends when the queue is reordered. Quick changes reorder one after another, and one
  /// that a later change or another list replaced is dropped. When the reorder fails, the session
  /// goes back to the kind the queue has.
  ///
  /// Returns whether the queue is in that order now: false when the reorder was dropped.
  Future<bool> setShuffle(ShuffleKind kind) {
    if (kind == ShuffleKind.off && !state.isShuffleOn) return Future.value(true);
    final list = _startedListCount;
    // One for a list before this one drops itself, so there is no need to wait for it.
    final earlier = _pendingReorderList == list ? _pendingReorder : null;
    state = state.copyWith(shuffleKind: kind);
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
    bool isObsolete() => !ref.mounted || _startedListCount != list || state.shuffleKind != kind;
    if (isObsolete()) return false;
    try {
      final isReordered = await (kind == ShuffleKind.off
          ? _putInListOrder(isObsolete)
          : _shuffleQueue(kind, isObsolete));
      if (isReordered) _queueKind = kind;
      return isReordered;
    } catch (_) {
      if (!isObsolete()) state = state.copyWith(shuffleKind: _queueKind);
      rethrow;
    }
  }

  /// Returns false when it became obsolete, and then leaves the queue alone.
  Future<bool> _shuffleQueue(ShuffleKind kind, bool Function() isObsolete) async {
    // One reorder runs at a time, so this is the kind the queue has until this one is done.
    final isWholeList = _queueKind == ShuffleKind.off;
    final rows = <int, Song>{};
    late QueueSections queue;
    late SongsAround around;
    Future<ShufflePart?> read() async {
      final sections = await _readSections();
      if (sections == null) return null;
      queue = sections;
      around = isWholeList
          ? wholeListToMix(queue, state.listSongIds)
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
        final random = ref.read(playerRandomProvider);
        final songIds = withoutRepeats(order, part.followsSongIds.last, random);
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
    final around = inListOrder(queue, state.listSongIds);
    final rows = <int, Song>{};
    await _addRowsOf(around, rows);
    if (isObsolete()) return false;
    await _setSongsAround(queue, around, rows);
    return true;
  });

  static List<int> _idsOf(List<QueuePlace> places) => [for (final place in places) place.songId];

  /// The queue as it is now; null when it is empty.
  Future<QueueSections?> _readSections() async {
    final playerState = await player.getState();
    if (!playerState.hasQueue || playerState.currentSongId == null) return null;
    return QueueSections.of(
      state.placesOf(playerState.queueSongIds),
      currentIndex: playerState.currentIndex,
      nextCount: _addedRun(playerState),
    );
  }

  /// Adds the rows of the songs of [around] to [rows], without the songs a scan no longer found.
  Future<void> _addRowsOf(SongsAround around, Map<int, Song> rows) async {
    final missing = {..._idsOf(around.before), ..._idsOf(around.upcoming)}
      ..removeWhere(rows.containsKey);
    if (missing.isEmpty) return;
    for (final song in await ref.read(libraryRepositoryProvider).songsByIds(missing)) {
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
      await player.replaceUpcoming(queue.firstUpcomingIndex, itemsOf(upcoming));
    } else {
      await player.replaceAroundCurrent(
        queue.currentIndex,
        before: itemsOf(before),
        fromIndex: queue.firstUpcomingIndex,
        upcoming: itemsOf(upcoming),
      );
    }
    state = state.withPlaces([...before, queue.playing, ...queue.next, ...upcoming]);
  }

  /// [songIds] in a [kind] shuffled order. "Shuffle by similarity" goes on from
  /// [followsSongIds], the songs before them from the one that plays on, and runs in a background
  /// isolate.
  Future<List<int>> _shuffledOrder(
    List<int> songIds,
    ShuffleKind kind, {
    List<int> followsSongIds = const [],
  }) async {
    final random = ref.read(playerRandomProvider);
    switch (kind) {
      case ShuffleKind.off:
        throw ArgumentError.value(kind, 'kind', 'Off is not a shuffled order');
      case ShuffleKind.random:
        return randomOrder(songIds, random);
      case ShuffleKind.similarity:
        final tuning = ref.read(tuningProvider);
        return similarityOrderInBackground(
          matrix: await ref.read(soundRepositoryProvider).embeddingMatrix(),
          songIds: songIds,
          pickFromTop: tuning.queue.similarityShuffleTopCount,
          fitInPercent: tuning.queue.similarityShuffleFitInPercent,
          twinSimilarity: tuning.mixes.duplicateSimilarity,
          randomSeed: random.nextInt(_maxRandomSeed),
          followsSongIds: followsSongIds,
        );
    }
  }

  /// Seeds for the background shuffle stay below 2^31, which every platform's Random takes.
  static const int _maxRandomSeed = 1 << 31;

  int _addedRun(PlayerState playerState) => addedByYouRunLength(
    queueSongIds: playerState.queueSongIds,
    currentIndex: playerState.currentIndex,
    playNextCopies: state.playNextCopies,
  );

  /// Fills the queue after the current song with every other library song in a [kind] shuffled
  /// order, and plays from [listName] (the whole library's name). With nothing playing, plays
  /// the whole library shuffled. Turning shuffle off later puts the songs in library order.
  /// Songs the user adds meanwhile, and another list asked for meanwhile: as in [playShuffled].
  Future<bool> shuffleWholeLibrary({required String listName, required ShuffleKind kind}) async {
    final request = ++_listRequestCount;
    final since = addedMeanwhile.mark;
    final library = await _librarySongs();
    final playerState = await player.getState();
    if (_isListReplaced(request)) return false;
    if (!playerState.hasQueue || playerState.currentSongId == null) {
      return playWholeLibraryShuffled(listName: listName, kind: kind, addedSince: since);
    }
    ShufflePart othersThan(PlayerState now) => ShufflePart(
      firstIndex: now.currentIndex + 1,
      followsSongIds: [?now.currentSongId],
      songIds: [
        for (final song in library)
          if (song.id != now.currentSongId) song.id,
      ],
    );
    return orderQueueAsItIs(
      othersThan(playerState),
      edits: _edits,
      read: () async => othersThan(await player.getState()),
      workOut: (part) => _shuffledOrder(part.songIds, kind, followsSongIds: part.followsSongIds),
      isObsolete: () => _isListReplaced(request),
      write: (part, order) async {
        final added = addedMeanwhile.songs(player.state.queueSongIds, since: since);
        final rows = await _withRowsOf(added, library);
        final upcoming = withAddedSongs(order, added, playedCount: 0);
        await _startList(
          PlaybackSession(
            listName: listName,
            shuffleKind: kind,
            isWholeLibrary: true,
            listSongIds: [for (final song in library) song.id],
            source: ListSource.library,
          ).withAddedMeanwhile(
            added,
            queue: [...player.state.queueSongIds.take(part.firstIndex), ...upcoming],
            firstIndex: part.firstIndex,
          ),
          // Songs after the current one are replaced; the songs already played stay as history.
          () => player.replaceUpcoming(part.firstIndex, queueItemsInOrder(upcoming, rows)),
        );
      },
    );
  }
}

final playerControllerProvider = NotifierProvider<PlayerController, PlaybackSession>(
  PlayerController.new,
);
