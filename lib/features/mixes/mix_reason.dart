import '../../core/l10n/app_localizations.dart';
import '../../data/database/enums.dart' show LabelKind;
import '../../data/logic/labels.dart' show labelDisplayName;

// The same rule and wording as Home's line under its mixes (home_mix_reason.dart and
// homeMixWhyText). Features never import each other, so the rule lives here too until it moves
// to lib/data/logic.

/// Why Home picked its mixes: from the whole library, from the last songs, or from the last songs
/// late at night.
enum MixReasonKind { library, recentListening, recentListeningLateNight }

/// Clock hours where the afternoon and the evening start (noon and 6 pm).
const int _afternoonStartHour = 12;
const int _eveningStartHour = 18;

/// "morning", "afternoon" or "evening" (the ARB select values) for [hour].
String partOfDayWord(int hour) => hour < _afternoonStartHour
    ? 'morning'
    : hour < _eveningStartHour
    ? 'afternoon'
    : 'evening';

/// The line under "On Home now", with the style most of the last songs share.
typedef MixReason = ({MixReasonKind kind, String? recentStyle, String partOfDay});

/// The style shared by more than half of [recentSongIds] that have a style, or null; the most
/// songs wins, then the alphabetically first name.
String? mixesRecentStyleName(List<int> recentSongIds, Map<int, Set<String>> stylesBySongId) {
  final counts = <String, int>{};
  var taggedCount = 0;
  for (final id in recentSongIds) {
    final styles = stylesBySongId[id];
    if (styles == null || styles.isEmpty) continue;
    taggedCount++;
    for (final name in {for (final s in styles) labelDisplayName(LabelKind.style, s)}) {
      counts[name] = (counts[name] ?? 0) + 1;
    }
  }
  final ranked = counts.entries.toList()
    ..sort((a, b) => b.value != a.value ? b.value - a.value : a.key.compareTo(b.key));
  final top = ranked.firstOrNull;
  return top != null && top.value * 2 > taggedCount ? top.key : null;
}

String mixReasonText(AppLocalizations l10n, MixReason reason) {
  final style = reason.recentStyle;
  return switch (reason.kind) {
    MixReasonKind.library => l10n.homeMixWhyLibrary,
    MixReasonKind.recentListening =>
      style == null
          ? l10n.homeMixWhyRecent(reason.partOfDay)
          : l10n.homeMixWhyRecentStyle(style, reason.partOfDay),
    MixReasonKind.recentListeningLateNight =>
      style == null ? l10n.homeMixWhyLateNight : l10n.homeMixWhyLateNightStyle(style),
  };
}
