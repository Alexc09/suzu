import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/embedding_codec.dart';
import 'package:music_player/data/saved_tags/file_match_key.dart';
import 'package:music_player/data/saved_tags/saved_tags_format.dart';
import 'package:music_player/data/saved_tags/saved_tags_importer.dart';
import 'package:music_player/data/saved_tags/saved_tags_matcher.dart';

import 'test_kit.dart';

Map<String, Object?> songEntry(String relativePath, String fileName,
    {String? language = 'ko', double seedValue = 1}) {
  final embedding = Float32List(embeddingSize)..[0] = seedValue;
  return {
    'relativePath': relativePath,
    'fileName': fileName,
    'styles': [
      {'label': 'Pop---K-pop', 'score': 0.63},
      {'label': 'Electronic---House', 'score': 0.2},
    ],
    'vocals': {'hasVocals': true, 'probability': 0.8},
    'language':
        language == null ? null : {'code': language, 'probability': 0.9},
    'bpm': {'value': 120.5, 'confidence': 1.2},
    'key': {'value': 'E major', 'strength': 0.8},
    'danceability': 0.7,
    'moods': {'happy': 0.6, 'sad': 0.1, 'relaxed': 0.3, 'aggressive': 0.2},
    'embedding': base64Encode(encodeEmbedding(embedding)),
  };
}

String savedTagsFile(List<Object?> songs, {int version = 1}) => jsonEncode({
      'format': SavedTagsFormat.formatName,
      'version': version,
      'embedding': {
        'model': 'test',
        'size': embeddingSize,
        'encoding': SavedTagsFormat.embeddingEncoding,
      },
      'songs': songs,
    });

