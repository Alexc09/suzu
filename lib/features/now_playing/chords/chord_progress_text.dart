import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/analysis_indicator.dart';
import '../../../platform/models.dart' show ChordModel;

/// How far a song's chords are: "42% · About 12 min left". Only "42%" for Fast chords that are there in
/// a moment.
String chordProgress(AppLocalizations l10n, ChordModel model, int percent, Duration? left) {
  final minutes = switch (left) {
    null => null,
    _ when left < const Duration(minutes: 1) => 0,
    // An estimate: over an hour in steps of 5 minutes.
    _ when left > const Duration(hours: 1) => (left.inMinutes / 5).ceil() * 5,
    _ => (left.inSeconds / 60).ceil(),
  };
  if (model == ChordModel.fast && (minutes ?? 0) == 0) return l10n.chordsPercent(percent);
  return l10n.chordsPercentAndTime(percent, analysisTimeLeft(l10n, minutes));
}
