// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'smart_playlist_queries.dart';

// ignore_for_file: type=lint
mixin _$SmartPlaylistQueriesMixin on DatabaseAccessor<AppDatabase> {
  $SmartPlaylistsTable get smartPlaylists => attachedDatabase.smartPlaylists;
  SmartPlaylistQueriesManager get managers => SmartPlaylistQueriesManager(this);
}

class SmartPlaylistQueriesManager {
  final _$SmartPlaylistQueriesMixin _db;
  SmartPlaylistQueriesManager(this._db);
  $$SmartPlaylistsTableTableManager get smartPlaylists =>
      $$SmartPlaylistsTableTableManager(
        _db.attachedDatabase,
        _db.smartPlaylists,
      );
}
