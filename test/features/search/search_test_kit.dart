import 'dart:math';

import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/labels_repository.dart'
    show tagFamilyFixOf, userLabelFixOf;
import 'package:music_player/features/search/search_backend.dart';
import 'package:music_player/features/search/search_engine.dart';
import 'package:music_player/features/search/search_lyrics_source.dart';
import 'package:music_player/features/search/search_view_model.dart';

import '../../data/test_kit.dart';

/// Search's index on the test's own thread (a background isolate never finishes inside a
/// widget test's fake clock).
final searchOnTestThread = searchBackendProvider.overrideWith(
  (ref) => SameThreadSearchBackend(ref.watch(tuningProvider).search),
);

/// The songs' tags after fixes, worked out on the test's own thread (the app uses an isolate).
final searchFactsOnTestThread = searchLibraryFactsProvider.overrideWith((ref) {
  final db = ref.watch(databaseProvider);
  final tuning = ref.watch(tuningProvider);
  return () async => computeLibraryFacts(
    await db.analysisQueries.presentTagGuesses(),
    [for (final f in await db.labelQueries.allFixes()) userLabelFixOf(f)],
    labelTuning: tuning.labels,
    tagTuning: tuning.songTags,
    familyFixes: [for (final f in await db.tagFamilyFixQueries.allFixes()) tagFamilyFixOf(f)],
  );
});

/// Lyrics Search looks through: these lines, once.
class FixedSearchLyrics implements SearchLyricsSource {
  const FixedSearchLyrics(this.lines);
  final List<SearchLyricLine> lines;

  @override
  Stream<List<SearchLyricLine>> watchLines() => Stream.value(lines);
}

/// Made-up analysis for the songs of `seededDatabase()`: songs 1 and 2 are Korean K-pop, song 3
/// is an instrumental, song 4 is Japanese J-pop, song 5 is K-pop with an unsure language.
Future<void> seedLabels(AppDatabase db, List<int> songIds) async {
  final random = Random(1);
  final rows = [
    (styles: [('Pop---K-pop', 0.6)], vocals: true, language: 'ko', probability: 0.9),
    (styles: [('Pop---K-pop', 0.5)], vocals: true, language: 'ko', probability: 0.95),
    (styles: [('Classical---Baroque', 0.7)], vocals: false, language: null, probability: null),
    (styles: [('Pop---J-pop', 0.6)], vocals: true, language: 'ja', probability: 0.8),
    (styles: [('Pop---K-pop', 0.3)], vocals: true, language: 'ko', probability: 0.5),
  ];
  for (var i = 0; i < rows.length; i++) {
    await seedAnalysis(
      db,
      songIds[i],
      embedding: axisEmbedding(i % 4, random),
      styles: rows[i].styles,
      hasVocals: rows[i].vocals,
      languageCode: rows[i].language,
      languageProbability: rows[i].probability,
    );
  }
}
