// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'favourite_queries.dart';

// ignore_for_file: type=lint
mixin _$FavouriteQueriesMixin on DatabaseAccessor<AppDatabase> {
  $SongsTable get songs => attachedDatabase.songs;
  $FavouritesTable get favourites => attachedDatabase.favourites;
  $RatingsTable get ratings => attachedDatabase.ratings;
  FavouriteQueriesManager get managers => FavouriteQueriesManager(this);
}

class FavouriteQueriesManager {
  final _$FavouriteQueriesMixin _db;
  FavouriteQueriesManager(this._db);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db.attachedDatabase, _db.songs);
  $$FavouritesTableTableManager get favourites =>
      $$FavouritesTableTableManager(_db.attachedDatabase, _db.favourites);
  $$RatingsTableTableManager get ratings =>
      $$RatingsTableTableManager(_db.attachedDatabase, _db.ratings);
}
