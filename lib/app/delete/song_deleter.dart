import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../features/player_bar/queue_edits.dart';
import '../../features/player_bar/song_queue_items.dart';
import '../../platform/models.dart';
import '../../platform/player_service.dart';
import '../../platform/providers.dart';
import '../../platform/song_trash_service.dart';
import 'queue_after_delete.dart';

/// What a delete did.
sealed class SongDeleteOutcome {
  const SongDeleteOutcome();
}

/// The songs went to Android's trash and left every list; [deleted] is what Undo needs.
final class SongsDeleted extends SongDeleteOutcome {
  const SongsDeleted(this.deleted);
  final DeletedSongs deleted;
}

/// Nothing was deleted: the user said no to Android's prompt, or the files were already gone.
final class NothingDeleted extends SongDeleteOutcome {
  const NothingDeleted();
}

/// Android 10 and older have no trash, so the app does not delete there.
final class DeleteNotSupported extends SongDeleteOutcome {
  const DeleteNotSupported();
}

/// One delete, for Undo: the songs in the order they were deleted and the queue before.
class DeletedSongs {
  const DeletedSongs({required this.songIds, required this.mediaStoreIds, required this.queue});

  final List<int> songIds;
  final List<int> mediaStoreIds;
  final QueueBeforeDelete queue;
}

/// Delete from phone (spec: tonal-select.js). The files go to Android's trash (one system
/// prompt at most), then the songs are hidden in every list through the songs' `isMissing`
/// flag, and the queue drops them in one bridge call per side of the current song. Playlist
/// entries, favourites, ratings and plays are never touched, so Undo (files out of the trash,
/// songs shown again, queue places back) brings everything back. After the Undo time the songs
/// simply stay hidden, like any song whose file is gone; Android deletes the files after 30 days.
class SongDeleter {
  SongDeleter(this._ref);

  final Ref _ref;

  PlayerService get _player => _ref.read(playerServiceProvider);
  QueueEdits get _edits => _ref.read(queueEditsProvider);
  SongTrashService get _trash => _ref.read(songTrashServiceProvider);

  Future<SongDeleteOutcome> delete(List<int> songIds) async {
    final library = _ref.read(libraryRepositoryProvider);
    final rows = songsInOrder(songIds.toSet().toList(), await library.songsByIds(songIds.toSet()));
    final present = [
      for (final song in rows)
        if (!song.isMissing) song,
    ];
    if (present.isEmpty) return const NothingDeleted();
    final outcome = await _trash.moveToTrash([for (final song in present) song.mediaStoreId]);
    if (!outcome.isSupported) return const DeleteNotSupported();
    final trashed = outcome.changedIds.toSet();
    final deleted = [
      for (final song in present)
        if (trashed.contains(song.mediaStoreId)) song,
    ];
    if (deleted.isEmpty) return const NothingDeleted();

    // The files are in the trash now: from here an error must not lose the Undo, so each step
    // that fails is logged and the delete still reports what went to the trash.
    final deletedIds = [for (final song in deleted) song.id];
    await _logErrors(
      'hide the deleted songs',
      () => library.setSongsMissing(deletedIds, isMissing: true),
    );
    final queue = await _edits.run(() async {
      final before = await _queueBefore(deletedIds.toSet());
      await _logErrors(
        'drop the deleted songs from the queue',
        () => _apply(queueEditsForDelete(before)),
      );
      return before;
    });
    return SongsDeleted(
      DeletedSongs(
        songIds: deletedIds,
        mediaStoreIds: [for (final song in deleted) song.mediaStoreId],
        queue: queue,
      ),
    );
  }

  /// Takes the files out of the trash and shows the songs again where they were. Returns the
  /// song ids that came back (all of them, unless the user said no to Android's prompt).
  Future<List<int>> undo(DeletedSongs deleted) async {
    final outcome = await _trash.restoreFromTrash(deleted.mediaStoreIds);
    final restored = outcome.changedIds.toSet();
    final back = [
      for (var i = 0; i < deleted.songIds.length; i++)
        if (restored.contains(deleted.mediaStoreIds[i])) deleted.songIds[i],
    ];
    if (back.isEmpty) return const [];
    await _ref.read(libraryRepositoryProvider).setSongsMissing(back, isMissing: false);
    // Queue places come back only when every song came back; otherwise the old places would
    // put a song that is still in the trash in the queue.
    if (back.length == deleted.songIds.length) {
      // The files are back: a queue error must not hide the "Restored" message.
      await _logErrors(
        'put the queue back',
        () => _edits.run(() async {
          final now = await _player.getState();
          await _apply(
            queueEditsForUndo(
              deleted.queue,
              nowSongIds: now.queueSongIds,
              nowCurrentIndex: now.currentIndex,
            ),
          );
        }),
      );
    }
    return back;
  }

  /// The queue as it is before the delete changes it; an empty queue (so Undo leaves the queue
  /// alone) when the player cannot say.
  Future<QueueBeforeDelete> _queueBefore(Set<int> deletedSongIds) async {
    try {
      final playerState = await _player.getState();
      return QueueBeforeDelete(
        songIds: playerState.queueSongIds,
        currentIndex: playerState.currentIndex,
        isPlaying: playerState.isPlaying,
        deletedSongIds: deletedSongIds,
        isRepeatAll: playerState.repeatMode == RepeatMode.all,
      );
    } on Object catch (error) {
      debugPrint('Delete from phone could not read the queue: $error');
      return QueueBeforeDelete(
        songIds: const [],
        currentIndex: PlayerState.noIndex,
        isPlaying: false,
        deletedSongIds: deletedSongIds,
      );
    }
  }

  /// Runs [step], logging an error instead of passing it on.
  Future<void> _logErrors(String what, Future<void> Function() step) async {
    try {
      await step();
    } on Object catch (error) {
      debugPrint('Delete from phone could not $what: $error');
    }
  }

  Future<void> _apply(List<QueueEdit> edits) async {
    if (edits.isEmpty) return;
    final ids = {
      for (final edit in edits)
        ...switch (edit) {
          QueueSetAll(:final songIds) => songIds,
          QueueReplaceRange(:final songIds) => songIds,
        },
    };
    final songs = await _ref.read(libraryRepositoryProvider).songsByIds(ids);
    List<QueueItem> items(List<int> songIds) => [
      for (final song in songsInOrder(songIds, songs)) queueItemForSong(song),
    ];
    for (final edit in edits) {
      switch (edit) {
        case QueueSetAll(:final songIds, :final startIndex, :final playWhenReady):
          await _player.setQueue(
            items(songIds),
            startIndex: startIndex,
            playWhenReady: playWhenReady,
          );
        case QueueReplaceRange(:final fromIndex, :final toIndex, :final songIds):
          await _player.replaceRange(fromIndex, toIndex, items(songIds));
      }
    }
  }
}

final songDeleterProvider = Provider<SongDeleter>(SongDeleter.new);
