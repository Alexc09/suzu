import 'package:intl/number_symbols_data.dart';

/// What stands before the tenths in the app's language: "1.5" or "1,5". [localeName] is
/// `AppLocalizations.localeName`.
String decimalSign(String localeName) => numberFormatSymbols[localeName]?.DECIMAL_SEP ?? '.';
