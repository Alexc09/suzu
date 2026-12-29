import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../core/format/clock_time_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../data/backup/backup_service.dart' show AddedResults, RestoreOutcome;

/// Bytes per KB in "14 KB".
const int _bytesPerKilobyte = 1024;
const int _kilobytesPerMegabyte = 1024;
const int _kilobytesPerGigabyte = 1024 * _kilobytesPerMegabyte;

/// When a backup was made, like the design: "Today, 09:30", "Yesterday, 03:00", "28 Nov, 03:00".
/// The time follows the phone's 12/24-hour setting ("Today, 9:30 AM"), like every other time
/// in the app (review R2-F06). [isInSentence] gives "today, 09:30" for "From today, 09:30 · …".
String backupWhen(
  BuildContext context,
  DateTime madeAt,
  DateTime now, {
  bool isInSentence = false,
}) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final made = madeAt.toLocal();
  final time = formatClockTime(context, made);
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(made.year, made.month, made.day)).inDays;
  return switch (days) {
    0 => isInSentence ? l10n.backupWhenTodayInSentence(time) : l10n.backupWhenToday(time),
    1 => isInSentence ? l10n.backupWhenYesterdayInSentence(time) : l10n.backupWhenYesterday(time),
    _ => l10n.backupWhenDay(DateFormat.MMMd(locale).format(made), time),
  };
}

/// "14 KB", at least 1; from 1 MB on "3.9 MB", from 1 GB on "4.2 GB".
String backupSize(AppLocalizations l10n, int sizeBytes) {
  final kilobytes = (sizeBytes / _bytesPerKilobyte).round();
  if (kilobytes < _kilobytesPerMegabyte) return l10n.backupSizeKb(max(1, kilobytes));
  final format = NumberFormat('0.0', l10n.localeName);
  return kilobytes < _kilobytesPerGigabyte
      ? l10n.backupSizeMb(format.format(kilobytes / _kilobytesPerMegabyte))
      : l10n.backupSizeGb(format.format(kilobytes / _kilobytesPerGigabyte));
}

/// The message after "Undo restore".
String restoreUndoneMessage(AppLocalizations l10n, RestoreOutcome outcome) =>
    switch ((outcome.addedAnalysisMediaStoreIds.isNotEmpty, outcome.addedChordSongs > 0)) {
      (true, true) => l10n.backupUndoneAnalysisAndChordsStaySnack,
      (true, false) => l10n.backupUndoneAnalysisStaysSnack,
      (false, true) => l10n.backupUndoneChordsStaySnack,
      (false, false) => l10n.backupUndoneSnack,
    };

/// The message after "Add results from your computer?".
String addedResultsMessage(AppLocalizations l10n, AddedResults added) =>
    switch ((added.analysisMediaStoreIds.length, added.chordSongs)) {
      (0, 0) => l10n.backupResultsNothingToAddSnack,
      (final analysis, 0) => l10n.backupResultsAddedAnalysisSnack(analysis),
      (0, final chords) => l10n.backupResultsAddedChordsSnack(chords),
      (final analysis, final chords) => l10n.backupResultsAddedBothSnack(analysis, chords),
    };
