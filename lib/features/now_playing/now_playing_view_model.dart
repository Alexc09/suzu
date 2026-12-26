import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/current_then_changes.dart';
import '../../data/logic/labels.dart' show UserLabelFix;
import '../../data/logic/long_mix.dart';
import '../../data/database/app_database.dart';
import '../../data/database/reload_on_table_updates.dart';
import '../../data/logic/similarity.dart';
import '../../data/providers.dart';
import '../../data/repositories/labels_repository.dart' show tagFamilyFixOf;
import '../../platform/models.dart';
import '../../platform/providers.dart';
import 'now_playing_host.dart';
import 'song_tags.dart';

/// Cover size asked from the library for the big Now playing cover.
const int nowPlayingArtworkPx = 1024;

/// The player's state, every change and every 500 ms while playing. Widgets select only the
/// fields they show.
final nowPlayingPlayerStateProvider = StreamProvider.autoDispose<PlayerState>((ref) {
  final player = ref.read(playerServiceProvider);
  return currentThenChanges(() => player.state, player.states);
});

/// The current song's id, or null when the queue is empty.
final nowPlayingSongIdProvider = Provider.autoDispose<int?>((ref) {
  // Before the stream's first value the player itself is asked, so that the page opens with its
  // cover in place.
  final player = ref.read(playerServiceProvider);
  return ref.watch(
    nowPlayingPlayerStateProvider.select((s) => (s.value ?? player.state).currentSongId),
  );
});

/// One song's row, kept up to date. Apart from [nowPlayingSongProvider], whose tags take longer.
final songRowProvider = FutureProvider.autoDispose.family<Song, int>((ref, songId) async {
  final db = ref.watch(databaseProvider);
  reloadOnTableUpdates(ref, db, [db.songs]);
  final rows = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
  if (rows.isEmpty) throw StateError('Song $songId is not in the library.');
  return rows.single;
});

/// One song's details for Now playing and Song info.
@immutable
class NowPlayingSong {
  const NowPlayingSong({
    required this.song,
    required this.tags,
    this.longFile = LongFileState.short,
    this.isLoudnessMeasured = false,
  });

  final Song song;

  /// Null when the song has no sound tags yet.
  final SongTags? tags;

  /// Mix or one piece, after the user's answer. The rule needs only the length and the name, so
  /// this is known before the song is analysed (bug hunt 2026-12-09).
  final LongFileState longFile;

  /// The phone measured the song's loudness.
  final bool isLoudnessMeasured;
}

final nowPlayingSongProvider = FutureProvider.autoDispose.family<NowPlayingSong, int>((
  ref,
  songId,
) async {
  // Edit tags, new tags and the user's fixes show at once in Now playing and Song info.
  final db = ref.watch(databaseProvider);
  reloadOnTableUpdates(ref, db, [db.songAnalysis, db.labelFixes, db.tagFamilyFixes]);
  final song = await ref.watch(songRowProvider(songId).future);
  final labels = ref.read(labelsRepositoryProvider);
  final analysis = await db.analysisQueries.analysisFor(songId);
  // "Hide this label" on a language is library-wide: Song info says "Not shown".
  final hiddenLanguages = {
    for (final fix in await labels.allFixes())
      if (fix.action == LabelFixAction.hide &&
          fix.field == LabelField.language &&
          fix.value != null)
        fix.value!,
  };
  final fixes = await labels.fixesForSong(songId);
  final longFile = longFileGuess(
    durationMs: song.durationMs,
    title: song.title,
    fileName: song.fileName,
    tuning: ref.read(tuningProvider).longMixes,
  );
  final tags = analysis == null
      ? null
      : songTags(
          analysis,
          fixes,
          ref.read(tuningProvider).labels,
          ref.read(tuningProvider).songTags,
          familyFixes: [
            for (final fix in await labels.tagFamilyFixesForSong(songId)) tagFamilyFixOf(fix),
          ],
          hiddenLanguages: hiddenLanguages,
          longFile: longFile,
        );
  return NowPlayingSong(
    song: song,
    tags: tags,
    isLoudnessMeasured: analysis?.loudnessLufs != null,
    longFile: LongFileState(
      guess: longFile,
      userSaysMix: userSaysMix([
        for (final fix in fixes)
          UserLabelFix(songId: fix.songId, field: fix.field, action: fix.action, value: fix.value),
      ]),
    ),
  );
});

final _favouriteSongIdsProvider = StreamProvider.autoDispose<List<int>>(
  (ref) => ref.watch(favouritesRepositoryProvider).watchFavouriteSongIds(),
);

/// Whether a song is in Favourites, kept live. One list for every song, so that the heart is right
/// in the very frame in which the next song starts.
final nowPlayingIsFavouriteProvider = Provider.autoDispose.family<bool, int>(
  (ref, songId) =>
      ref.watch(_favouriteSongIdsProvider.select((ids) => ids.value?.contains(songId) ?? false)),
);

