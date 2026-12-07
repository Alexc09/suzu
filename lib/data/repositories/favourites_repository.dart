import '../clock.dart';
import '../database/app_database.dart';

/// Lowest and highest star rating.
const int minStars = 1;
const int maxStars = 5;

/// Favourites and star ratings.
class FavouritesRepository {
  FavouritesRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  Future<void> addFavourite(int songId) =>
      _db.favouriteQueries.addFavourite(songId, _clock());

  Future<void> removeFavourite(int songId) =>
      _db.favouriteQueries.removeFavourite(songId);

  Future<bool> isFavourite(int songId) =>
      _db.favouriteQueries.isFavourite(songId);

  /// Newest first.
  Stream<List<int>> watchFavouriteSongIds() =>
      _db.favouriteQueries.watchFavouriteSongIds();

  Future<void> setRating(int songId, int stars) {
    if (stars < minStars || stars > maxStars) {
      throw ArgumentError.value(
          stars, 'stars', 'must be $minStars to $maxStars');
    }
    return _db.favouriteQueries.setRating(songId, stars, _clock());
  }

  Future<void> clearRating(int songId) =>
      _db.favouriteQueries.clearRating(songId);

  /// Every rating as song id → stars (1–5), live.
  Stream<Map<int, int>> watchRatings() => _db.favouriteQueries.watchRatings();

  Future<int?> ratingFor(int songId) => _db.favouriteQueries.ratingFor(songId);
}
