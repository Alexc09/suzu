import 'dart:async';
import 'dart:math';

import 'package:collection/collection.dart' show ListExtensions;
import 'package:flutter/foundation.dart' show listEquals;

import '../clock.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../logic/embedding_codec.dart';
import '../logic/hidden_mixes.dart';
import '../logic/home_mix_pick.dart';
import '../logic/more_like_this.dart';
import '../logic/similarity.dart';
import '../logic/sound_mixes.dart';

/// The sound-based features: "Play more like this", sound mixes and the
/// Home mix pick. Heavy work runs in background isolates.
///
/// The embedding matrix and the mixes are built once and kept until
/// [invalidate] is called (after a scan or an import changed the songs). A song that is deleted
/// from the phone leaves the matrix at the next request and comes back with Undo; the mixes stay
/// as they are, so that an open mix page keeps its mix (their pages leave missing songs out).
/// [releaseMemory] lets the matrix go (5 KB a song) until it is needed again.
class SoundRepository {
  SoundRepository(this._db, this._clock, this._tuning, {Random? random})
    : _random = random ?? Random();

  final AppDatabase _db;
  final Clock _clock;
  final Tuning _tuning;

  /// Seeds each "more like this" queue, so tests can fix it.
  final Random _random;

  final _matrix = _KeptLoad<EmbeddingMatrix>();
  final _mixes = _KeptLoad<_BuiltMixes>();

  void invalidate() {
    _matrix.forget();
    _mixes.forget();
  }

  /// Android is short of memory: the matrix, by far the largest thing kept here, is loaded again
  /// when it is next needed. The mixes stay: they are small and take long to build.
  void releaseMemory() => _matrix.release();

  /// The embeddings of exactly the present songs that have tags.
  Future<EmbeddingMatrix> embeddingMatrix() async {
    final presentIds = await _db.analysisQueries.presentAnalysedSongIds();
    return _matrix.get(
      () => _loadMatrix(presentIds),
      isCurrent: (matrix) => listEquals(matrix.songIds, presentIds),
    );
  }

  Future<EmbeddingMatrix> _loadMatrix(List<int> songIds) async => songIds.isEmpty
      ? EmbeddingMatrix.fromEmbeddings(const {})
      : await _db.computeWithDatabase(computation: _matrixJob(songIds), connect: AppDatabase.new);

  /// Runs in a background isolate, a few songs at a time: all rows at once take the memory of the
  /// matrix twice more. In a method of its own, so that the job takes only [songIds] along.
  static Future<EmbeddingMatrix> Function(AppDatabase) _matrixJob(List<int> songIds) => (db) async {
    final builder = EmbeddingMatrixBuilder(songIds.length);
    for (final ids in songIds.slices(_embeddingsPerRead)) {
      // A song that went away meanwhile is left out.
      for (final stored in await db.analysisQueries.presentEmbeddingsOf(ids)) {
        builder.add(stored.songId, decodeEmbedding(stored.bytes));
      }
    }
    return builder.build();
  };

  /// How many of [songIds] (every library song when null) have AI tags, for the Shuffle sheet's
  /// "Shuffle by similarity" row.
  Future<int> analysedSongCount(List<int>? songIds) async {
    final matrix = await embeddingMatrix();
    return songIds == null ? matrix.songCount : songIds.where(matrix.contains).length;
  }

  /// Songs most like [songId], best first. Empty when the song has no tags.
  Future<List<SimilarSong>> similarSongs(
    int songId,
    int limit, {
    Set<int> excluding = const {},
  }) async {
    final matrix = await embeddingMatrix();
    if (!matrix.contains(songId)) return const [];
    final similar = await mostSimilarSongsInBackground(matrix, songId, limit + excluding.length);
    return similar.where((s) => !excluding.contains(s.songId)).take(limit).toList();
  }

  /// A "Play more like this" queue after [seedSongId] (seed not included).
  /// Empty when the seed has no tags. The songs of [excluding] stay out of it; the songs played last
  /// come only when too few others are left.
  Future<List<int>> moreLikeThisQueue(
    int seedSongId,
    int length, {
    Set<int> excluding = const {},
  }) async {
    final matrix = await embeddingMatrix();
    if (!matrix.contains(seedSongId)) return const [];
    final recent = await _db.playEventQueries.recentlyPlayedSongIds(
      _tuning.plays,
      _tuning.moreLikeThis.recentlyPlayedSongCount,
    );
    final songs = await _db.songQueries.songsByIds(matrix.songIds);
    return buildMoreLikeThisQueueInBackground(
      matrix: matrix,
      seedSongId: seedSongId,
      length: length,
      groupingBySongId: {
        for (final s in songs) s.id: SongGrouping(artist: s.artist, album: s.album),
      },
      recentlyPlayedSongIds: recent,
      excludedSongIds: excluding,
      tuning: _tuning.moreLikeThis,
      randomSeed: _random.nextInt(1 << 31),
    );
  }

