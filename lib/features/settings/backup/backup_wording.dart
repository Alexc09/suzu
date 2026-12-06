import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../core/format/clock_time_format.dart';
import '../../../core/l10n/app_localizations.dart';

/// Bytes per KB in "14 KB".
const int _bytesPerKilobyte = 1024;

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

/// "14 KB", at least 1.
String backupSize(AppLocalizations l10n, int sizeBytes) =>
    l10n.backupSizeKb((sizeBytes / _bytesPerKilobyte).round().clamp(1, 1 << 31));
