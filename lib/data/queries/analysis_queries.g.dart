// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analysis_queries.dart';

// ignore_for_file: type=lint
mixin _$AnalysisQueriesMixin on DatabaseAccessor<AppDatabase> {
  $SongsTable get songs => attachedDatabase.songs;
  $SongAnalysisTable get songAnalysis => attachedDatabase.songAnalysis;
  AnalysisQueriesManager get managers => AnalysisQueriesManager(this);
}

class AnalysisQueriesManager {
  final _$AnalysisQueriesMixin _db;
  AnalysisQueriesManager(this._db);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db.attachedDatabase, _db.songs);
  $$SongAnalysisTableTableManager get songAnalysis =>
      $$SongAnalysisTableTableManager(_db.attachedDatabase, _db.songAnalysis);
}
