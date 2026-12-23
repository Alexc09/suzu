import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../data/config/tuning.dart';
import '../../data/logic/song_sort.dart';
import '../../data/queries/library_song.dart';
import '../../features/library/library_groups.dart';

/// A playlist (the user's own, or a smart playlist with the songs its rules match now) as
/// the car lists it.
@immutable
class CarPlaylistInput {
  const CarPlaylistInput({required this.id, required this.name, required this.songIds});

  final int id;
  final String name;

  /// In playlist order; a song may appear more than once. Null: not known now, so the car keeps the last
  /// list it got.
  final List<int>? songIds;
}

/// A sound mix as the car lists it.
@immutable
class CarMixInput {
  const CarMixInput({
    required this.mixIndex,
    required this.name,
    required this.title,
    required this.songIds,
  });

  /// Which mix it is in the app; its place in the car's list is another one.
  final int mixIndex;

  /// "Energetic": the app's "Playing from" name.
  final String name;

  /// The app's own full mix title ("Energetic · Paper Lanterns, Ember Road & more").
  final String title;

  /// Most typical song first.
  final List<int> songIds;
}

/// What the car's browse tree is made from, read from the app's database and mixes.
@immutable
class CarSnapshotInputs {
  const CarSnapshotInputs({
    required this.songs,
    required this.recentSongIds,
    required this.favouriteSongIds,
    required this.playlists,
    required this.smartPlaylists,
    required this.mixes,
    required this.isAiOn,
    required this.playRule,
    required this.recentLimit,
    this.songFiles = const {},
  });

  /// Every present song, in any order.
  final List<LibrarySong> songs;

  /// Newest first.
  final List<int> recentSongIds;

  /// Newest first, as on the Favourites page.
  final List<int> favouriteSongIds;
  final List<CarPlaylistInput> playlists;

  /// In creation order, as on the Playlists tab. Sent only while AI is on.
  final List<CarPlaylistInput> smartPlaylists;

  /// Empty when AI is off.
  final List<CarMixInput> mixes;
  final bool isAiOn;
  final PlayTuning playRule;
  final int recentLimit;

  /// By song id. The playback service compares the path before it plays a song by the MediaStore id
  /// here, which another file may have got since, and loads a cover again when its file changed.
  final Map<int, SongFile> songFiles;
}

/// The format Kotlin reads (CarLibrary.FORMAT_VERSION in car/CarLibrary.kt).
const int carSnapshotVersion = 1;

/// The car library snapshot as JSON (docs/architecture.md › Android Auto). Folders and artists
/// are grouped here, with the Library tab's own rules, so the car shows the same groups as the
/// app: folders with the most songs first (the car design), artists with the most songs first
/// and "Unknown artist" last. Lists only name present songs. The songs go album by album, each in
/// track order, because the car's search lists what it finds in this order.
String buildCarSnapshotJson(CarSnapshotInputs inputs) {
  final presentIds = {for (final song in inputs.songs) song.id};
  List<int> present(List<int> songIds) => [
    for (final id in songIds)
      if (presentIds.contains(id)) id,
  ];
  Map<String, Object?> playlistJson(CarPlaylistInput playlist) => {
    'id': playlist.id,
    'name': playlist.name,
    if (playlist.songIds case final songIds?) 'songIds': present(songIds),
  };
  final songById = {for (final song in inputs.songs) song.id: song};
  return jsonEncode({
    'version': carSnapshotVersion,
    'isAiOn': inputs.isAiOn,
    'recentLimit': inputs.recentLimit,
    'playRule': {
      'countMinSeconds': inputs.playRule.countMinSeconds,
      'countMinPercent': inputs.playRule.countMinPercent,
    },
    'songs': [
      for (final SongEntry(:song) in sortSongs(inputs.songs, _byAlbum).whereType<SongEntry>())
        {
          'id': song.id,
          'mediaStoreId': song.mediaStoreId,
          'title': song.title,
          // A "no artist" tag goes as none, so the car shows "Unknown artist" (R2-F09).
          'artist': isUnknownArtist(song.artist) ? '' : song.artist.trim(),
          'album': song.album.trim(),
          'durationMs': song.durationMs,
          if (inputs.songFiles[song.id] case final file?) ...{
            'path': file.path,
            'modifiedSec': file.modifiedSec,
          },
        },
    ],
    'recentSongIds': present(inputs.recentSongIds),
    'favouriteSongIds': present(inputs.favouriteSongIds),
    'playlists': [for (final playlist in inputs.playlists) playlistJson(playlist)],
    'smartPlaylists': [
      if (inputs.isAiOn)
        for (final playlist in inputs.smartPlaylists) playlistJson(playlist),
    ],
    'mixes': [
      if (inputs.isAiOn)
        for (final mix in inputs.mixes)
          {
            'id': mix.mixIndex,
            'name': mix.name,
            'title': mix.title,
            'songIds': present(mix.songIds),
          },
    ],
    'folders': [
      for (final folder in _foldersBySongCount(inputs.songs))
        {
          'topFolder': _topFolder(songById[folder.songIds.first]!.relativePath),
          'path': folder.name,
          'songIds': folder.songIds,
        },
    ],
    'artists': [
      for (final artist in groupArtists(inputs.songs))
        {'name': artist.name, 'songIds': artist.songIds},
    ],
  });
}

const _byAlbum = SongSortChoice(SongSortKey.album, SortDirection.ascending);

/// The Library tab's folders, most songs first, then by path.
List<SongGroup> _foldersBySongCount(List<LibrarySong> songs) {
  final folders = groupFolders(songs);
  final pathOrder = {for (var i = 0; i < folders.length; i++) folders[i]: i};
  return folders..sort((a, b) {
    final bySongs = b.songCount.compareTo(a.songCount);
    return bySongs != 0 ? bySongs : pathOrder[a]!.compareTo(pathOrder[b]!);
  });
}

/// "Music/Anime/OST/" → "Music".
String _topFolder(String relativePath) =>
    relativePath.split('/').firstWhere((part) => part.isNotEmpty, orElse: () => '');
