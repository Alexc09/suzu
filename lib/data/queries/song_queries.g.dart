// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'song_queries.dart';

// ignore_for_file: type=lint
mixin _$SongQueriesMixin on DatabaseAccessor<AppDatabase> {
  $SongsTable get songs => attachedDatabase.songs;
  $MusicFoldersTable get musicFolders => attachedDatabase.musicFolders;
  SongQueriesManager get managers => SongQueriesManager(this);
}

class SongQueriesManager {
  final _$SongQueriesMixin _db;
  SongQueriesManager(this._db);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db.attachedDatabase, _db.songs);
  $$MusicFoldersTableTableManager get musicFolders =>
      $$MusicFoldersTableTableManager(_db.attachedDatabase, _db.musicFolders);
}
