import 'dart:math';

import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/search.dart';
import 'package:music_player/features/search/search_engine.dart';

import '../../data/test_kit.dart';

/// Builds the search index on the test's own thread (a background isolate never finishes
/// inside a widget test's fake clock).
Future<SearchIndex> buildIndexNow(SearchSource source) async =>
    SearchIndex(buildSearchItems(source));

/// Made-up analysis for the songs of `seededDatabase()`: songs 1 and 2 are Korean K-pop, song 3
/// is an instrumental, song 4 is Japanese J-pop, song 5 is K-pop with an unsure language.
Future<void> seedLabels(AppDatabase db, List<int> songIds) async {
  final random = Random(1);
  final rows = [
    (
      styles: [('Pop---K-pop', 0.6)],
      vocals: true,
      language: 'ko',
      probability: 0.9,
    ),
    (
      styles: [('Pop---K-pop', 0.5)],
      vocals: true,
      language: 'ko',
      probability: 0.95,
    ),
    (
      styles: [('Classical---Baroque', 0.7)],
      vocals: false,
      language: null,
      probability: null,
    ),
    (
      styles: [('Pop---J-pop', 0.6)],
      vocals: true,
      language: 'ja',
      probability: 0.8,
    ),
    (
      styles: [('Pop---K-pop', 0.3)],
      vocals: true,
      language: 'ko',
      probability: 0.5,
    ),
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