/// The song's star rating, or null.
class SongRatingNotifier extends AsyncNotifier<int?> {
  SongRatingNotifier(this.songId);

  final int songId;

  @override
  Future<int?> build() => ref.read(favouritesRepositoryProvider).ratingFor(songId);

  /// Tapping the star that is already set clears the rating (spec §2 "Star rating").
  Future<void> tapStar(int stars) async {
    final favourites = ref.read(favouritesRepositoryProvider);
    if (state.value == stars) {
      await favourites.clearRating(songId);
      if (ref.mounted) state = const AsyncData(null);
    } else {
      await favourites.setRating(songId, stars);
      if (ref.mounted) state = AsyncData(stars);
    }
  }
}

final songRatingProvider = AsyncNotifierProvider.autoDispose.family<SongRatingNotifier, int?, int>(
  SongRatingNotifier.new,
);

/// Now playing's buttons. Everything goes straight to the player except shuffle, which the
/// host's controller owns.
class NowPlayingActions {
  NowPlayingActions(this._ref);

  final Ref _ref;

  Future<void> playPause() {
    final player = _ref.read(playerServiceProvider);
    return player.state.isPlaying ? player.pause() : player.play();
  }

  Future<void> next() => _ref.read(playerServiceProvider).skipToNext();

  /// Restarts the song when more than 3 s in, else the previous song (the player's rule).
  Future<void> previous() => _ref.read(playerServiceProvider).skipToPrevious();

  Future<void> seekTo(Duration position) =>
      _ref.read(playerServiceProvider).seekTo(position.inMilliseconds);

  /// Plays [songId] from exactly [start], also when the player is paused or on another song. True when
  /// this started another song.
  Future<bool> playFrom(int songId, Duration start) async {
    // The player counts whole milliseconds: rounded up, so it is never just before the place.
    final positionMs = (start.inMicroseconds / Duration.microsecondsPerMillisecond).ceil();
    final player = _ref.read(playerServiceProvider);
    if (player.state.currentSongId != songId) {
      await _ref.read(nowPlayingHostProvider).playSongFrom(songId, positionMs: positionMs);
      return true;
    }
    await player.seekTo(positionMs);
    await player.play();
    return false;
  }

  /// Off → all → one → off (spec §4.10).
  Future<void> cycleRepeat() {
    final player = _ref.read(playerServiceProvider);
    final next = switch (player.state.repeatMode) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    };
    return player.setRepeatMode(next);
  }

  /// Adds or removes the song from Favourites; returns whether it is a favourite now.
  Future<bool> toggleFavourite(int songId) async {
    final favourites = _ref.read(favouritesRepositoryProvider);
    if (await favourites.isFavourite(songId)) {
      await favourites.removeFavourite(songId);
      return false;
    }
    await favourites.addFavourite(songId);
    return true;
  }
}

final nowPlayingActionsProvider = Provider.autoDispose<NowPlayingActions>(NowPlayingActions.new);

/// A song in the More like this sheet with how close it sounds to the seed (cosine, 0–1).
typedef SimilarSongRow = ({Song song, double similarity});

/// The start of the "Play more like this" queue for [seedSongId] (the blend of the seed and the
/// last song, spec architecture › Pure logic), with each song's closeness to the seed.
///
/// A listed song whose file goes away leaves the open sheet, so "Play these next" never plays it.
final moreLikeThisProvider = FutureProvider.autoDispose.family<List<SimilarSongRow>, int>((
  ref,
  seedSongId,
) async {
  final db = ref.watch(databaseProvider);
  reloadOnTableUpdates(ref, db, [db.songs]);
  final picks = await ref.watch(_moreLikeThisPicksProvider(seedSongId).future);
  final rows = await ref.read(libraryRepositoryProvider).presentSongsByIds([
    for (final pick in picks) pick.songId,
  ]);
  final byId = {for (final song in rows) song.id: song};
  return [
    for (final (:songId, :similarity) in picks)
      if (byId[songId] case final song?) (song: song, similarity: similarity),
  ];
});

/// The songs picked for one sheet. The pick is partly random, so it is made once per sheet.
final _moreLikeThisPicksProvider = FutureProvider.autoDispose
    .family<List<({int songId, double similarity})>, int>((ref, seedSongId) async {
      final sound = ref.read(soundRepositoryProvider);
      final ids = await sound.moreLikeThisQueue(
        seedSongId,
        ref.read(tuningProvider).moreLikeThis.sheetSongCount,
      );
      if (ids.isEmpty) return const [];
      final EmbeddingMatrix matrix = await sound.embeddingMatrix();
      return [
        for (final id in ids)
          if (matrix.contains(id) && matrix.contains(seedSongId))
            (songId: id, similarity: matrix.similarity(seedSongId, id)),
      ];
    });
