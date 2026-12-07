import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

part 'favourite_queries.g.dart';

/// Favourites and star ratings.
@DriftAccessor(tables: [Favourites, Ratings])
class FavouriteQueries extends DatabaseAccessor<AppDatabase> with _$FavouriteQueriesMixin {
  FavouriteQueries(super.attachedDatabase);

  Future<void> addFavourite(int songId, DateTime now) => into(favourites).insert(
    FavouritesCompanion.insert(songId: Value(songId), addedAt: now),
    mode: InsertMode.insertOrIgnore,
  );

  Future<int> removeFavourite(int songId) =>
      (delete(favourites)..where((f) => f.songId.equals(songId))).go();

  Future<bool> isFavourite(int songId) async => await addedAt(songId) != null;

  /// When [songId] became a favourite, or null when it is none.
  Future<DateTime?> addedAt(int songId) async => (await (select(
    favourites,
  )..where((f) => f.songId.equals(songId))).getSingleOrNull())?.addedAt;

  /// Favourite song ids, newest first. Songs that are missing (file gone or deleted from the
  /// phone) are left out but stay favourites, so they come back with the song. Re-emitted when
  /// the songs table changes too.
  Stream<List<int>> watchFavouriteSongIds() {
    final songs = attachedDatabase.songs;
    final query = selectOnly(favourites)
      ..addColumns([favourites.songId])
      ..join([innerJoin(songs, songs.id.equalsExp(favourites.songId), useColumns: false)])
      ..where(songs.isMissing.equals(false))
      ..orderBy([OrderingTerm.desc(favourites.addedAt), OrderingTerm.desc(favourites.songId)]);
    return query.watch().map((rows) => [for (final r in rows) r.read(favourites.songId)!]);
  }

  Future<void> setRating(int songId, int stars, DateTime now) =>
      into(ratings).insertOnConflictUpdate(
        RatingsCompanion.insert(songId: Value(songId), stars: stars, ratedAt: now),
      );

  Future<int> clearRating(int songId) =>
      (delete(ratings)..where((r) => r.songId.equals(songId))).go();

  /// Every rating as song id → stars (1–5), missing songs included (smart playlists' Rating
  /// rule reads it next to the present songs).
  Future<Map<int, int>> allRatings() async => {
    for (final row in await select(ratings).get()) row.songId: row.stars,
  };

  /// Every favourite song id, missing songs included.
  Future<Set<int>> allFavouriteSongIds() async {
    final query = selectOnly(favourites)..addColumns([favourites.songId]);
    return {for (final row in await query.get()) row.read(favourites.songId)!};
  }

  Stream<Map<int, int>> watchRatings() =>
      select(ratings).watch().map((rows) => {for (final r in rows) r.songId: r.stars});

  Future<int?> ratingFor(int songId) async {
    final row = await (select(ratings)..where((r) => r.songId.equals(songId))).getSingleOrNull();
    return row?.stars;
  }
}
