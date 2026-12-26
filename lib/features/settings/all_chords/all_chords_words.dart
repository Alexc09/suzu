import '../../../core/l10n/app_localizations.dart';
import '../../../platform/models.dart' show ChordModel;

String chordModelName(AppLocalizations l10n, ChordModel model) => switch (model) {
  ChordModel.fast => l10n.chordsModelFast,
  ChordModel.detailed => l10n.chordsModelDetailed,
};

/// "45 min", "30 h", "1 h 25 min": a number and its unit stay on one line.
String allChordsTime(AppLocalizations l10n, int allMinutes) {
  final hours = allMinutes ~/ Duration.minutesPerHour;
  final minutes = allMinutes % Duration.minutesPerHour;
  final time = hours == 0
      ? l10n.allChordsMinutes(minutes)
      : minutes == 0
      ? l10n.allChordsHours(hours)
      : l10n.allChordsHoursMinutes(hours, minutes);
  return time.replaceAllMapped(RegExp(r'(\d) '), (match) => '${match[1]}\u00A0');
}

/// The longest length a run takes: "1 hour", "90 minutes".
String allChordsLongest(AppLocalizations l10n, int minutes) =>
    minutes % Duration.minutesPerHour == 0
    ? l10n.allChordsLengthHours(minutes ~/ Duration.minutesPerHour)
    : l10n.allChordsLengthMinutes(minutes);
