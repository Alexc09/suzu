import '../../data/database/app_database.dart';
import '../../data/repositories/favourites_repository.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/repositories/playlist_repository.dart';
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
class ExportSources {
  ExportSources(this._playlists, this._favourites, this._library);

  final PlaylistRepository _playlists;
  final FavouritesRepository _favourites;
  final LibraryRepository _library;

  Future<List<ExportList>> load(ExportSelection selection) async {
    switch (selection) {
      case ExportOnePlaylist(:final playlistId):
        final playlist = await _playlists.playlistById(playlistId);
        if (playlist == null) {
          throw StateError('No playlist with id $playlistId.');
        }
        final entries = await _playlists.entries(playlistId);
        final songs = await _songsById([for (final e in entries) e.songId]);
        return [
          _list(playlist.name, [for (final e in entries) e.songId], songs),
        ];
      case ExportFavourites(:final title):
        final ids = await _favourites.watchFavouriteSongIds().first;
        return [_list(title, ids, await _songsById(ids))];
      case ExportAllPlaylists():
        // Playlists by name, entries in order; empty playlists have no entries.
        final entries = await _playlists.allEntriesWithPlaylistNames();
        final songs = await _songsById({for (final e in entries) e.songId});
        final names = <int, String>{};
        final idsByPlaylist = <int, List<int>>{};
        for (final entry in entries) {
          names[entry.playlistId] = entry.playlistName;
          (idsByPlaylist[entry.playlistId] ??= []).add(entry.songId);
        }
        return [
          for (final MapEntry(key: id, value: ids) in idsByPlaylist.entries)
            if (_list(names[id]!, ids, songs) case final list
                when list.songs.isNotEmpty)
              list,
        ];
    }
  }

  Future<Map<int, Song>> _songsById(Iterable<int> ids) async {
    if (ids.isEmpty) return const {};
    final songs = await _library.songsByIds(ids.toSet());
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
