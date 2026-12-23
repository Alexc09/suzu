import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/ai_enabled.dart';
import '../../data/analysis/analysis_running.dart';
import '../../data/database/enums.dart' show LabelKind;
import '../../data/logic/labels.dart' show LabelCount, labelDisplayName;
import '../../data/logic/mood_instrument_tags.dart' show FamilyLabelCount;
import '../../data/providers.dart';

/// A style or language with how many songs show it.
typedef StatsLabelCount = ({String name, int songCount});

/// What Stats › Your library shows: the song total, and from the AI tags (after the user's fixes)
/// the vocals split, the moods and the top styles and languages.
@immutable
class StatsLibrary {
  const StatsLibrary({
    required this.songCount,
    this.analysedCount = 0,
    this.isAnalysisDone = false,
    this.vocalsCount = 0,
    this.instrumentalCount = 0,
    this.moods = const [],
    this.topStyles = const [],
    this.topLanguages = const [],
  });

  /// Songs whose files are present.
  final int songCount;

  /// Present songs with AI tags (0 when the AI features are off).
  final int analysedCount;

  /// No song is left to analyse; some may have failed.
  final bool isAnalysisDone;
  final int vocalsCount;
  final int instrumentalCount;

  /// Every mood that a song shows, most songs first. A song can have several.
  final List<FamilyLabelCount> moods;

  /// Most songs first.
  final List<StatsLabelCount> topStyles;
  final List<StatsLabelCount> topLanguages;

  /// More songs may get tags: the AI cards say "So far".
  bool get isSoFar => !isAnalysisDone && analysedCount < songCount;
}

/// How many styles and languages the cards list (design: top 5 styles, top 4 languages).
const int statsTopStyleCount = 5;
const int statsTopLanguageCount = 4;

List<StatsLabelCount> _top(List<LabelCount> counts, LabelKind kind, int shown) => [
  for (final count in counts.take(shown))
    (name: labelDisplayName(kind, count.label), songCount: count.songCount),
];

/// Reloads when songs change (a scan, Delete from phone) and, with the AI features on, when their
/// tags do (new ones, or a fix made in the player above this page).
final statsLibraryProvider = FutureProvider.autoDispose<StatsLibrary>((ref) async {
  final isAiOn = ref.watch(aiEnabledProvider);
  if (isAiOn) ref.watch(analysisResultsRevisionProvider);
  final isAnalysisDone = ref.watch(
    analysisProgressProvider.select(
      // Without a song the job has not looked at the library yet.
      (progress) => switch (progress.value) {
        final now? => now.songCount > 0 && !now.hasSongsLeft,
        null => false,
      },
    ),
  );
  final library = ref.read(libraryRepositoryProvider);
  final changes = library.watchSongsChanged().listen((_) => ref.invalidateSelf());
  ref.onDispose(changes.cancel);
  final songCount = await library.presentSongCount();
  if (!isAiOn) return StatsLibrary(songCount: songCount);
  final facts = await ref.read(songFactsRepositoryProvider).libraryFacts();
  final vocals = facts.factsBySongId.values.where((fact) => fact.hasVocals).length;
  return StatsLibrary(
    songCount: songCount,
    analysedCount: facts.factsBySongId.length,
    isAnalysisDone: isAnalysisDone,
    vocalsCount: vocals,
    instrumentalCount: facts.factsBySongId.length - vocals,
    moods: facts.labels.families.moodCounts,
    topStyles: _top(facts.labels.styleCounts, LabelKind.style, statsTopStyleCount),
    topLanguages: _top(facts.labels.languageCounts, LabelKind.language, statsTopLanguageCount),
  );
});
