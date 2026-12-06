import '../l10n/app_localizations.dart';

/// Why Home picked its mixes: from the whole library, from the last songs, or from the last songs
/// late at night. Home and Sound mixes › "On Home now" say it in the same line.
enum MixReasonKind { library, recentListening, recentListeningLateNight }

/// The part of the day named in the line ("for this evening"); its name is the ARB select value.
enum PartOfDay { morning, afternoon, evening }

/// Clock hours where the afternoon and the evening start (noon and 6 pm).
const int _afternoonStartHour = 12;
const int _eveningStartHour = 18;

PartOfDay partOfDayAt(int hour) => hour < _afternoonStartHour
    ? PartOfDay.morning
    : hour < _eveningStartHour
    ? PartOfDay.afternoon
    : PartOfDay.evening;

/// The line's facts: why, the style most of the last songs share (or null), and the time of day.
typedef MixReason = ({MixReasonKind kind, String? recentStyle, PartOfDay partOfDay});

/// The line that says why Home shows these mixes, naming the style of the last songs when most
/// of them share one: "Sound close to your last K-pop songs, for this evening."
String mixReasonText(AppLocalizations l10n, MixReason reason) {
  final style = reason.recentStyle;
  final partOfDay = reason.partOfDay.name;
  return switch (reason.kind) {
    MixReasonKind.library => l10n.homeMixWhyLibrary,
    MixReasonKind.recentListening =>
      style == null
          ? l10n.homeMixWhyRecent(partOfDay)
          : l10n.homeMixWhyRecentStyle(style, partOfDay),
    MixReasonKind.recentListeningLateNight =>
      style == null ? l10n.homeMixWhyLateNight : l10n.homeMixWhyLateNightStyle(style),
  };
}
