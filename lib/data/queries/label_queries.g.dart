// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'label_queries.dart';

// ignore_for_file: type=lint
mixin _$LabelQueriesMixin on DatabaseAccessor<AppDatabase> {
  $SongsTable get songs => attachedDatabase.songs;
  $LabelFixesTable get labelFixes => attachedDatabase.labelFixes;
  $PinnedLabelsTable get pinnedLabels => attachedDatabase.pinnedLabels;
  LabelQueriesManager get managers => LabelQueriesManager(this);
}

class LabelQueriesManager {
  final _$LabelQueriesMixin _db;
  LabelQueriesManager(this._db);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db.attachedDatabase, _db.songs);
  $$LabelFixesTableTableManager get labelFixes =>
      $$LabelFixesTableTableManager(_db.attachedDatabase, _db.labelFixes);
  $$PinnedLabelsTableTableManager get pinnedLabels =>
      $$PinnedLabelsTableTableManager(_db.attachedDatabase, _db.pinnedLabels);
}
