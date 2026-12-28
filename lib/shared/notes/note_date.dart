import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// "Nov 28", with the year when it is not the one of [now].
String noteDay(BuildContext context, DateTime writtenAt, DateTime now) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final format = writtenAt.year == now.year ? DateFormat.MMMd(locale) : DateFormat.yMMMd(locale);
  return format.format(writtenAt);
}

/// "November 28, 2026".
String noteDate(BuildContext context, DateTime writtenAt) =>
    DateFormat.yMMMMd(Localizations.localeOf(context).toLanguageTag()).format(writtenAt);
