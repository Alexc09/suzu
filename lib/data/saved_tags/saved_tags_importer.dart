import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart';

import '../clock.dart';
import '../database/app_database.dart';
import '../logic/mood_instrument_tags.dart';
import 'saved_tags_format.dart';
import 'saved_tags_matcher.dart';

/// What an import did, for the screen that reports it.
class SavedTagsImportReport {
  const SavedTagsImportReport({
    required this.entryCount,
    required this.matchedSongCount,
    required this.unmatchedEntryCount,
    required this.ambiguousEntryCount,
    required this.invalidEntryCount,
    required this.keptPhoneTagsCount,
    required this.unmatchedExamples,
    required this.invalidReasons,
    this.matchedMediaStoreIds = const [],
  });

  /// Song entries in the file.
  final int entryCount;

  /// Songs that got tags from the file.
  final int matchedSongCount;

  /// The MediaStore ids of those songs, for the analysis job.
  final List<int> matchedMediaStoreIds;

  /// Entries that fit no song on the phone.
  final int unmatchedEntryCount;

  /// Entries that fit several songs equally well (not used).
  final int ambiguousEntryCount;

  /// Entries skipped because they were malformed.
  final int invalidEntryCount;

  /// Matched songs that kept their newer on-phone tags.
  final int keptPhoneTagsCount;

  /// A few unmatched entries as `folder/file name`, to help find the cause.
  final List<String> unmatchedExamples;

  /// A few reasons for skipped entries.
  final List<String> invalidReasons;
}

/// How many unmatched entries and bad-entry reasons the report lists.
const int _reportExampleCount = 5;

/// Imports a saved-tags file (milestone 1): songs are matched by folder and
/// file name, and their analysis rows written with `source = imported`.
/// Parsing and matching run in a background isolate.
///
/// Songs already tagged on the phone keep those tags, and the user's label
/// fixes live in their own table, so an import never overwrites either.
class SavedTagsImporter {
  SavedTagsImporter(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  /// Reads and imports the file at [filePath] (read in the background).
  Future<SavedTagsImportReport> importFile(String filePath) async {
    final songs = await _songLocations();
    final plan = await _planFileInBackground(filePath, songs);
    return _write(plan);
  }

  Future<SavedTagsImportReport> importJsonText(String jsonText) async {
    final songs = await _songLocations();
    final plan = await _planTextInBackground(jsonText, songs);
    return _write(plan);
  }

  Future<List<SongLocation>> _songLocations() async => [
    for (final key in await _db.songQueries.presentSongFileKeys())
      SongLocation(songId: key.songId, relativePath: key.relativePath, fileName: key.fileName),
  ];

  Future<SavedTagsImportReport> _write(_ImportPlan plan) async {
    final phoneTagged = await _db.analysisQueries.songIdsWithSource(AnalysisSource.phone);
    final now = _clock();
    final rows = [
      for (final MapEntry(key: songId, value: tags) in plan.tagsBySongId.entries)
        if (!phoneTagged.contains(songId)) _analysisRow(songId, tags, now),
    ];
    final matched = await _db.songQueries.songsByIds([for (final row in rows) row.songId.value]);
    // Last, so that an error before it means that nothing was changed.
    await _db.analysisQueries.upsertAll(rows);
    return SavedTagsImportReport(
      entryCount: plan.entryCount,
      matchedSongCount: rows.length,
      matchedMediaStoreIds: [for (final song in matched) song.mediaStoreId],
      unmatchedEntryCount: plan.unmatchedEntryCount,
      ambiguousEntryCount: plan.ambiguousEntryCount,
      invalidEntryCount: plan.invalidReasons.length,
      keptPhoneTagsCount: plan.tagsBySongId.length - rows.length,
      unmatchedExamples: plan.unmatchedExamples,
      invalidReasons: plan.invalidReasons.take(_reportExampleCount).toList(),
    );
  }
}

class _ImportPlan {
  const _ImportPlan({
    required this.entryCount,
    required this.tagsBySongId,
    required this.unmatchedEntryCount,
    required this.ambiguousEntryCount,
    required this.unmatchedExamples,
    required this.invalidReasons,
  });

  final int entryCount;
  final Map<int, SavedSongTags> tagsBySongId;
  final int unmatchedEntryCount;
  final int ambiguousEntryCount;
  final List<String> unmatchedExamples;
  final List<String> invalidReasons;
}

// Top-level so the isolate closures capture only their arguments, never the
// importer (which holds the database and cannot be sent).
Future<_ImportPlan> _planFileInBackground(String filePath, List<SongLocation> songs) =>
    Isolate.run(() => _planImport(File(filePath).readAsStringSync(), songs));

Future<_ImportPlan> _planTextInBackground(String jsonText, List<SongLocation> songs) =>
    Isolate.run(() => _planImport(jsonText, songs));

/// Parses and matches; runs inside the background isolate.
_ImportPlan _planImport(String jsonText, List<SongLocation> songs) {
  final parsed = parseSavedTags(jsonText);
  final match = matchSavedTags([
    for (final tags in parsed.songs)
      TaggedLocation(relativePath: tags.relativePath, fileName: tags.fileName),
  ], songs);
  return _ImportPlan(
    entryCount: parsed.songs.length + parsed.invalidSongReasons.length,
    tagsBySongId: {
      for (final MapEntry(key: songId, value: entryIndex) in match.entryIndexBySongId.entries)
        songId: parsed.songs[entryIndex],
    },
    unmatchedEntryCount: match.unmatchedEntryIndexes.length,
    ambiguousEntryCount: match.ambiguousEntryIndexes.length,
    unmatchedExamples: [
      for (final i in match.unmatchedEntryIndexes.take(_reportExampleCount))
        '${parsed.songs[i].relativePath}${parsed.songs[i].fileName}',
    ],
    invalidReasons: parsed.invalidSongReasons,
  );
}

SongAnalysisCompanion _analysisRow(int songId, SavedSongTags tags, DateTime now) {
  StyleGuess? style(int i) => i < tags.styles.length ? tags.styles[i] : null;
  return SongAnalysisCompanion.insert(
    songId: Value(songId),
    source: AnalysisSource.imported,
    style1: Value(style(0)?.label),
    style1Score: Value(style(0)?.score),
    style2: Value(style(1)?.label),
    style2Score: Value(style(1)?.score),
    style3: Value(style(2)?.label),
    style3Score: Value(style(2)?.score),
    hasVocals: tags.hasVocals,
    voiceProbability: tags.voiceProbability,
    languageCode: Value(tags.languageCode),
    languageProbability: Value(tags.languageProbability),
    bpm: Value(tags.bpm),
    bpmConfidence: Value(tags.bpmConfidence),
    musicalKey: Value(tags.musicalKey),
    keyStrength: Value(tags.keyStrength),
    danceability: tags.danceability,
    moodHappy: tags.moodHappy,
    moodSad: tags.moodSad,
    moodRelaxed: tags.moodRelaxed,
    moodAggressive: tags.moodAggressive,
    embedding: tags.embeddingBytes,
    soundParty: Value(tags.party),
    soundAcoustic: Value(tags.acoustic),
    soundElectronic: Value(tags.electronic),
    instrumentScoresJson: Value(switch (tags.instrumentScores) {
      final scores? => encodeInstrumentScores(scores),
      null => null,
    }),
    analysedAt: now,
  );
}