  /// Row 1's song ("More like what you played"): the most recently played
  /// present song that has sound tags, among the last
  /// `home.row1SearchDepth` different songs played. Null when none has
  /// tags. Home and the mix pages use this, so "On Home now" matches Home.
  Future<int?> newestPlayedSongWithSoundTags({Set<int> excluding = const {}}) async {
    final recent = await _db.playEventQueries.recentlyPlayedSongIds(
      _tuning.plays,
      _tuning.home.row1SearchDepth,
    );
    if (recent.isEmpty) return null;
    final tagged = await _db.analysisQueries.presentSongIdsWithSoundTags(recent);
    return recent.where((id) => tagged.contains(id) && !excluding.contains(id)).firstOrNull;
  }

  /// All sound mixes, in k-means group order.
  Future<List<SoundMix>> soundMixes() async {
    final matrix = await embeddingMatrix();
    final built = await _mixes.get(
      () => _buildMixes(matrix),
      // A song that came back after the mixes were built without it needs a mix too.
      isCurrent: (built) => built.songIds.containsAll(matrix.songIds),
    );
    return built.mixes;
  }

  Future<_BuiltMixes> _buildMixes(EmbeddingMatrix matrix) async {
    final infos = await _db.analysisQueries.presentMixInfo();
    final mixes = await buildSoundMixesInBackground(
      matrix: matrix,
      infoBySongId: {for (final info in infos) info.songId: info},
      tuning: _tuning.mixes,
    );
    return (mixes: mixes, songIds: matrix.songIds.toSet());
  }

  /// The mixes for Home's rows 2–3 and "See all mixes"; not those whose songs were all deleted.
  /// [shownYesterdayMixIndexes] and [row1SongId] come from the Home screen. Songs in
  /// [excludingPlayed] (long mixes) don't count as recent listening.
  Future<HomeMixPick> homeMixes({
    required Set<int> shownYesterdayMixIndexes,
    required int? row1SongId,
    List<String> hiddenMixCodes = const [],
    Set<int> excludingPlayed = const {},
  }) async {
    final missingIds = await _db.songQueries.missingSongIds();
    final mixes = await soundMixes();
    final matrix = await embeddingMatrix();
    final lastPlayed = await _db.playEventQueries.lastPlayedSongIds(
      _tuning.plays,
      _tuning.mixes.recentSongsForCloseness,
    );
    return pickHomeMixes(
      mixes: [
        for (final mix in mixes)
          if (!mix.songIds.every(missingIds.contains)) mix,
      ],
      matrix: matrix,
      lastPlayedSongIds: [
        for (final id in lastPlayed)
          if (!excludingPlayed.contains(id)) id,
      ],
      now: _clock(),
      shownYesterdayMixIndexes: shownYesterdayMixIndexes,
      row1SongId: row1SongId,
      tuning: _tuning.mixes,
      // Among all of them: a hidden mix without songs must not hide the one nearest to it.
      hiddenMixIndexes: matchHiddenMixes(mixes, hiddenMixCodes).keys,
    );
  }
}

/// How many songs' embeddings are read at once (about 1.3 MB).
const int _embeddingsPerRead = 250;

/// The sound mixes and the songs they were built from.
typedef _BuiltMixes = ({List<SoundMix> mixes, Set<int> songIds});

/// A load that is done once and kept. One that fails is forgotten, so the next request tries again.
class _KeptLoad<T extends Object> {
  Future<T>? _load;

  /// What [_load] gave; null while it runs.
  T? _result;

  /// The result after [release]: still there as long as somebody else uses it.
  WeakReference<T>? _released;

  void forget() {
    _load = null;
    _result = null;
    _released = null;
  }

  /// Lets go of the result; whoever uses it now shares it with the next request. A load that still
  /// runs is kept, or the next request would start a second one beside it.
  void release() {
    final result = _result;
    if (result == null) return;
    forget();
    _released = WeakReference(result);
  }

  /// The kept result, or [load]'s when there is none or [isCurrent] says it is out of date.
  Future<T> get(Future<T> Function() load, {required bool Function(T result) isCurrent}) async {
    _takeBackReleased();
    final kept = _load;
    if (kept != null) {
      final result = await kept;
      if (isCurrent(result)) return result;
      // Somebody else may have started a new load meanwhile.
      if (identical(_load, kept)) forget();
    }
    return _load ??= _start(load);
  }

  void _takeBackReleased() {
    final result = _released?.target;
    _released = null;
    if (result == null || _load != null) return;
    _load = Future.value(result);
    _result = result;
  }

  Future<T> _start(Future<T> Function() load) {
    final started = load();
    unawaited(
      started.then<void>(
        (result) {
          if (identical(_load, started)) _result = result;
        },
        // Whoever asked gets the error; here it is only forgotten.
        onError: (Object _) {
          if (identical(_load, started)) forget();
        },
      ),
    );
    return started;
  }
}
