// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'playlist_queries.dart';

// ignore_for_file: type=lint
mixin _$PlaylistQueriesMixin on DatabaseAccessor<AppDatabase> {
  $PlaylistsTable get playlists => attachedDatabase.playlists;
  $SongsTable get songs => attachedDatabase.songs;
  $PlaylistSongsTable get playlistSongs => attachedDatabase.playlistSongs;
  PlaylistQueriesManager get managers => PlaylistQueriesManager(this);
}

class PlaylistQueriesManager {
  final _$PlaylistQueriesMixin _db;
  PlaylistQueriesManager(this._db);
  $$PlaylistsTableTableManager get playlists =>
      $$PlaylistsTableTableManager(_db.attachedDatabase, _db.playlists);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db.attachedDatabase, _db.songs);
  $$PlaylistSongsTableTableManager get playlistSongs =>
      $$PlaylistSongsTableTableManager(_db.attachedDatabase, _db.playlistSongs);
}
