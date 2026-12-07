import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../core/format/clock_time_format.dart';
import '../../core/l10n/app_localizations.dart';

/// "4 h 12 min", "2 h" or "45 min" (whole minutes, rounded).
String listeningTimeText(AppLocalizations l10n, int playedMs) {
  final minutes = (playedMs / Duration.millisecondsPerMinute).round();
  final hours = minutes ~/ Duration.minutesPerHour;
  final rest = minutes % Duration.minutesPerHour;
  if (hours == 0) return l10n.statsMinutes(rest);
  return rest == 0 ? l10n.statsHours(hours) : l10n.statsHoursMinutes(hours, rest);
}

/// The full hour [hour] (0 to 24) as the phone's clock shows it: "21:00" or "9:00 PM".
String fullHourText(BuildContext context, int hour) =>
    formatClockTime(context, DateTime(2000, 1, 1, hour % Duration.hoursPerDay));

/// "Monday"; [index] 0 is Monday.
String weekdayName(BuildContext context, int index) => _weekday(context, index, DateFormat.EEEE);

/// "Mon"; [index] 0 is Monday.
String shortWeekdayName(BuildContext context, int index) => _weekday(context, index, DateFormat.E);

String _weekday(BuildContext context, int index, DateFormat Function(String) format) {
  const aMonday = 1; // 1 January 2001
  final locale = Localizations.localeOf(context).toString();
  return format(locale).format(DateTime(2001, 1, aMonday + index));
}

/// The part of the day with the most of [msPerHour]: "Evenings are when you listen most."
String partOfDaySentence(AppLocalizations l10n, List<int> msPerHour) {
  final parts = [
    (from: 5, to: 12, sentence: l10n.statsMornings),
    (from: 12, to: 17, sentence: l10n.statsAfternoons),
    (from: 17, to: 22, sentence: l10n.statsEvenings),
    (from: 22, to: 29, sentence: l10n.statsLateNights),
  ];
  var best = parts.first;
  var bestMs = -1;
  for (final part in parts) {
    var ms = 0;
    for (var hour = part.from; hour < part.to; hour++) {
      ms += msPerHour[hour % Duration.hoursPerDay];
    }
    if (ms > bestMs) (best, bestMs) = (part, ms);
  }
  return best.sentence;
}
