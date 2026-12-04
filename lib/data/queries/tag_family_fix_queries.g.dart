// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tag_family_fix_queries.dart';

// ignore_for_file: type=lint
mixin _$TagFamilyFixQueriesMixin on DatabaseAccessor<AppDatabase> {
  $SongsTable get songs => attachedDatabase.songs;
  $TagFamilyFixesTable get tagFamilyFixes => attachedDatabase.tagFamilyFixes;
  TagFamilyFixQueriesManager get managers => TagFamilyFixQueriesManager(this);
}

class TagFamilyFixQueriesManager {
  final _$TagFamilyFixQueriesMixin _db;
  TagFamilyFixQueriesManager(this._db);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db.attachedDatabase, _db.songs);
  $$TagFamilyFixesTableTableManager get tagFamilyFixes =>
      $$TagFamilyFixesTableTableManager(
        _db.attachedDatabase,
        _db.tagFamilyFixes,
      );
}
