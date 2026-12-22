import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals;

import '../clock.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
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

  /// The embeddings of exactly the present songs that have tags.
  Future<EmbeddingMatrix> embeddingMatrix() async {
    final presentIds = await _db.analysisQueries.presentAnalysedSongIds();
    return _matrix.get(_loadMatrix, isCurrent: (matrix) => listEquals(matrix.songIds, presentIds));
  }

  Future<EmbeddingMatrix> _loadMatrix() async {
    final stored = await _db.analysisQueries.presentEmbeddings();
    return buildEmbeddingMatrixInBackground({for (final e in stored) e.songId: e.bytes});
  }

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
  /// Empty when the seed has no tags.
  Future<List<int>> moreLikeThisQueue(int seedSongId, int length) async {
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
      recentlyPlayedSongIds: recent.toSet(),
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

  /// The mixes for Home's rows 2–3 and "See all mixes".
  /// [shownYesterdayMixIndexes] and [row1SongId] come from the Home screen. Songs in
  /// [excludingPlayed] (long mixes) don't count as recent listening.
  Future<HomeMixPick> homeMixes({
    required Set<int> shownYesterdayMixIndexes,
    required int? row1SongId,
    List<String> hiddenMixCodes = const [],
    Set<int> excludingPlayed = const {},
  }) async {
    final mixes = await soundMixes();
    final matrix = await embeddingMatrix();
    final lastPlayed = await _db.playEventQueries.lastPlayedSongIds(
      _tuning.plays,
      _tuning.mixes.recentSongsForCloseness,
    );
    return pickHomeMixes(
      mixes: mixes,
      matrix: matrix,
      lastPlayedSongIds: [
        for (final id in lastPlayed)
          if (!excludingPlayed.contains(id)) id,
      ],
      now: _clock(),
      shownYesterdayMixIndexes: shownYesterdayMixIndexes,
      row1SongId: row1SongId,
      tuning: _tuning.mixes,
      hiddenMixIndexes: matchHiddenMixes(mixes, hiddenMixCodes).keys,
    );
  }
}

/// The sound mixes and the songs they were built from.
typedef _BuiltMixes = ({List<SoundMix> mixes, Set<int> songIds});

/// A load that is done once and kept. One that fails is forgotten, so the next request tries again.
class _KeptLoad<T> {
  Future<T>? _load;

  void forget() => _load = null;

  /// The kept result, or [load]'s when there is none or [isCurrent] says it is out of date.
  Future<T> get(Future<T> Function() load, {required bool Function(T result) isCurrent}) async {
    final kept = _load;
    if (kept != null) {
      final result = await kept;
      if (isCurrent(result)) return result;
      // Somebody else may have started a new load meanwhile.
      if (identical(_load, kept)) _load = null;
    }
    return _load ??= _start(load);
  }

  Future<T> _start(Future<T> Function() load) {
    final started = load();
    unawaited(
      started.then<void>(
        (_) {},
        // Whoever asked gets the error; here it is only forgotten.
        onError: (Object _) {
          if (identical(_load, started)) _load = null;
        },
      ),
    );
    return started;
  }
}
