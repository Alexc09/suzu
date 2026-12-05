import 'dart:ui';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/language_name.dart';
import '../../data/logic/text_fold.dart';

/// The app's own languages: one per ARB file in lib/core/l10n. Adding an ARB file (with its
/// `appLanguageOwnName`) adds a row to Settings › Look › App language.
List<Locale> get appLanguages => AppLocalizations.supportedLocales;

/// The language picked in Settings, or null to follow the phone. A saved tag the app no longer
/// has follows the phone too.
Locale? pickedAppLanguage(String? languageTag) => languageTag == null
    ? null
    : appLanguages
          .where((locale) => locale.toLanguageTag() == languageTag)
          .firstOrNull;

/// The language the app shows when it follows the phone: the first of the phone's languages
/// the app has, else the app's first language (English).
Locale phoneAppLanguage(List<Locale> phoneLanguages) {
  for (final phone in phoneLanguages) {
    final match = appLanguages
        .where((locale) => locale.languageCode == phone.languageCode)
        .firstOrNull;
    if (match != null) return match;
  }
  return appLanguages.first;
}

/// A language's name in itself ("Deutsch", "日本語"), from its own ARB file.
String ownLanguageName(Locale locale) =>
    lookupAppLocalizations(locale).appLanguageOwnName;

/// A language's name in the language the app shows now ("German").
String shownLanguageName(Locale locale, AppLocalizations l10n) =>
    languageName(locale.languageCode, l10n);

/// The languages whose own or shown name matches [query]: word starts first, then matches
/// inside a word; accents and case are ignored. An empty query keeps every language.
List<Locale> matchingAppLanguages(String query, AppLocalizations l10n) {
  final folded = foldForSearch(query.trim());
  if (folded.isEmpty) return appLanguages;
  final wordStarts = <Locale>[];
  final inside = <Locale>[];
  for (final locale in appLanguages) {
    final names = foldForSearch(
      '${ownLanguageName(locale)} ${shownLanguageName(locale, l10n)}',
    );
    if (names.split(_wordBreak).any((word) => word.startsWith(folded))) {
      wordStarts.add(locale);
    } else if (names.contains(folded)) {
      inside.add(locale);
    }
  }
  return [...wordStarts, ...inside];
}

final RegExp _wordBreak = RegExp(r'[\s()]+');
