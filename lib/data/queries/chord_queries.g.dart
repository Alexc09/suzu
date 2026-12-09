// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chord_queries.dart';

// ignore_for_file: type=lint
mixin _$ChordQueriesMixin on DatabaseAccessor<AppDatabase> {
  $SongsTable get songs => attachedDatabase.songs;
  $SongChordResultsTable get songChordResults =>
      attachedDatabase.songChordResults;
  $SongChordPicksTable get songChordPicks => attachedDatabase.songChordPicks;
  ChordQueriesManager get managers => ChordQueriesManager(this);
}

class ChordQueriesManager {
  final _$ChordQueriesMixin _db;
  ChordQueriesManager(this._db);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db.attachedDatabase, _db.songs);
  $$SongChordResultsTableTableManager get songChordResults =>
      $$SongChordResultsTableTableManager(
        _db.attachedDatabase,
        _db.songChordResults,
      );
  $$SongChordPicksTableTableManager get songChordPicks =>
      $$SongChordPicksTableTableManager(
        _db.attachedDatabase,
        _db.songChordPicks,
      );
}
