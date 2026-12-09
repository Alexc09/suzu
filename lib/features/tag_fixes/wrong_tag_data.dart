import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/labels/style_catalogue.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/long_mix.dart';
import 'package:music_player/data/providers.dart';

import 'tag_fix.dart';

/// One of the AI's style guesses with its score (0–1).
@immutable
class StyleGuess {
  const StyleGuess(this.label, this.score);

  /// "Pop---K-pop".
  final String label;
  final double score;
}

/// Everything a "Wrong tag?" sheet shows for one song (spec §4.12).
@immutable
class WrongTagData {
  const WrongTagData({
    required this.songId,
    required this.title,
    required this.artist,
    required this.styleGuesses,
    required this.aiHasVocals,
    required this.aiLanguageCode,
    required this.aiLanguageProbability,
    required this.aiBpm,
    required this.aiMusicalKey,
    required this.fixes,
    required this.shownLanguageCode,
    required this.songCountByStyle,
    required this.songCountByLanguage,
    required this.knownStyles,
    required this.labelTuning,
    required this.tagTuning,
    this.longFileGuess = LongFileGuess.short,
    this.longMixMinutes = 20,
  });

  final int songId;
  final String title;
  final String artist;

  /// The AI's top guesses, best first.
  final List<StyleGuess> styleGuesses;
  final bool aiHasVocals;

  /// The raw language guess, however unsure; null when there is none.
  final String? aiLanguageCode;
  final double? aiLanguageProbability;
  final double? aiBpm;

  /// "C# major"; null when the AI gave none.
  final String? aiMusicalKey;

  /// The song's own fixes, oldest first.
  final List<UserLabelFix> fixes;

  /// The language the song shows now, after the label rules and fixes.
  final String? shownLanguageCode;

  /// Songs per style and per language after the user's fixes.
  final Map<String, int> songCountByStyle;
  final Map<String, int> songCountByLanguage;

  /// Every style the AI knows (its full list), for the style search.
  final List<String> knownStyles;
  final LabelTuning labelTuning;
  final SongTagTuning tagTuning;

  /// What the long-mix rule says about the file (design §1k), and its minute limit.
  final LongFileGuess longFileGuess;
  final int longMixMinutes;

  /// The file's mix state after the user's answer.
  LongFileState get longFile =>
      LongFileState(guess: longFileGuess, userSaysMix: userSaysMix(fixes));

  /// The user's choice for [field], or null when it shows the AI's guess.
  TagChoice? choiceFor(LabelField field) => currentChoice(field, fixes);

  bool isFixed(LabelField field) => choiceFor(field) != null;
}

/// Loads [ref] again when songs, tags or fixes change, so an open sheet shows the new choice
/// and counts (Delete from phone and its Undo change the counts). A direct subscription, because
/// watching a `StreamProvider<void>` of these ticks reloaded only on the first change
/// (missing_songs_tags_test).
void _reloadOnTagTableChanges(Ref ref) {
  final db = ref.watch(databaseProvider);
  final changes = db
      .tableUpdates(TableUpdateQuery.onAllTables([db.songs, db.songAnalysis, db.labelFixes]))
      .listen((_) => ref.invalidateSelf());
  ref.onDispose(changes.cancel);
}

/// The "Wrong tag?" data for one song. Errors when the song has no tags and is no long file: the
/// sheet only opens for tagged songs, and "Mix or one piece?" also before the analysis, because
/// its rule needs only the length and the name (design §1k). Before the analysis the AI's
/// guesses are empty.
final wrongTagDataProvider = FutureProvider.autoDispose.family<WrongTagData, int>((
  ref,
  songId,
) async {
  _reloadOnTagTableChanges(ref);
  final db = ref.watch(databaseProvider);
  final tuning = ref.watch(tuningProvider);
  final labelsRepository = ref.watch(labelsRepositoryProvider);
  final analysis = await db.analysisQueries.analysisFor(songId);
  final song = (await ref.watch(libraryRepositoryProvider).songsByIds([songId])).firstOrNull;
  if (song == null) throw StateError('Song $songId is not in the library.');
  final fixes = [
    for (final fix in await labelsRepository.fixesForSong(songId))
      UserLabelFix(songId: fix.songId, field: fix.field, action: fix.action, value: fix.value),
  ];
  final guess = longFileGuess(
    durationMs: song.durationMs,
    title: song.title,
    fileName: song.fileName,
    tuning: tuning.longMixes,
  );
  if (analysis == null && !LongFileState(guess: guess, userSaysMix: userSaysMix(fixes)).isShown) {
    throw StateError(
      'Song $songId has no tags; the "Wrong tag?" sheet only opens for tagged songs.',
    );
  }
  final labels = await labelsRepository.libraryLabels();
  final knownStyles = await ref.watch(styleCatalogueProvider.future);
  return WrongTagData(
    songId: songId,
    title: song.title,
    artist: song.artist,
    styleGuesses: analysis == null ? const [] : _styleGuesses(analysis),
    aiHasVocals: analysis?.hasVocals ?? false,
    aiLanguageCode: analysis?.languageCode,
    aiLanguageProbability: analysis?.languageProbability,
    aiBpm: analysis?.bpm,
    aiMusicalKey: analysis?.musicalKey,
    fixes: fixes,
    shownLanguageCode: labels.languageBySongId[songId],
    songCountByStyle: _countStyles(labels),
    songCountByLanguage: _countLanguages(labels),
    knownStyles: knownStyles,
    labelTuning: tuning.labels,
    tagTuning: tuning.songTags,
    longFileGuess: guess,
    longMixMinutes: tuning.longMixes.minMinutes,
  );
});

List<StyleGuess> _styleGuesses(SongAnalysisRow row) => [
  if (row.style1 != null) StyleGuess(row.style1!, row.style1Score ?? 0),
  if (row.style2 != null) StyleGuess(row.style2!, row.style2Score ?? 0),
  if (row.style3 != null) StyleGuess(row.style3!, row.style3Score ?? 0),
];

Map<String, int> _countStyles(LibraryLabels labels) {
  final counts = <String, int>{};
  for (final styles in labels.stylesBySongId.values) {
    for (final style in styles) {
      counts[style] = (counts[style] ?? 0) + 1;
    }
  }
  return counts;
}

Map<String, int> _countLanguages(LibraryLabels labels) {
  final counts = <String, int>{};
  for (final language in labels.languageBySongId.values) {
    counts[language] = (counts[language] ?? 0) + 1;
  }
  return counts;
}
