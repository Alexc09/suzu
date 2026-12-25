import 'package:flutter/foundation.dart' show debugPrint;

import '../../core/queue/song_copies.dart';
import '../../core/shuffle/list_source.dart';
import '../../data/logic/labels.dart' show shownStyleName;
import '../../data/settings/playback_session_store.dart';
import '../../platform/models.dart';
import 'playback_session.dart';

/// Turns the [PlaybackSession] into its saved form and back, so "Playing from", shuffle and
/// "Added by you" come back with the queue after the app restarts (the queue lives on in the Kotlin
/// playback service).
class SessionSaver {
  const SessionSaver(this._store);

  final PlaybackSessionStore _store;

  /// Saves [next] when it is another session than [previous] and has a list.
  void save(PlaybackSession? previous, PlaybackSession next) {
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

  Future<SavedPlaybackSession?> read() => _store.read();

  /// The session that [saved] is for the queue of [playerState]. Null for a queue with none of the
  /// saved songs: it came from elsewhere (for example the car).
  static PlaybackSession? sessionOf(
    SavedPlaybackSession saved, {
    required PlayerState playerState,
  }) {
    final savedSongIds = {
      ...saved.listSongIds,
      ...saved.addedByYouSongIds,
      ...saved.addedToEndSongIds,
    };
    if (!playerState.queueSongIds.any(savedSongIds.contains)) return null;
    final upcoming = copiesIn(playerState.queueSongIds).skip(playerState.currentIndex + 1).toList();
    return PlaybackSession(
      listName: _nameOf(saved),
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
    );
  }

  /// A style's name as the app shows it now: an older version saved it with the AI's own capitals.
  static String _nameOf(SavedPlaybackSession saved) => switch (saved) {
    SavedPlaybackSession(source: ListSource.style, :final listKey?) => shownStyleName(listKey),
    _ => saved.listName,
  };
}
