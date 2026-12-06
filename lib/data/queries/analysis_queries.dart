import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';
import '../logic/labels.dart';
import '../logic/song_facts.dart';
import '../logic/sound_mixes.dart';

part 'analysis_queries.g.dart';

/// Embedding of one present song, still as stored bytes.
class StoredEmbedding {
  const StoredEmbedding(this.songId, this.bytes);
  final int songId;
  final Uint8List bytes;
}

@DriftAccessor(tables: [SongAnalysis, Songs])
class AnalysisQueries extends DatabaseAccessor<AppDatabase>
    with _$AnalysisQueriesMixin {
  AnalysisQueries(super.attachedDatabase);

  /// Inserts or replaces analysis rows in one batch.
  Future<void> upsertAll(List<SongAnalysisCompanion> rows) {
    return batch((b) {
      for (final row in rows) {
        b.insert(songAnalysis, row, mode: InsertMode.insertOrReplace);
      }
    });
  }

  /// Updates only the given columns of existing rows, in one batch (fill-ins of language, BPM/key
  /// and loudness).
  Future<void> updateAll(Map<int, SongAnalysisCompanion> changesBySongId) {
    return batch((b) {
      for (final MapEntry(key: songId, value: changes)
          in changesBySongId.entries) {
        b.update(songAnalysis, changes, where: (a) => a.songId.equals(songId));
      }
    });
  }

  // A part saved with a version but no value is asked for again too: app builds before
  // 2026-12-06 saved a failed fill-in (one that ran out of memory, say) that way. The job tries a
  // failed part once per app build, so asking again never loops.

  /// MediaStore ids of present songs the phone tagged as sung whose language was not worked out
  /// by detector [version] or newer, or came out empty: the language fill-ins.
  Future<List<int>> presentPhoneSungMediaStoreIdsNeedingLanguage(int version) =>
      _presentPhoneMediaStoreIds(
        songAnalysis.hasVocals.equals(true) &
            (songAnalysis.languageVersion.isSmallerThanValue(version) |
                songAnalysis.languageCode.isNull()),
      );

  /// MediaStore ids of present songs tagged on the phone whose BPM and key were not worked out by
  /// detector [version] or newer, or came out empty: the BPM/key fill-ins.
  Future<List<int>> presentPhoneMediaStoreIdsNeedingTempoKey(int version) =>
      _presentPhoneMediaStoreIds(
        songAnalysis.tempoKeyVersion.isSmallerThanValue(version) |
            songAnalysis.bpm.isNull(),
      );

  /// MediaStore ids of present songs with tags from either source (phone or imported) whose
  /// loudness was not measured by meter [version] or newer, or came out empty: the loudness
  /// fill-ins.
  Future<List<int>> presentMediaStoreIdsNeedingLoudness(int version) =>
      _presentMediaStoreIds(
        songAnalysis.loudnessVersion.isSmallerThanValue(version) |
            songAnalysis.loudnessLufs.isNull(),
      );

  /// Instrumental songs tagged on the phone have no language to work out: marks them as done by
  /// language detector [version] without running it.
  Future<void> markPhoneInstrumentalsLanguageDone(int version) {
    return (update(songAnalysis)..where(
          (a) =>
              a.source.equalsValue(AnalysisSource.phone) &
              a.hasVocals.equals(false) &
              a.languageVersion.isSmallerThanValue(version),
        ))
        .write(SongAnalysisCompanion(languageVersion: Value(version)));
  }

  /// Present songs tagged on the phone, for Settings' "Re-analyse library". Imported tags are
  /// left out: a new phone analysis never replaces them (PhoneAnalysisWriter).
  Future<List<int>> presentPhoneAnalysedMediaStoreIds() =>
      _presentPhoneMediaStoreIds(const Constant(true));

  /// Songs with at least one tag fix of their own (style, language, sound or instrument), for
  /// the Re-analyse sheet's "Your fixes are kept".
  Future<int> songsWithTagFixesCount() async {
    final row = await customSelect(
      'SELECT COUNT(*) AS c FROM ('
      'SELECT song_id FROM label_fixes WHERE song_id IS NOT NULL '
      'UNION SELECT song_id FROM tag_family_fixes WHERE song_id IS NOT NULL)',
      readsFrom: {attachedDatabase.labelFixes, attachedDatabase.tagFamilyFixes},
    ).getSingle();
    return row.read<int>('c');
  }

  Future<List<int>> _presentPhoneMediaStoreIds(Expression<bool> filter) =>
      _presentMediaStoreIds(
        songAnalysis.source.equalsValue(AnalysisSource.phone) & filter,
      );

  Future<List<int>> _presentMediaStoreIds(Expression<bool> filter) async {
    final query =
        selectOnly(songAnalysis).join([
            innerJoin(
              songs,
              songs.id.equalsExp(songAnalysis.songId),
              useColumns: false,
            ),
          ])
          ..addColumns([songs.mediaStoreId])
          ..where(songs.isMissing.equals(false) & filter)
          ..orderBy([OrderingTerm.asc(songs.id)]);
    return [for (final row in await query.get()) row.read(songs.mediaStoreId)!];
  }

  Future<Set<int>> songIdsWithSource(AnalysisSource source) async {
    final query = selectOnly(songAnalysis)
      ..addColumns([songAnalysis.songId])
      ..where(songAnalysis.source.equalsValue(source));
    return {
      for (final row in await query.get()) row.read(songAnalysis.songId)!,
    };
  }

  /// MediaStore ids of present songs without any analysis row, in song id order: the songs the
  /// phone still has to analyse.
  Future<List<int>> presentMediaStoreIdsWithoutAnalysis() async {
    final query =
        selectOnly(songs).join([
            leftOuterJoin(
              songAnalysis,
              songAnalysis.songId.equalsExp(songs.id),
              useColumns: false,
            ),
          ])
          ..addColumns([songs.mediaStoreId])
          ..where(songs.isMissing.equals(false) & songAnalysis.songId.isNull())
          ..orderBy([OrderingTerm.asc(songs.id)]);
    return [for (final row in await query.get()) row.read(songs.mediaStoreId)!];
  }

  /// Present songs with these MediaStore ids, by MediaStore id, with the source of their
  /// analysis row (null when they have none).
  Future<Map<int, ({int songId, AnalysisSource? source})>>
  presentSongsByMediaStoreIds(Iterable<int> mediaStoreIds) async {
    final query =
        selectOnly(songs).join([
            leftOuterJoin(
              songAnalysis,
              songAnalysis.songId.equalsExp(songs.id),
              useColumns: false,
            ),
          ])
          ..addColumns([songs.id, songs.mediaStoreId, songAnalysis.source])
          ..where(
            songs.isMissing.equals(false) &
                songs.mediaStoreId.isIn(mediaStoreIds),
          );
    return {
      for (final row in await query.get())
        row.read(songs.mediaStoreId)!: (
          songId: row.read(songs.id)!,
          source: row.readWithConverter(songAnalysis.source),
        ),
    };
  }

  /// Present songs with an analysis row (any source).
  Future<int> presentAnalysedSongCount() async {
    final count = songAnalysis.songId.count();
    final query = _presentOnly([count])..orderBy([]);
    return (await query.getSingle()).read(count) ?? 0;
  }

  Future<SongAnalysisRow?> analysisFor(int songId) => (select(
    songAnalysis,
  )..where((a) => a.songId.equals(songId))).getSingleOrNull();

  Future<int> analysedSongCount() async {
    final count = songAnalysis.songId.count();
    final query = selectOnly(songAnalysis)..addColumns([count]);
    return (await query.getSingle()).read(count) ?? 0;
  }

  JoinedSelectStatement<HasResultSet, dynamic> _presentOnly(
    List<Expression<Object>> columns,
  ) {
    return selectOnly(songAnalysis).join([
        innerJoin(
          songs,
          songs.id.equalsExp(songAnalysis.songId),
          useColumns: false,
        ),
      ])
      ..addColumns(columns)
      ..where(songs.isMissing.equals(false))
      ..orderBy([OrderingTerm.asc(songAnalysis.songId)]);
  }

  /// Embeddings of all present analysed songs, by song id.
  Future<List<StoredEmbedding>> presentEmbeddings() async {
    final rows = await _presentOnly([
      songAnalysis.songId,
      songAnalysis.embedding,
    ]).get();
    return [
      for (final row in rows)
        StoredEmbedding(
          row.read(songAnalysis.songId)!,
          row.read(songAnalysis.embedding)!,
        ),
    ];
  }

  /// Label columns of all present analysed songs.
  Future<List<SongLabelGuesses>> presentLabelGuesses() async {
    final a = songAnalysis;
    final rows = await _presentOnly([
      a.songId, a.style1, a.style1Score, a.style2, a.style2Score, a.style3, //
      a.style3Score, a.hasVocals, a.languageCode, a.languageProbability, //
      ..._soundInstrumentColumns,
    ]).get();
    return [
      for (final row in rows)
        _labelGuesses(
          row.read(a.songId)!,
          [
            (row.read(a.style1), row.read(a.style1Score)),
            (row.read(a.style2), row.read(a.style2Score)),
            (row.read(a.style3), row.read(a.style3Score)),
          ],
          hasVocals: row.read(a.hasVocals)!,
          languageCode: row.read(a.languageCode),
          languageProbability: row.read(a.languageProbability),
          soundInstrument: _soundInstrumentOf(row),
        ),
    ];
  }

  List<Expression<Object>> get _soundInstrumentColumns => [
    songAnalysis.soundParty,
    songAnalysis.soundAcoustic,
    songAnalysis.soundElectronic,
    songAnalysis.instrumentScoresJson,
  ];

  SoundInstrumentScores _soundInstrumentOf(TypedResult row) =>
      SoundInstrumentScores(
        party: row.read(songAnalysis.soundParty),
        acoustic: row.read(songAnalysis.soundAcoustic),
        electronic: row.read(songAnalysis.soundElectronic),
        instrumentScoresJson: row.read(songAnalysis.instrumentScoresJson),
      );

  /// Label, mood and tempo columns of present analysed songs (all of them,
  /// or only [songIds]), in one query. No embeddings.
  Future<List<SongTagGuesses>> presentTagGuesses({
    Iterable<int>? songIds,
  }) async {
    final a = songAnalysis;
    final query = _presentOnly([
      a.songId, a.style1, a.style1Score, a.style2, a.style2Score, a.style3, //
      a.style3Score, a.hasVocals, a.languageCode, a.languageProbability, //
      a.bpm, a.danceability, a.moodHappy, a.moodSad, a.moodRelaxed, //
      a.moodAggressive, a.musicalKey, ..._soundInstrumentColumns,
    ]);
    if (songIds != null) query.where(a.songId.isIn(songIds));
    return [
      for (final row in await query.get())
        SongTagGuesses(
          labels: _labelGuesses(
            row.read(a.songId)!,
            [
              (row.read(a.style1), row.read(a.style1Score)),
              (row.read(a.style2), row.read(a.style2Score)),
              (row.read(a.style3), row.read(a.style3Score)),
            ],
            hasVocals: row.read(a.hasVocals)!,
            languageCode: row.read(a.languageCode),
            languageProbability: row.read(a.languageProbability),
            soundInstrument: _soundInstrumentOf(row),
          ),
          bpm: row.read(a.bpm),
          danceability: row.read(a.danceability)!,
          moodHappy: row.read(a.moodHappy)!,
          moodSad: row.read(a.moodSad)!,
          moodRelaxed: row.read(a.moodRelaxed)!,
          moodAggressive: row.read(a.moodAggressive)!,
          musicalKey: row.read(a.musicalKey),
        ),
    ];
  }

  /// Which of [songIds] are present and have sound tags (an embedding).
  Future<Set<int>> presentSongIdsWithSoundTags(Iterable<int> songIds) async {
    final rows = await (_presentOnly([
      songAnalysis.songId,
    ])..where(songAnalysis.songId.isIn(songIds))).get();
    return {for (final row in rows) row.read(songAnalysis.songId)!};
  }

  SongLabelGuesses _labelGuesses(
    int songId,
    List<(String?, double?)> guesses, {
    required bool hasVocals,
    required String? languageCode,
    required double? languageProbability,
    required SoundInstrumentScores soundInstrument,
  }) {
    final present = [
      for (final (label, score) in guesses)
        if (label != null && score != null) (label, score),
    ];
    return SongLabelGuesses(
      songId: songId,
      styles: [for (final g in present) g.$1],
      styleScores: [for (final g in present) g.$2],
      hasVocals: hasVocals,
      languageCode: languageCode,
      languageProbability: languageProbability,
      soundInstrument: soundInstrument,
    );
  }

  /// Mood and file columns of all present analysed songs.
  Future<List<MixSongInfo>> presentMixInfo() async {
    final a = songAnalysis;
    final rows = await _presentOnly([
      a.songId, songs.fileName, songs.durationMs, a.danceability, //
      a.moodHappy, a.moodRelaxed, a.moodAggressive,
    ]).get();
    return [
      for (final row in rows)
        MixSongInfo(
          songId: row.read(a.songId)!,
          fileName: row.read(songs.fileName)!,
          durationMs: row.read(songs.durationMs)!,
          danceability: row.read(a.danceability)!,
          moodHappy: row.read(a.moodHappy)!,
          moodRelaxed: row.read(a.moodRelaxed)!,
          moodAggressive: row.read(a.moodAggressive)!,
        ),
    ];
  }
}

/// The Sound and Instrument scores of one stored analysis row.
SoundInstrumentScores soundInstrumentScoresOf(SongAnalysisRow row) =>
    SoundInstrumentScores(
      party: row.soundParty,
      acoustic: row.soundAcoustic,
      electronic: row.soundElectronic,
      instrumentScoresJson: row.instrumentScoresJson,
    );
