import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/embedding_codec.dart';
import 'package:music_player/data/logic/mood_instrument_tags.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/scanned_song.dart';

/// Shared helpers for data-layer tests: an in-memory database, a fixed
/// clock, made-up songs and embeddings.

/// A fresh in-memory database. Close it in `tearDown`.
AppDatabase inMemoryDatabase() => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

/// A clock that returns [now] until changed.
class FixedClock {
  FixedClock(this.now);
  DateTime now;
  DateTime call() => now;
  Clock get asClock => call;
}

/// A container with the in-memory [db] and [clock] (and optional tuning).
ProviderContainer dataTestContainer(AppDatabase db, {Clock? clock}) =>
    ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        if (clock != null) clockProvider.overrideWithValue(clock),
      ],
    );

/// A made-up scanned song; every field can be overridden.
ScannedSong scannedSong(
  int mediaStoreId, {
  String? relativePath,
  String? fileName,
  String? title,
  String artist = 'Artist A',
  String album = 'Album A',
  int durationMs = 200000,
  int dateModifiedSec = 1700000000,
  int sizeBytes = 4000000,
  String storage = '/storage/emulated/0/',
  bool hasNoLength = false,
}) {
  final folder = relativePath ?? 'Music/Test/';
  final name = fileName ?? 'song $mediaStoreId.mp3';
  return ScannedSong(
    mediaStoreId: mediaStoreId,
    path: '$storage$folder$name',
    relativePath: folder,
    fileName: name,
    title: title ?? 'Song $mediaStoreId',
    artist: artist,
    album: album,
    albumArtist: artist,
    albumId: album.hashCode,
    durationMs: durationMs,
    sizeBytes: sizeBytes,
    mimeType: 'audio/mpeg',
    dateAddedSec: 1700000000,
    dateModifiedSec: dateModifiedSec,
    hasNoLength: hasNoLength,
  );
}

/// Inserts songs straight into the table and returns their ids in order.
Future<List<int>> seedSongs(AppDatabase db, List<ScannedSong> songs) async {
  final ids = <int>[];
  for (final s in songs) {
    ids.add(
      await db
          .into(db.songs)
          .insert(
            SongsCompanion.insert(
              mediaStoreId: s.mediaStoreId,
              path: s.path,
              relativePath: s.relativePath,
              fileName: s.fileName,
              title: s.title,
              artist: s.artist,
              album: s.album,
              albumArtist: s.albumArtist,
              albumId: s.albumId,
              durationMs: s.durationMs,
              sizeBytes: s.sizeBytes,
              mimeType: s.mimeType,
              dateAddedSec: s.dateAddedSec,
              dateModifiedSec: s.dateModifiedSec,
            ),
          ),
    );
  }
  return ids;
}

/// Inserts an analysis row with sensible made-up values.
Future<void> seedAnalysis(
  AppDatabase db,
  int songId, {
  required Float32List embedding,
  List<(String, double)> styles = const [('Pop---K-pop', 0.5)],
  bool hasVocals = true,
  String? languageCode = 'ko',
  double? languageProbability = 0.9,
  double danceability = 0.5,
  double moodHappy = 0.5,
  double moodRelaxed = 0.5,
  double moodAggressive = 0.1,
  double moodSad = 0.2,
  double? bpm,
  double? loudnessLufs,
  AnalysisSource source = AnalysisSource.imported,
  double? soundParty,
  double? soundAcoustic,
  double? soundElectronic,
  Map<String, double>? instrumentScores,
}) {
  (String, double)? style(int i) => i < styles.length ? styles[i] : null;
  return db
      .into(db.songAnalysis)
      .insert(
        SongAnalysisCompanion.insert(
          songId: Value(songId),
          source: source,
          style1: Value(style(0)?.$1),
          style1Score: Value(style(0)?.$2),
          style2: Value(style(1)?.$1),
          style2Score: Value(style(1)?.$2),
          style3: Value(style(2)?.$1),
          style3Score: Value(style(2)?.$2),
          hasVocals: hasVocals,
          voiceProbability: hasVocals ? 0.9 : 0.1,
          languageCode: Value(languageCode),
          languageProbability: Value(languageProbability),
          danceability: danceability,
          moodHappy: moodHappy,
          moodSad: moodSad,
          bpm: Value(bpm),
          loudnessLufs: Value(loudnessLufs),
          loudnessVersion: Value(loudnessLufs == null ? 0 : 1),
          moodRelaxed: moodRelaxed,
          moodAggressive: moodAggressive,
          embedding: encodeEmbedding(embedding),
          soundParty: Value(soundParty),
          soundAcoustic: Value(soundAcoustic),
          soundElectronic: Value(soundElectronic),
          instrumentScoresJson: Value(
            instrumentScores == null
                ? null
                : encodeInstrumentScores(instrumentScores),
          ),
          analysedAt: DateTime(2026, 1, 1),
        ),
      );
}

/// Marks [songIds] as missing, as a rescan that no longer finds the files.
Future<void> markMissing(AppDatabase db, List<int> songIds) =>
    (db.update(db.songs)..where((s) => s.id.isIn(songIds))).write(
      const SongsCompanion(isMissing: Value(true)),
    );

/// Records a play of [songId] that started at [startedAt].
/// Long enough to count under the play rule (`plays` in tuning.json) for any song.
const int seedPlayedMs = 180000;

Future<void> seedPlay(
  AppDatabase db,
  int songId,
  DateTime startedAt, {
  PlayOutcome outcome = PlayOutcome.completed,
  int playedMs = seedPlayedMs,
}) => db
    .into(db.playEvents)
    .insert(
      PlayEventsCompanion.insert(
        songId: songId,
        startedAt: startedAt,
        playedMs: playedMs,
        outcome: outcome,
      ),
    );

/// A short made-up embedding pointing mostly along [axis], with a little
/// noise from [random]. Songs on one axis are similar, across axes not.
Float32List axisEmbedding(
  int axis,
  Random random, {
  int dimensions = 8,
  double noise = 0.05,
}) {
  final values = Float32List(dimensions);
  for (var i = 0; i < dimensions; i++) {
    values[i] = (random.nextDouble() - 0.5) * noise;
  }
  values[axis] += 1;
  return values;
}

/// The 40 Jamendo instrument labels the tagger writes, all at 0 unless set.
const jamendoInstrumentLabels = [
  'accordion', 'acousticbassguitar', 'acousticguitar', 'bass', 'beat', //
  'bell', 'bongo', 'brass', 'cello', 'clarinet', 'classicalguitar', //
  'computer', 'doublebass', 'drummachine', 'drums', 'electricguitar', //
  'electricpiano', 'flute', 'guitar', 'harmonica', 'harp', 'horn', //
  'keyboard', 'oboe', 'orchestra', 'organ', 'pad', 'percussion', 'piano', //
  'pipeorgan', 'rhodes', 'sampler', 'saxophone', 'strings', 'synthesizer', //
  'trombone', 'trumpet', 'viola', 'violin', 'voice',
];

/// All 40 instrument scores, as a tags file has them.
Map<String, double> instruments(Map<String, double> scores) {
  assert(scores.keys.every(jamendoInstrumentLabels.contains));
  return {
    for (final label in jamendoInstrumentLabels) label: scores[label] ?? 0.0,
  };
}
