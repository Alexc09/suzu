import 'app_localizations.dart';
import 'language_name.dart';

/// [label], a word that also stands alone ("Title", "Guitar"), as it is written inside a sentence:
/// "Songs are sorted by title". German keeps the capitals of its nouns.
String wordInSentence(AppLocalizations l10n, String label) =>
    _languageOf(l10n) == 'de' ? label : label.toLowerCase();

/// The app languages that write the name of a language with a small first letter: "cantadas en
/// japonés". English, German and Indonesian write it with a capital; the others have none.
const Set<String> _smallLanguageNames = {'es', 'fr', 'pt', 'ru'};

/// The name of the sung language [code] as it is written inside a sentence.
String languageNameInSentence(String code, AppLocalizations l10n) =>
    languageWordInSentence(l10n, languageName(code, l10n));

/// [name], a language's name as it stands alone ("Japonés"), as it is written inside a sentence.
String languageWordInSentence(AppLocalizations l10n, String name) =>
    _smallLanguageNames.contains(_languageOf(l10n)) && name.isNotEmpty
    ? name[0].toLowerCase() + name.substring(1)
    : name;

/// A text of several sentences that names the sung language [code] more than once ([textWith] gets
/// the name): small inside a sentence, with its capital where a sentence starts with it.
String sentencesWithLanguage(
  AppLocalizations l10n,
  String code,
  String Function(String language) textWith,
) {
  final inside = languageNameInSentence(code, l10n);
  return textWith(inside).replaceAll('. $inside', '. ${languageName(code, l10n)}');
}

/// Finished sentences one after the other. Chinese and Japanese put no space after "。".
String joinSentences(AppLocalizations l10n, Iterable<String> sentences) =>
    sentences.join(const {'zh', 'ja'}.contains(_languageOf(l10n)) ? '' : ' ');

/// Spanish "y" is "e" before the sound of "i": "acústicas e instrumentales". English names with a
/// spoken h or a "hai" ("Hip Hop", "Highlife") and "hie-" keep the "y".
final RegExp _spanishAndBeforeI = RegExp(
  '${_wordStart}y (?=\\(?(?:[ií]|h[ií](?![aeo]|p|gh|[- ])))',
  caseSensitive: false,
);

/// Spanish "o" is "u" before the sound of "o": "piano u órgano". English names with a spoken h
/// ("House", "Honky Tonk", "Horrorcore") keep the "o".
final RegExp _spanishOrBeforeO = RegExp(
  '${_wordStart}o (?=\\(?(?:[oó]|h[oó](?!use|nky|rrorcore)))',
  caseSensitive: false,
);

/// Not inside a word: "\b" sees the start of a word after "í", as in "frío".
const String _wordStart = r'(?<![\wáéíóúüñ])';

/// [text] with the "and" and the "or" that fit the word after them.
String withFittingAndOr(AppLocalizations l10n, String text) => _languageOf(l10n) == 'es'
    ? text.replaceAll(_spanishAndBeforeI, 'e ').replaceAll(_spanishOrBeforeO, 'u ')
    : text;

String _languageOf(AppLocalizations l10n) => l10n.localeName.split('_').first;
