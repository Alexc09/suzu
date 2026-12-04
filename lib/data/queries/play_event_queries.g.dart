// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'play_event_queries.dart';

// ignore_for_file: type=lint
mixin _$PlayEventQueriesMixin on DatabaseAccessor<AppDatabase> {
  $SongsTable get songs => attachedDatabase.songs;
  $PlayEventsTable get playEvents => attachedDatabase.playEvents;
  PlayEventQueriesManager get managers => PlayEventQueriesManager(this);
}

class PlayEventQueriesManager {
  final _$PlayEventQueriesMixin _db;
  PlayEventQueriesManager(this._db);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db.attachedDatabase, _db.songs);
  $$PlayEventsTableTableManager get playEvents =>
      $$PlayEventsTableTableManager(_db.attachedDatabase, _db.playEvents);
}
