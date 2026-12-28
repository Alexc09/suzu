import 'package:drift/drift.dart';

import '../database/app_database.dart';

/// Every row of the tables a restore replaces, as they are (Undo restore). The play history is not
/// here: a restore only adds to it.
class UserTables {
  const UserTables._({
    required this._playlists,
    required this._playlistSongs,
    required this._favourites,
    required this._ratings,
    required this._notes,
    required this._labelFixes,
    required this._tagFamilyFixes,
    required this._pinnedLabels,
    required this._smartPlaylists,
    required this._chordPicks,
    required this._ownProgressions,
  });

  final List<Playlist> _playlists;
  final List<PlaylistSong> _playlistSongs;
  final List<Favourite> _favourites;
  final List<Rating> _ratings;
  final List<SongNote> _notes;
  final List<LabelFix> _labelFixes;
  final List<TagFamilyFixRow> _tagFamilyFixes;
  final List<PinnedLabel> _pinnedLabels;
  final List<SmartPlaylistRow> _smartPlaylists;
  final List<SongChordPickRow> _chordPicks;
  final List<OwnProgressionRow> _ownProgressions;
}

extension UserTablesQueries on AppDatabase {
  Future<UserTables> readUserTables() => transaction(
    () async => UserTables._(
      playlists: await select(playlists).get(),
      playlistSongs: await select(playlistSongs).get(),
      favourites: await select(favourites).get(),
      ratings: await select(ratings).get(),
      notes: await select(songNotes).get(),
      labelFixes: await select(labelFixes).get(),
      tagFamilyFixes: await select(tagFamilyFixes).get(),
      pinnedLabels: await select(pinnedLabels).get(),
      smartPlaylists: await select(smartPlaylists).get(),
      chordPicks: await select(songChordPicks).get(),
      ownProgressions: await select(ownProgressions).get(),
    ),
  );

  /// Puts [tables] back, ids included. Song rows are never deleted, so every song is still there.
  Future<void> replaceUserTables(UserTables tables) => transaction(() async {
    Future<void> replace<T extends Table, D>(
      TableInfo<T, D> table,
      List<Insertable<D>> rows,
    ) async {
      await delete(table).go();
      await batch((batch) => batch.insertAll(table, rows));
    }

    await replace(playlists, tables._playlists); // Its songs go with a playlist.
    await replace(playlistSongs, tables._playlistSongs);
    await replace(favourites, tables._favourites);
    await replace(ratings, tables._ratings);
    await replace(songNotes, tables._notes);
    await replace(labelFixes, tables._labelFixes);
    await replace(tagFamilyFixes, tables._tagFamilyFixes);
    await replace(pinnedLabels, tables._pinnedLabels);
    await replace(smartPlaylists, tables._smartPlaylists);
    await replace(songChordPicks, tables._chordPicks);
    await replace(ownProgressions, tables._ownProgressions);
  });
}
