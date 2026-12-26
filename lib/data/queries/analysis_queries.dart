import 'package:drift/drift.dart';

import '../config/tuning.dart';
import '../database/app_database.dart';
import '../database/tables.dart';
import '../logic/labels.dart';
import '../logic/long_mix.dart';
import '../logic/song_facts.dart';
import '../logic/sound_mixes.dart';
import 'raw_column.dart';

part 'analysis_queries.g.dart';

/// Embedding of one present song, still as stored bytes.
class StoredEmbedding {
  const StoredEmbedding(this.songId, this.bytes);
  final int songId;
  final Uint8List bytes;
}

/// The analysis of a song that was trimmed: BPM/key and loudness are to be measured again from the
/// cut file. The old loudness goes at once: with the analysis off nothing would ever correct it.
const trimmedSongAnalysis = SongAnalysisCompanion(
  tempoKeyVersion: Value(0),
  loudnessVersion: Value(0),
  loudnessLufs: Value(null),
);

@DriftAccessor(tables: [SongAnalysis, Songs])
class AnalysisQueries extends DatabaseAccessor<AppDatabase> with _$AnalysisQueriesMixin {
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
      for (final MapEntry(key: songId, value: changes) in changesBySongId.entries) {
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
  /// detector [version] or newer, or both came out empty: the BPM/key fill-ins.
  Future<List<int>> presentPhoneMediaStoreIdsNeedingTempoKey(int version) =>
      _presentPhoneMediaStoreIds(
        songAnalysis.tempoKeyVersion.isSmallerThanValue(version) |
            (songAnalysis.bpm.isNull() & songAnalysis.musicalKey.isNull()),
      );

  /// MediaStore ids of present songs with tags from either source (phone or imported) whose
  /// loudness was not measured by meter [version] or newer, or came out empty: the loudness
  /// fill-ins.
  Future<List<int>> presentMediaStoreIdsNeedingLoudness(int version) => _presentMediaStoreIds(
    songAnalysis.loudnessVersion.isSmallerThanValue(version) | songAnalysis.loudnessLufs.isNull(),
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

  /// MediaStore ids of the present songs for Settings' "Re-analyse library": those without tags
  /// first, then those tagged on the phone. Songs with imported tags are left out: a new phone
  /// analysis never replaces them (PhoneAnalysisWriter).
  Future<List<int>> presentMediaStoreIdsToReanalyse() async {
    final hasNoTags = songAnalysis.songId.isNull();
    final query =
        selectOnly(songs).join([
            leftOuterJoin(songAnalysis, songAnalysis.songId.equalsExp(songs.id), useColumns: false),
          ])
          ..addColumns([songs.mediaStoreId])
          ..where(
            songs.isMissing.equals(false) &
                (hasNoTags | songAnalysis.source.equalsValue(AnalysisSource.phone)),
          )
          ..orderBy([OrderingTerm.desc(hasNoTags), OrderingTerm.asc(songs.id)]);
    return [for (final row in await query.get()) row.read(songs.mediaStoreId)!];
  }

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
      _presentMediaStoreIds(songAnalysis.source.equalsValue(AnalysisSource.phone) & filter);

  /// Every present song's BPM by MediaStore id: the user's own where there is one, else the
  /// analysis'. Songs without one are left out, and so are long mixes ([tempoInUse]).
  Future<Map<int, double>> presentBpmByMediaStoreId(LongMixTuning longMixes) async {
    final labelFixes = attachedDatabase.labelFixes;
    final query =
        selectOnly(songs).join([
            leftOuterJoin(songAnalysis, songAnalysis.songId.equalsExp(songs.id), useColumns: false),
          ])
          ..addColumns([
            songs.id, songs.mediaStoreId, songs.durationMs, songs.title, songs.fileName, //
            songAnalysis.bpm,
          ])
          ..where(songs.isMissing.equals(false));
    final fixes =
        await (select(labelFixes)
              ..where((f) => f.field.isInValues([LabelField.bpm, LabelField.longFile]))
              ..orderBy([(f) => OrderingTerm.asc(f.id)]))
            .get();
    final fixesBySong = <int, List<UserLabelFix>>{};
    for (final LabelFix(:songId, :field, :action, :value) in fixes) {
      if (songId == null) continue;
      (fixesBySong[songId] ??= []).add(
        UserLabelFix(songId: songId, field: field, action: action, value: value),
      );
    }
    final id = rawReader(songs.id);
    final mediaStoreId = rawReader(songs.mediaStoreId);
    final durationMs = rawReader(songs.durationMs);
    final title = rawReader(songs.title);
    final fileName = rawReader(songs.fileName);
    final analysedBpm = rawReader(songAnalysis.bpm);
    final tempos = <int, double>{};
    for (final row in await query.get()) {
      final songFixes = fixesBySong[id(row)!] ?? const <UserLabelFix>[];
      final longFile = LongFileState(
        guess: longFileGuess(
          durationMs: durationMs(row)!,
          title: title(row)!,
          fileName: fileName(row)!,
          tuning: longMixes,
        ),
        userSaysMix: userSaysMix(songFixes),
      );
      final bpm = tempoInUse(analysedBpm(row), songFixes, isMix: longFile.isMix);
      if (bpm != null && bpm > 0) tempos[mediaStoreId(row)!] = bpm;
    }
    return tempos;
  }

  /// Every present song's measured loudness (LUFS) by MediaStore id, for the player's levelling.
  /// Songs without one are left out.
  Future<Map<int, double>> presentLoudnessByMediaStoreId() async {
    final query =
        selectOnly(songs).join([
            innerJoin(songAnalysis, songAnalysis.songId.equalsExp(songs.id), useColumns: false),
          ])
          ..addColumns([songs.mediaStoreId, songAnalysis.loudnessLufs])
          ..where(songs.isMissing.equals(false) & songAnalysis.loudnessLufs.isNotNull());
    final mediaStoreId = rawReader(songs.mediaStoreId);
    final loudness = rawReader(songAnalysis.loudnessLufs);
    return {for (final row in await query.get()) mediaStoreId(row)!: loudness(row)!};
  }

  Future<List<int>> _presentMediaStoreIds(Expression<bool> filter) async {
    final query =
        selectOnly(
            songAnalysis,
          ).join([innerJoin(songs, songs.id.equalsExp(songAnalysis.songId), useColumns: false)])
          ..addColumns([songs.mediaStoreId])
          ..where(songs.isMissing.equals(false) & filter)
          ..orderBy([OrderingTerm.asc(songs.id)]);
    return [for (final row in await query.get()) row.read(songs.mediaStoreId)!];
  }

  Future<Set<int>> songIdsWithSource(AnalysisSource source) async {
    final query = selectOnly(songAnalysis)
      ..addColumns([songAnalysis.songId])
      ..where(songAnalysis.source.equalsValue(source));
    return {for (final row in await query.get()) row.read(songAnalysis.songId)!};
  }

  /// MediaStore ids of present songs without any analysis row, in song id order: the songs the
  /// phone still has to analyse.
  Future<List<int>> presentMediaStoreIdsWithoutAnalysis() async {
    final query =
        selectOnly(songs).join([
            leftOuterJoin(songAnalysis, songAnalysis.songId.equalsExp(songs.id), useColumns: false),
          ])
          ..addColumns([songs.mediaStoreId])
          ..where(songs.isMissing.equals(false) & songAnalysis.songId.isNull())
          ..orderBy([OrderingTerm.asc(songs.id)]);
    return [for (final row in await query.get()) row.read(songs.mediaStoreId)!];
  }

  /// MediaStore ids of songs that left the library: deleted, or in a folder that is unticked now.
  /// Android may give such an id to another song later: an id that a present song has is left out.
  Future<List<int>> missingMediaStoreIds() async {
    final present = alias(songs, 'present');
    final presentIds = selectOnly(present)
      ..addColumns([present.mediaStoreId])
      ..where(present.isMissing.equals(false));
    final query = selectOnly(songs)
      ..addColumns([songs.mediaStoreId])
      ..where(songs.isMissing.equals(true) & songs.mediaStoreId.isNotInQuery(presentIds));
    return [for (final row in await query.get()) row.read(songs.mediaStoreId)!];
  }

  /// MediaStore ids of present songs that are analysed but have no length: a new full analysis
  /// measures it.
  Future<List<int>> presentAnalysedMediaStoreIdsWithoutLength() =>
      _presentMediaStoreIds(songs.durationMs.equals(0));

  /// Present songs with these MediaStore ids, by MediaStore id, with the source of their
  /// analysis row (null when they have none) and whether their length is known.
  Future<Map<int, ({int songId, AnalysisSource? source, bool hasLength})>>
  presentSongsByMediaStoreIds(Iterable<int> mediaStoreIds) async {
    final query =
        selectOnly(songs).join([
            leftOuterJoin(songAnalysis, songAnalysis.songId.equalsExp(songs.id), useColumns: false),
          ])
          ..addColumns([songs.id, songs.mediaStoreId, songs.durationMs, songAnalysis.source])
          ..where(songs.isMissing.equals(false) & songs.mediaStoreId.isIn(mediaStoreIds));
    return {
      for (final row in await query.get())
        row.read(songs.mediaStoreId)!: (
          songId: row.read(songs.id)!,
          source: row.readWithConverter(songAnalysis.source),
          hasLength: row.read(songs.durationMs)! > 0,
        ),
    };
  }

  /// Present songs with an analysis row (any source).
  Future<int> presentAnalysedSongCount() async {
    final count = songAnalysis.songId.count();
    final query = _presentOnly([count])..orderBy([]);
    return (await query.getSingle()).read(count) ?? 0;
  }

  Future<SongAnalysisRow?> analysisFor(int songId) =>
      (select(songAnalysis)..where((a) => a.songId.equals(songId))).getSingleOrNull();

  Future<int> analysedSongCount() async {
    final count = songAnalysis.songId.count();
    final query = selectOnly(songAnalysis)..addColumns([count]);
    return (await query.getSingle()).read(count) ?? 0;
  }

  JoinedSelectStatement<HasResultSet, dynamic> _presentOnly(List<Expression<Object>> columns) {
    return selectOnly(
        songAnalysis,
      ).join([innerJoin(songs, songs.id.equalsExp(songAnalysis.songId), useColumns: false)])
      ..addColumns(columns)
      ..where(songs.isMissing.equals(false))
      ..orderBy([OrderingTerm.asc(songAnalysis.songId)]);
  }

  /// The embeddings of those of [songIds] that are present and analysed, by song id.
  Future<List<StoredEmbedding>> presentEmbeddingsOf(Iterable<int> songIds) async {
    final rows = await (_presentOnly([
      songAnalysis.songId,
      songAnalysis.embedding,
    ])..where(songAnalysis.songId.isIn(songIds))).get();
    return [
      for (final row in rows)
        StoredEmbedding(row.read(songAnalysis.songId)!, row.read(songAnalysis.embedding)!),
    ];
  }

  /// Label columns of all present analysed songs.
  Future<List<SongLabelGuesses>> presentLabelGuesses() async {
    final a = songAnalysis;
    final rows = await _presentOnly([
      a.songId, a.style1, a.style1Score, a.style2, a.style2Score, a.style3, //
      a.style3Score, a.hasVocals, a.languageCode, a.languageProbability, //
      ..._moodInstrumentColumns,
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
          scores: _moodInstrumentOf(row),
        ),
    ];
  }

  List<Expression<Object>> get _moodInstrumentColumns => [
    songAnalysis.moodRelaxed,
    songAnalysis.moodHappy,
    songAnalysis.moodSad,
    songAnalysis.moodAggressive,
    songAnalysis.soundParty,
    songAnalysis.soundAcoustic,
    songAnalysis.instrumentScoresJson,
  ];

  MoodInstrumentScores _moodInstrumentOf(TypedResult row) => MoodInstrumentScores(
    relaxed: row.read(songAnalysis.moodRelaxed),
    happy: row.read(songAnalysis.moodHappy),
    sad: row.read(songAnalysis.moodSad),
    aggressive: row.read(songAnalysis.moodAggressive),
    party: row.read(songAnalysis.soundParty),
    acoustic: row.read(songAnalysis.soundAcoustic),
    instrumentScoresJson: row.read(songAnalysis.instrumentScoresJson),
  );

  /// Label, mood and tempo columns of present analysed songs (all of them,
  /// or only [songIds]), in one query. No embeddings.
  Future<List<SongTagGuesses>> presentTagGuesses({Iterable<int>? songIds}) async {
    final a = songAnalysis;
    final query = _presentOnly([
      a.songId, a.style1, a.style1Score, a.style2, a.style2Score, a.style3, //
      a.style3Score, a.hasVocals, a.languageCode, a.languageProbability, //
      a.bpm, a.danceability, a.musicalKey, //
      songs.durationMs, songs.title, songs.fileName, //
      ..._moodInstrumentColumns,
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
            scores: _moodInstrumentOf(row),
          ),
          bpm: row.read(a.bpm),
          danceability: row.read(a.danceability)!,
          musicalKey: row.read(a.musicalKey),
          durationMs: row.read(songs.durationMs)!,
          title: row.read(songs.title)!,
          fileName: row.read(songs.fileName)!,
        ),
    ];
  }

  /// Every present song with an analysis row, by id: the songs of the sound data.
  Future<List<int>> presentAnalysedSongIds() async => [
    for (final row in await _presentOnly([songAnalysis.songId]).get())
      row.read(songAnalysis.songId)!,
  ];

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
    required MoodInstrumentScores scores,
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
      scores: scores,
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

/// The mood and instrument scores of one stored analysis row.
MoodInstrumentScores moodInstrumentScoresOf(SongAnalysisRow row) => MoodInstrumentScores(
  relaxed: row.moodRelaxed,
  happy: row.moodHappy,
  sad: row.moodSad,
  aggressive: row.moodAggressive,
  party: row.soundParty,
  acoustic: row.soundAcoustic,
  instrumentScoresJson: row.instrumentScoresJson,
);
