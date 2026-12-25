import 'package:flutter/foundation.dart';

import '../../data/database/app_database.dart';
import '../../data/repositories/favourites_repository.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/repositories/playlist_repository.dart';
import '../../data/smart_playlist_providers.dart';
import 'm3u8_builder.dart';

/// What the Export sheet exports (spec §6.15 "What can be exported"; design tonal-export.js
/// `kindOf`). A smart playlist is saved as the songs it holds now (a fixed snapshot),
/// and so is a sound mix.
sealed class ExportSelection {
  const ExportSelection();
}

/// One user playlist.
class ExportOnePlaylist extends ExportSelection {
  const ExportOnePlaylist(this.playlistId);
  final int playlistId;

  @override
  bool operator ==(Object other) => other is ExportOnePlaylist && other.playlistId == playlistId;

  @override
  int get hashCode => playlistId.hashCode;
}

/// The Favourites list, newest first (its file is named [title]).
class ExportFavourites extends ExportSelection {
  const ExportFavourites(this.title);
  final String title;

  @override
  bool operator ==(Object other) => other is ExportFavourites && other.title == title;

  @override
  int get hashCode => title.hashCode;
}

/// One smart playlist, as the songs its rules match now (⋮ › Export on its page).
class ExportSmartPlaylist extends ExportSelection {
  const ExportSmartPlaylist(this.smartPlaylistId);
  final int smartPlaylistId;

  @override
  bool operator ==(Object other) =>
      other is ExportSmartPlaylist && other.smartPlaylistId == smartPlaylistId;

  @override
  int get hashCode => Object.hash(ExportSmartPlaylist, smartPlaylistId);
}

/// One sound mix, as the songs it holds now.
class ExportSoundMix extends ExportSelection {
  const ExportSoundMix({required this.title, required this.songIds});
  final String title;
  final List<int> songIds;

  @override
  bool operator ==(Object other) =>
      other is ExportSoundMix && other.title == title && listEquals(other.songIds, songIds);

  @override
  int get hashCode => Object.hash(title, Object.hashAll(songIds));
}

/// "Export all playlists": one file per user playlist that has songs, then one per smart
/// playlist that has songs. While the AI features are off, those that need them are left out.
class ExportAllPlaylists extends ExportSelection {
  const ExportAllPlaylists();

  @override
  bool operator ==(Object other) => other is ExportAllPlaylists;

  @override
  int get hashCode => (ExportAllPlaylists).hashCode;
}

/// A named list of songs, in order.
class ExportList {
  const ExportList({required this.name, required this.songs, this.isSnapshot = false});
  final String name;
  final List<ExportSong> songs;

  /// A smart playlist or a sound mix: the file keeps the songs it holds now and will not change later.
  final bool isSnapshot;
}

/// The chord progressions of [songCount] songs could not be worked out, so songs may be missing: no file
/// is better than a wrong one.
class ExportLacksProgressions implements Exception {
  const ExportLacksProgressions(this.songCount);
  final int songCount;

  @override
  String toString() => 'The chord progressions of $songCount songs are not worked out.';
}

/// Loads the lists for a selection. Songs whose file is gone (marked missing by the last scan)
/// are left out, since no app could play them.
class ExportSources {
  ExportSources(
    this._playlists,
    this._favourites,
    this._library, {
    required this.smartPlaylists,
    required this.isAiOn,
  });

  final PlaylistRepository _playlists;
  final FavouritesRepository _favourites;
  final LibraryRepository _library;

  /// Every smart playlist with the songs its rules match now.
  final Future<List<SmartPlaylistSongs>> Function() smartPlaylists;

  /// While off, Export all leaves out the smart playlists that need the AI features.
  final bool isAiOn;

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
      case ExportSmartPlaylist(:final smartPlaylistId):
        final smart = (await smartPlaylists())
            .where((p) => p.playlist.id == smartPlaylistId)
            .firstOrNull;
        if (smart == null) {
          throw StateError('No smart playlist with id $smartPlaylistId.');
        }
        _checkComplete([smart]);
        return [
          _list(
            smart.playlist.name,
            smart.songIds,
            await _songsById(smart.songIds),
            isSnapshot: true,
          ),
        ];
      case ExportSoundMix(:final title, :final songIds):
        return [_list(title, songIds, await _songsById(songIds), isSnapshot: true)];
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
        final smart = [
          for (final p in await smartPlaylists())
            if (p.playlist.worksWith(isAiOn: isAiOn)) p,
        ];
        _checkComplete(smart);
        final smartSongs = await _songsById({for (final p in smart) ...p.songIds});
        return [
          for (final MapEntry(key: id, value: ids) in idsByPlaylist.entries)
            if (_list(names[id]!, ids, songs) case final list when list.songs.isNotEmpty) list,
          for (final p in smart)
            if (_list(p.playlist.name, p.songIds, smartSongs, isSnapshot: true) case final list
                when list.songs.isNotEmpty)
              list,
        ];
    }
  }

  void _checkComplete(List<SmartPlaylistSongs> playlists) {
    for (final playlist in playlists) {
      if (playlist.soFar == SmartSoFar.progressionsFailed) {
        throw ExportLacksProgressions(playlist.waitingSongCount);
      }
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
    Map<int, Song> songsById, {
    bool isSnapshot = false,
  }) => ExportList(
    name: name,
    isSnapshot: isSnapshot,
    songs: [
      for (final id in orderedIds)
        if (songsById[id] case final song? when !song.isMissing)
          ExportSong(
            title: song.title,
            artist: song.artist,
            durationMs: song.durationMs,
            absolutePath: song.path,
            mediaStoreId: song.mediaStoreId,
          ),
    ],
  );
}
