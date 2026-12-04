import 'package:drift/drift.dart';

import '../../data/database/app_database.dart';
import 'm3u8_builder.dart';

/// What the Export sheet exports (spec §6.15 "What can be exported"). Smart playlists and sound
/// mixes are not in milestone 1's Playlists page; a mix can be added here later as a fixed
/// snapshot of song ids.
sealed class ExportSelection {
  const ExportSelection();
}

/// One user playlist.
class ExportOnePlaylist extends ExportSelection {
  const ExportOnePlaylist(this.playlistId);
  final int playlistId;

  @override
  bool operator ==(Object other) =>
      other is ExportOnePlaylist && other.playlistId == playlistId;

  @override
  int get hashCode => playlistId.hashCode;
}

/// The Favourites list, newest first (its file is named [title]).
class ExportFavourites extends ExportSelection {
  const ExportFavourites(this.title);
  final String title;

  @override
  bool operator ==(Object other) =>
      other is ExportFavourites && other.title == title;

  @override
  int get hashCode => title.hashCode;
}

/// "Export all playlists": one file per user playlist that has songs.
class ExportAllPlaylists extends ExportSelection {
  const ExportAllPlaylists();

  @override
  bool operator ==(Object other) => other is ExportAllPlaylists;

  @override
  int get hashCode => (ExportAllPlaylists).hashCode;
}

/// A named list of songs, in order.
class ExportList {
  const ExportList({required this.name, required this.songs});
  final String name;
  final List<ExportSong> songs;
}

/// Loads the lists for a selection. Songs whose file is gone (marked missing by the last scan)
/// are left out, since no app could play them.
///
/// The two queries here (playlist entries of every playlist at once, and the playlist names)
/// belong in `lib/data/queries/playlist_queries.dart`; they are here only because screen agents
/// may not edit lib/data (listed in the milestone-1 report).
class ExportSources {
  ExportSources(this._db);

  final AppDatabase _db;

  Future<List<ExportList>> load(ExportSelection selection) async {
    switch (selection) {
      case ExportOnePlaylist(:final playlistId):
        final playlist = await (_db.select(
          _db.playlists,
        )..where((p) => p.id.equals(playlistId))).getSingleOrNull();
        if (playlist == null) {
          throw StateError('No playlist with id $playlistId.');
        }
        final entries = await _db.playlistQueries.entries(playlistId);
        final songs = await _songsById([for (final e in entries) e.songId]);
        return [
          _list(playlist.name, [for (final e in entries) e.songId], songs),
        ];
      case ExportFavourites(:final title):
        final ids = await _db.favouriteQueries.watchFavouriteSongIds().first;
        return [_list(title, ids, await _songsById(ids))];
      case ExportAllPlaylists():
        final playlists =
            await (_db.select(_db.playlists)..orderBy([
                  (p) => OrderingTerm.asc(p.name.collate(Collate.noCase)),
                  (p) => OrderingTerm.asc(p.id),
                ]))
                .get();
        final entries =
            await (_db.select(_db.playlistSongs)..orderBy([
                  (e) => OrderingTerm.asc(e.playlistId),
                  (e) => OrderingTerm.asc(e.position),
                ]))
                .get();
        final songs = await _songsById({for (final e in entries) e.songId});
        final idsByPlaylist = <int, List<int>>{};
        for (final entry in entries) {
          (idsByPlaylist[entry.playlistId] ??= []).add(entry.songId);
        }
        return [
          for (final playlist in playlists)
            if (_list(
                  playlist.name,
                  idsByPlaylist[playlist.id] ?? const [],
                  songs,
                )
                case final list when list.songs.isNotEmpty)
              list,
        ];
    }
  }

  Future<Map<int, Song>> _songsById(Iterable<int> ids) async {
    if (ids.isEmpty) return const {};
    final songs = await _db.songQueries.songsByIds(ids.toSet());
    return {for (final song in songs) song.id: song};
  }

  ExportList _list(
    String name,
    List<int> orderedIds,
    Map<int, Song> songsById,
  ) => ExportList(
    name: name,
    songs: [
      for (final id in orderedIds)
        if (songsById[id] case final song? when !song.isMissing)
          ExportSong(
            title: song.title,
            artist: song.artist,
            durationMs: song.durationMs,
            absolutePath: song.path,
          ),
    ],
  );
}
