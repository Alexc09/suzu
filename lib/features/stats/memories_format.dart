import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../data/logic/memory_periods.dart';

/// "9 hours" (whole hours, rounded), or "40 minutes" under one hour.
String memoryTimeText(AppLocalizations l10n, int listeningMs) {
  final minutes = (listeningMs / Duration.millisecondsPerMinute).round();
  return minutes < Duration.minutesPerHour
      ? l10n.memoriesMinutes(minutes)
      : l10n.memoriesHours((minutes / Duration.minutesPerHour).round());
}

/// "Sat, Nov 28", in the app's language.
String memoryWeekdayDate(BuildContext context, DateTime day) =>
    DateFormat.MMMEd(_locale(context)).format(day);

/// "Sat, Dec 6, 2025".
String memoryFullDate(BuildContext context, DateTime day) =>
    DateFormat.yMMMEd(_locale(context)).format(day);

/// "Nov 28", with the year when it is not that of [today].
String memoryShortDate(BuildContext context, DateTime day, {required DateTime today}) {
  final local = day.toLocal();
  final locale = _locale(context);
  final format = local.year == today.year ? DateFormat.MMMd(locale) : DateFormat.yMMMd(locale);
  return format.format(local);
}

/// The two ends of a page's title row. [listeningMs] is null while the page loads.
({String title, String? time}) memoryPageHeading(
  BuildContext context,
  MemoryPeriod period, {
  required DateTime today,
  required int? listeningMs,
}) {
  final l10n = AppLocalizations.of(context);
  final time = listeningMs == null ? null : memoryTimeText(l10n, listeningMs);
  final isCurrent = period.contains(today);
  if (period.span == MemorySpan.month) {
    return (
      // Many languages write months with a small letter, but not at the start of a title.
      title: toBeginningOfSentenceCase(
        DateFormat.yMMMM(_locale(context)).format(period.firstDay),
        _locale(context),
      ),
      time: time != null && isCurrent ? l10n.memoriesSoFar(time) : time,
    );
  }
  final dates = l10n.memoriesDates(
    memoryShortDate(context, period.firstDay, today: today),
    memoryShortDate(context, period.lastDay, today: today),
  );
  final isLast = MemoryPeriod.weekOf(today).previous == period;
  if (!isCurrent && !isLast) return (title: dates, time: time);
  return (
    title: isCurrent ? l10n.memoriesThisWeek : l10n.memoriesLastWeek,
    time: time == null ? dates : l10n.memoriesDatesAndTime(dates, time),
  );
}

String _locale(BuildContext context) => Localizations.localeOf(context).toString();
