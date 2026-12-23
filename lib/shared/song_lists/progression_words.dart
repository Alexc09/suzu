import '../../core/l10n/app_localizations.dart';
import '../../data/chords/known_progressions.dart';

KnownProgression? _progressionOf(String id, List<KnownProgression> known) =>
    known.where((progression) => progression.name == id).firstOrNull;

/// False for one that a newer version of the app saved in a rule.
bool isKnownProgression(AppLocalizations l10n, String id, List<KnownProgression> known) =>
    _progressionOf(id, known) != null || l10n.chordProgressionName(id).isNotEmpty;

/// "Axis progression" for the id "axis"; null for a common loop without a usual name.
String? _nameOf(AppLocalizations l10n, String id, KnownProgression? progression) {
  if (progression?.hasUsualName == false) return null;
  final words = l10n.chordProgressionName(id);
  return words.isEmpty ? l10n.progressionUnknown : words;
}

/// "1-5-6-4 · Axis progression", or only "1-4-6-5" for a loop without a usual name: the numbers as it is
/// usually written. One name can stand for several starting chords; the first of them in [known] counts.
String progressionLine(AppLocalizations l10n, String id, List<KnownProgression> known) {
  final usual = _progressionOf(id, known);
  final name = _nameOf(l10n, id, usual);
  if (usual == null) return name!;
  return name == null ? usual.numbers : l10n.chordProgressionLine(usual.numbers, name);
}

/// [progressionLine] for the screen reader: "1, flat 7, 4, Mixolydian vamp".
String spokenProgressionLine(AppLocalizations l10n, String id, List<KnownProgression> known) {
  final usual = _progressionOf(id, known);
  return spokenProgression(l10n, [
    for (final step in usual?.steps ?? const <KnownStep>[]) stepNumber(step.semitones),
  ], _nameOf(l10n, id, usual));
}

/// "1, flat 7, 4, Mixolydian vamp", or only the numbers.
String spokenProgression(AppLocalizations l10n, Iterable<String> numbers, String? name) => [
  for (final number in numbers)
    number
        .replaceFirst('♭', '${l10n.chordsSpokenPart('flat')} ')
        .replaceFirst('♯', '${l10n.chordsSpokenPart('sharp')} '),
  ?name,
].join(', ');

/// The progressions of a sheet to pick from: the one most songs of the library have first. One that
/// shows never moves, also when it is picked or when others are worked out meanwhile: those come after it.
class ProgressionOrder {
  final List<String> _shown = [];

  /// All of [names], and those that showed before. [songCounts] are of the whole library, so that every
  /// list has the same order; [lineOf] decides between equal ones.
  List<String> withNew(
    Iterable<String> names, {
    required Map<String, int> songCounts,
    required String Function(String name) lineOf,
  }) {
    final added = [
      for (final name in names.toSet())
        if (!_shown.contains(name)) name,
    ];
    added.sort((a, b) {
      final byCount = (songCounts[b] ?? 0).compareTo(songCounts[a] ?? 0);
      return byCount != 0 ? byCount : lineOf(a).compareTo(lineOf(b));
    });
    _shown.addAll(added);
    return List.unmodifiable(_shown);
  }
}

/// "Only your 42 songs with chords can match.", for the whole library or for one playlist, or that there
/// are none yet.
String progressionSongsNote(AppLocalizations l10n, int songCount, {required bool isInPlaylist}) =>
    switch ((songCount, isInPlaylist)) {
      (0, false) => l10n.progressionNoChords,
      (0, true) => l10n.progressionNoChordsHere,
      (_, false) => l10n.progressionSongsWithChords(songCount),
      (_, true) => l10n.progressionSongsWithChordsHere(songCount),
    };

/// What to say besides the progressions of the songs with chords: that the app still works on some
/// ([waitingSongCount]) or could not ([hasFailed]), or that no song has one with a name. Null: nothing.
String? progressionStateMessage(
  AppLocalizations l10n, {
  required int songsWithChordsCount,
  required bool hasProgressions,
  required int waitingSongCount,
  required bool hasFailed,
}) {
  if (songsWithChordsCount == 0) return null;
  return progressionsWaitMessage(l10n, waitingSongCount, hasFailed: hasFailed) ??
      (hasProgressions ? null : l10n.progressionNoneNamed(songsWithChordsCount));
}

/// Why songs may be missing from a list that asks for a progression; null: none is.
String? progressionsWaitMessage(
  AppLocalizations l10n,
  int waitingSongCount, {
  required bool hasFailed,
}) => waitingSongCount == 0
    ? null
    : hasFailed
    ? l10n.progressionFailed(waitingSongCount)
    : l10n.progressionWorkingOut;
