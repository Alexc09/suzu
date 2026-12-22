import '../../core/l10n/app_localizations.dart';
import '../../data/chords/known_progressions.dart';

/// False for one that a newer version of the app saved in a rule.
bool isKnownProgression(AppLocalizations l10n, String id) =>
    l10n.chordProgressionName(id).isNotEmpty;

/// "Axis progression" for the name's id "axis".
String progressionName(AppLocalizations l10n, String id) =>
    isKnownProgression(l10n, id) ? l10n.chordProgressionName(id) : l10n.progressionUnknown;

/// "1-5-6-4 · Axis progression": the numbers as the name is usually written. One name can stand for
/// several starting chords; the first of them in [known] counts.
String progressionLine(AppLocalizations l10n, String id, List<KnownProgression> known) {
  final usual = known.where((progression) => progression.name == id).firstOrNull;
  final name = progressionName(l10n, id);
  return usual == null ? name : l10n.chordProgressionLine(usual.numbers, name);
}

/// "Only your 42 songs with chords", for the whole library or for one playlist. Empty without any:
/// [progressionStateMessage] says so.
String progressionSongsNote(AppLocalizations l10n, int songCount, {bool isInPlaylist = false}) =>
    songCount == 0
    ? ''
    : isInPlaylist
    ? l10n.progressionSongsWithChordsHere(songCount)
    : l10n.progressionSongsWithChords(songCount);

/// What to say besides the progressions to pick from: that there are no songs with chords, that the app
/// still works on some ([waitingSongCount]) or could not ([hasFailed]), or that no song has one with a
/// name. Null: nothing.
String? progressionStateMessage(
  AppLocalizations l10n, {
  required int songsWithChordsCount,
  required bool hasProgressions,
  required int waitingSongCount,
  required bool hasFailed,
  bool isInPlaylist = false,
}) {
  if (songsWithChordsCount == 0) {
    return isInPlaylist ? l10n.progressionNoChordsHere : l10n.progressionNoChords;
  }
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
