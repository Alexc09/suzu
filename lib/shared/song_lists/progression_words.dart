import '../../core/l10n/app_localizations.dart';
import '../../data/chords/known_progressions.dart';

/// "Axis progression" for the name's id "axis".
String progressionName(AppLocalizations l10n, String id) {
  final name = l10n.chordProgressionName(id);
  return name.isEmpty ? l10n.progressionUnknown : name;
}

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
/// still looks for them ([isWorking]), or that no song has one. Null: nothing.
String? progressionStateMessage(
  AppLocalizations l10n, {
  required int songsWithChordsCount,
  required bool hasProgressions,
  required bool isWorking,
  bool isInPlaylist = false,
}) {
  if (songsWithChordsCount == 0) {
    return isInPlaylist ? l10n.progressionNoChordsHere : l10n.progressionNoChords;
  }
  if (isWorking) return l10n.progressionWorkingOut;
  return hasProgressions ? null : l10n.progressionNoneNamed(songsWithChordsCount);
}
