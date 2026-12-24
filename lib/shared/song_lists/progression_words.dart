import '../../core/l10n/app_localizations.dart';
import '../../data/chords/known_progressions.dart';
import '../../data/chords/library_progressions.dart';
import '../../data/chords/own_progression.dart' show isOwnProgressionId;

KnownProgression? _progressionOf(String id, List<KnownProgression> known) =>
    known.where((progression) => progression.name == id).firstOrNull;

/// False for one that a newer version of the app saved in a rule, and for a deleted one of the user.
bool isKnownProgression(AppLocalizations l10n, String id, List<KnownProgression> known) =>
    _progressionOf(id, known) != null || l10n.chordProgressionName(id).isNotEmpty;

/// The user deleted it, but a rule or filter still holds it. [all] has the user's own ones too.
bool isDeletedProgression(String id, List<KnownProgression> all) =>
    isOwnProgressionId(id) && _progressionOf(id, all) == null;

/// False while nobody knows yet whether songs have it: a sheet then shows no count, never a wrong 0. A
/// deleted one ([all] is newer than [library]) has no songs for sure.
bool isSongCountKnown(String id, LibraryProgressions library, List<KnownProgression> all) =>
    library.isCounted(id) || isDeletedProgression(id, all);

/// "Axis progression" for the id "axis", or the user's own name; null for a common loop without a usual
/// name whose numbers no other loop has.
String? _nameOf(AppLocalizations l10n, String id, List<KnownProgression> known) {
  final progression = _progressionOf(id, known);
  if (progression?.ownName case final ownName?) return ownName;
  if (progression?.hasUsualName == false) return _differenceOf(l10n, progression!, known);
  if (isDeletedProgression(id, known)) return l10n.progressionDeleted;
  final words = l10n.chordProgressionName(id);
  return words.isEmpty ? l10n.progressionUnknown : words;
}

/// "major 3" for the common loop 1-3-6-4 when another one is 1-3m-6-4: the numbers leave out what is
/// minor, so both read the same.
String? _differenceOf(AppLocalizations l10n, KnownProgression loop, List<KnownProgression> known) {
  final twin = known
      .where(
        (other) =>
            !other.isOwn &&
            !other.hasUsualName &&
            other.name != loop.name &&
            other.numbers == loop.numbers,
      )
      .firstOrNull;
  if (twin == null) return null;
  for (final (index, step) in loop.steps.indexed) {
    if (step.isMinor == twin.steps[index].isMinor) continue;
    final number = stepNumber(step.semitones);
    return switch (step.isMinor) {
      true => l10n.progressionMinorStep(number),
      false => l10n.progressionMajorStep(number),
      null => null,
    };
  }
  return null;
}

/// "1-5-6-4 · Axis progression", or only "1-4-6-5" for a loop without a usual name: the numbers as it is
/// usually written. One name can stand for several starting chords; the first of them in [known] counts.
String progressionLine(AppLocalizations l10n, String id, List<KnownProgression> known) {
  final usual = _progressionOf(id, known);
  final name = _nameOf(l10n, id, known);
  if (usual == null) return name!;
  return name == null ? usual.numbers : l10n.chordProgressionLine(usual.numbers, name);
}

/// [progressionLine] in two parts, for the page of its songs: the name with the numbers under it, or, for a
/// common loop, the numbers with what tells it from another one, if anything does.
({String title, String? detail}) progressionHeading(
  AppLocalizations l10n,
  String id,
  List<KnownProgression> all,
) {
  final numbers = _progressionOf(id, all)?.numbers;
  final name = _nameOf(l10n, id, all);
  return numbers == null || isCommonLoop(id, all)
      ? (title: numbers ?? name!, detail: numbers == null ? null : name)
      : (title: name!, detail: numbers);
}

/// [progressionLine] for the screen reader: "1, flat 7, 4, Mixolydian vamp".
String spokenProgressionLine(AppLocalizations l10n, String id, List<KnownProgression> known) =>
    spokenProgression(
      l10n,
      _progressionOf(id, known)?.numbers.split('-') ?? const [],
      _nameOf(l10n, id, known),
    );

/// "1, flat 7, 4, Mixolydian vamp", or only the numbers.
String spokenProgression(AppLocalizations l10n, Iterable<String> numbers, String? name) => [
  for (final number in numbers)
    number
        .replaceFirst('♭', '${l10n.chordsSpokenPart('flat')} ')
        .replaceFirst('♯', '${l10n.chordsSpokenPart('sharp')} '),
  ?name,
].join(', ');

/// A common loop of the app that musicians have no name for.
bool isCommonLoop(String id, List<KnownProgression> all) {
  final progression = _progressionOf(id, all);
  return progression != null && !progression.isOwn && !progression.hasUsualName;
}

/// The progressions of a sheet to pick from: the user's own, then those with a name, then the common loops
/// without one, then those that nobody knows any more. In each part the one that most songs of the
/// library have comes first. One that shows never moves, also when it is picked or when others are worked
/// out meanwhile: those come after it. Only one that the user adds in the meantime goes on top.
class ProgressionOrder {
  final List<String> _shown = [];

  /// The user's own of [all], also without songs, then [names] and those that showed before. [songCounts]
  /// are of the whole library, so that every list has the same order; [lineOf] decides between equal ones.
  List<String> withNew(
    Iterable<String> names, {
    required List<KnownProgression> all,
    required Map<String, int> songCounts,
    required String Function(String name) lineOf,
  }) {
    final own = {
      for (final progression in all)
        if (progression.isOwn) progression.name,
    };
    final usual = {for (final progression in all.where((p) => p.hasUsualName)) progression.name};
    int partOf(String name) => usual.contains(name)
        ? 0
        : isCommonLoop(name, all)
        ? 1
        : 2;
    final added = [
      for (final name in names.toSet())
        if (!own.contains(name) && !_shown.contains(name)) name,
    ];
    added.sort((a, b) {
      final byPart = partOf(a).compareTo(partOf(b));
      if (byPart != 0) return byPart;
      final byCount = (songCounts[b] ?? 0).compareTo(songCounts[a] ?? 0);
      return byCount != 0 ? byCount : lineOf(a).compareTo(lineOf(b));
    });
    _shown.addAll(added);
    return [
      ...own,
      for (final name in _shown)
        if (!own.contains(name)) name,
    ];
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
