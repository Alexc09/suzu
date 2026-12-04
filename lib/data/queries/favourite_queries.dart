import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

part 'favourite_queries.g.dart';

/// Favourites and star ratings.
@DriftAccessor(tables: [Favourites, Ratings])
class FavouriteQueries extends DatabaseAccessor<AppDatabase>
    with _$FavouriteQueriesMixin {
  FavouriteQueries(super.attachedDatabase);

  Future<void> addFavourite(int songId, DateTime now) =>
      into(favourites).insert(
          FavouritesCompanion.insert(songId: Value(songId), addedAt: now),
          mode: InsertMode.insertOrIgnore);

  Future<int> removeFavourite(int songId) =>
      (delete(favourites)..where((f) => f.songId.equals(songId))).go();

  Future<bool> isFavourite(int songId) async =>
      await (select(favourites)..where((f) => f.songId.equals(songId)))
          .getSingleOrNull() !=
      null;

  /// Favourite song ids, newest first.
  Stream<List<int>> watchFavouriteSongIds() {
    final query = selectOnly(favourites)
      ..addColumns([favourites.songId])
      ..orderBy([
        OrderingTerm.desc(favourites.addedAt),
        OrderingTerm.desc(favourites.songId),
      ]);
    return query
        .watch()
        .map((rows) => [for (final r in rows) r.read(favourites.songId)!]);
  }

  Future<void> setRating(int songId, int stars, DateTime now) =>
      into(ratings).insertOnConflictUpdate(RatingsCompanion.insert(
          songId: Value(songId), stars: stars, ratedAt: now));

  Future<int> clearRating(int songId) =>
      (delete(ratings)..where((r) => r.songId.equals(songId))).go();

  Future<int?> ratingFor(int songId) async {
    final row = await (select(ratings)..where((r) => r.songId.equals(songId)))
        .getSingleOrNull();
    return row?.stars;
  }
}
