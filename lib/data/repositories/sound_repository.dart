import 'dart:math';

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
/// [invalidate] is called (after a scan or an import changed the songs).
class SoundRepository {
  SoundRepository(this._db, this._clock, this._tuning, {Random? random})
      : _random = random ?? Random();

  final AppDatabase _db;
  final Clock _clock;
  final Tuning _tuning;

  /// Seeds each "more like this" queue, so tests can fix it.
  final Random _random;

  Future<EmbeddingMatrix>? _matrix;
  Future<List<SoundMix>>? _mixes;

  void invalidate() {
    _matrix = null;
    _mixes = null;
  }

  Future<EmbeddingMatrix> embeddingMatrix() => _matrix ??= _loadMatrix();

  Future<EmbeddingMatrix> _loadMatrix() async {
    final stored = await _db.analysisQueries.presentEmbeddings();
    return buildEmbeddingMatrixInBackground(
        {for (final e in stored) e.songId: e.bytes});
  }

  /// How many of [songIds] (every library song when null) have AI tags, for the Shuffle sheet's
  /// "Shuffle by similarity" row.
  Future<int> analysedSongCount(List<int>? songIds) async {
    final matrix = await embeddingMatrix();
    return songIds == null
        ? matrix.songCount
        : songIds.where(matrix.contains).length;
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
    final recent = await _db.playEventQueries
        .recentlyPlayedSongIds(
            _tuning.plays, _tuning.moreLikeThis.recentlyPlayedSongCount);
    final songs = await _db.songQueries.songsByIds(matrix.songIds);
    return buildMoreLikeThisQueueInBackground(
      matrix: matrix,
      seedSongId: seedSongId,
      length: length,
      groupingBySongId: {
        for (final s in songs)
          s.id: SongGrouping(artist: s.artist, album: s.album),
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
    final recent = await _db.playEventQueries
        .recentlyPlayedSongIds(_tuning.plays, _tuning.home.row1SearchDepth);
    if (recent.isEmpty) return null;
    final tagged =
        await _db.analysisQueries.presentSongIdsWithSoundTags(recent);
    return recent
        .where((id) => tagged.contains(id) && !excluding.contains(id))
        .firstOrNull;
  }

  /// All sound mixes, in k-means group order.
  Future<List<SoundMix>> soundMixes() => _mixes ??= _buildMixes();

  Future<List<SoundMix>> _buildMixes() async {
    final matrix = await embeddingMatrix();
    final infos = await _db.analysisQueries.presentMixInfo();
    return buildSoundMixesInBackground(
      matrix: matrix,
      infoBySongId: {for (final info in infos) info.songId: info},
      tuning: _tuning.mixes,
    );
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
    final lastPlayed = await _db.playEventQueries
        .lastPlayedSongIds(
            _tuning.plays, _tuning.mixes.recentSongsForCloseness);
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