void main() {
  group('format', () {
    test('reads every field', () {
      final parsed = parseSavedTags(savedTagsFile([songEntry('K-Pop/', 'a.mp3')]));
      final song = parsed.songs.single;
      expect(song.relativePath, 'K-Pop/');
      expect(song.styles.map((s) => s.label), ['Pop---K-pop', 'Electronic---House']);
      expect(song.languageCode, 'ko');
      expect(song.bpm, 120.5);
      expect(song.musicalKey, 'E major');
      expect(song.moodAggressive, 0.2);
      expect(decodeEmbedding(song.embeddingBytes)[0], 1);
    });

    test('a song without language or BPM is fine; unknown keys are ignored',
        () {
      final entry = songEntry('', 'a.mp3', language: null)
        ..remove('bpm')
        ..['futureKey'] = 'ignored';
      final song = parseSavedTags(savedTagsFile([entry])).songs.single;
      expect(song.languageCode, isNull);
      expect(song.bpm, isNull);
    });

    test('bad entries are skipped and listed', () {
      final shortEmbedding = songEntry('', 'b.mp3')
        ..['embedding'] = base64Encode(Uint8List(8));
      final parsed = parseSavedTags(savedTagsFile([
        songEntry('', 'a.mp3'),
        shortEmbedding,
        songEntry('', 'c.mp3')..remove('moods'),
      ]));
      expect(parsed.songs, hasLength(1));
      expect(parsed.invalidSongReasons, [
        'song 2: embedding has 8 bytes, expected 5120',
        'song 3: "moods" is missing or not an object',
      ]);
    });

    test('whole-file problems throw a clear error', () {
      expect(() => parseSavedTags('nope'),
          throwsA(isA<SavedTagsFormatException>()));
      expect(() => parseSavedTags('{"format": "other"}'),
          throwsA(isA<SavedTagsFormatException>()));
      expect(
          () => parseSavedTags(savedTagsFile(const [], version: 2)),
          throwsA(isA<SavedTagsFormatException>().having(
              (e) => e.message, 'message', contains('version 2'))));
    });
  });

  group('matching', () {
    SongLocation song(int id, String folder, String name) =>
        SongLocation(songId: id, relativePath: folder, fileName: name);
    TaggedLocation entry(String folder, String name) =>
        TaggedLocation(relativePath: folder, fileName: name);

    test('folder suffix and file name; the longest folder wins', () {
      final match = matchSavedTags([
        entry('', 'a.mp3'),
        entry('K-Pop/', 'a.mp3'),
        entry('Rock/', 'b.mp3'),
        entry('', 'missing.mp3'),
      ], [
        song(1, 'Music/', 'a.mp3'),
        song(2, 'Music/K-Pop/', 'a.mp3'),
        song(3, 'Music/Rock/', 'b.mp3'),
      ]);
      expect(match.entryIndexBySongId, {1: 0, 2: 1, 3: 2});
      expect(match.unmatchedEntryIndexes, [3]);
    });

    test('whole folder names only: "Pop/" does not match "K-Pop/"', () {
      final match = matchSavedTags(
          [entry('Pop/', 'a.mp3')], [song(1, 'Music/K-Pop/', 'a.mp3')]);
      expect(match.entryIndexBySongId, isEmpty);
    });

    test('an entry fitting two songs equally is not used', () {
      final match = matchSavedTags([entry('', 'a.mp3')],
          [song(1, 'Music/', 'a.mp3'), song(2, 'Download/', 'a.mp3')]);
      expect(match.entryIndexBySongId, isEmpty);
      expect(match.ambiguousEntryIndexes, [0]);
    });

    test('decomposed and composed Unicode names match', () {
      const composed = 'が.mp3'; // one code point
      const decomposed = 'が.mp3'; // base + voicing mark
      expect(fileMatchKey(composed), fileMatchKey(decomposed));
      expect(fileMatchKey('Cáfé'), fileMatchKey('Cáfé'));
      expect(fileMatchKey('パ'), fileMatchKey('パ'));
      final match = matchSavedTags(
          [entry('', decomposed)], [song(1, 'Music/', composed)]);
      expect(match.entryIndexBySongId, {1: 0});
    });
  });

  group('importer', () {
    late AppDatabase db;
    late SavedTagsImporter importer;
    late List<int> songIds;

    setUp(() async {
      db = inMemoryDatabase();
      importer = SavedTagsImporter(db, FixedClock(DateTime(2026, 3, 1)).asClock);
      songIds = await seedSongs(db, [
        scannedSong(1, relativePath: 'Music/K-Pop/', fileName: 'a.mp3'),
        scannedSong(2, relativePath: 'Music/', fileName: 'b.mp3'),
        scannedSong(3, relativePath: 'Music/', fileName: 'c.mp3'),
      ]);
    });
    tearDown(() => db.close());

    test('writes matched songs as imported and reports counts', () async {
      final report = await importer.importJsonText(savedTagsFile([
        songEntry('K-Pop/', 'a.mp3'),
        songEntry('', 'b.mp3'),
        songEntry('Elsewhere/', 'x.mp3'),
      ]));

      expect(report.entryCount, 3);
      expect(report.matchedSongCount, 2);
      expect(report.unmatchedEntryCount, 1);
      expect(report.unmatchedExamples, ['Elsewhere/x.mp3']);
      final row = (await db.analysisQueries.analysisFor(songIds[0]))!;
      expect(row.source, AnalysisSource.imported);
      expect(row.style1, 'Pop---K-pop');
      expect(row.style2Score, 0.2);
      expect(row.style3, isNull);
      expect(row.languageCode, 'ko');
      expect(decodeEmbedding(row.embedding), hasLength(embeddingSize));
      expect(await db.analysisQueries.analysisFor(songIds[2]), isNull);
    });

    test('a second import replaces imported tags but keeps phone tags',
        () async {
      await seedAnalysis(db, songIds[1],
          embedding: Float32List(embeddingSize),
          source: AnalysisSource.phone,
          styles: const [('Rock---Indie', 0.9)]);
      await importer.importJsonText(
          savedTagsFile([songEntry('K-Pop/', 'a.mp3', seedValue: 1)]));

      final report = await importer.importJsonText(savedTagsFile([
        songEntry('K-Pop/', 'a.mp3', seedValue: 2),
        songEntry('', 'b.mp3'),
      ]));

      expect(report.matchedSongCount, 1);
      expect(report.keptPhoneTagsCount, 1);
      final replaced = (await db.analysisQueries.analysisFor(songIds[0]))!;
      expect(decodeEmbedding(replaced.embedding)[0], 2);
      final phone = (await db.analysisQueries.analysisFor(songIds[1]))!;
      expect(phone.style1, 'Rock---Indie');
    });

    test('import runs from a file path too', () async {
      final random = Random(1);
      final dir = await Directory.systemTemp.createTemp('saved_tags_test');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/tags.json')
        ..writeAsStringSync(savedTagsFile([
          songEntry('', 'c.mp3', seedValue: random.nextDouble() + 1),
        ]));
      final report = await importer.importFile(file.path);
      expect(report.matchedSongCount, 1);
    });
  });
}
