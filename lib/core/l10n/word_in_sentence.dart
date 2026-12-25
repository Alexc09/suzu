import 'app_localizations.dart';

/// [label], a word that also stands alone ("Title", "Guitar"), as it is written inside a sentence:
/// "Songs are sorted by title". German keeps the capitals of its nouns.
String wordInSentence(AppLocalizations l10n, String label) =>
    l10n.localeName.split('_').first == 'de' ? label : label.toLowerCase();
