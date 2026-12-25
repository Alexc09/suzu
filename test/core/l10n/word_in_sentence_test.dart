import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/l10n/word_in_sentence.dart';

/// English texts under the name of another language.
class _NamedL10n extends AppLocalizationsEn {
  _NamedL10n(Locale locale) : super(locale.toString());
}

void main() {
  test('a label is written small inside a sentence, but a German noun keeps its capital', () {
    expect(wordInSentence(AppLocalizationsEn(), 'Guitar'), 'guitar');
    expect(wordInSentence(_NamedL10n(const Locale('ru')), 'Гитара'), 'гитара');
    expect(wordInSentence(_NamedL10n(const Locale('de')), 'Gitarre'), 'Gitarre');
    expect(wordInSentence(_NamedL10n(const Locale('de', 'AT')), 'Gitarre'), 'Gitarre');
  });

  AppLocalizations wordsIn(String language) => lookupAppLocalizations(Locale(language));

  test('the name of a sung language is small inside es, fr, pt and ru sentences only', () {
    const names = {
      'es': 'japonés',
      'fr': 'japonais',
      'pt': 'japonês',
      'ru': 'японский',
      'de': 'Japanisch',
      'id': 'Jepang',
      'en': 'Japanese',
    };
    for (final MapEntry(key: language, value: name) in names.entries) {
      expect(languageNameInSentence('ja', wordsIn(language)), name);
    }
  });

  test('the name has its capital where a sentence starts with it', () {
    final french = wordsIn('fr');
    final text = sentencesWithLanguage(
      french,
      'ja',
      (name) => french.tagFixSimilarLanguage(2, name),
    );
    expect(text, contains('tagués japonais. Japonais en sera'));
  });

  test('Spanish "y" becomes "e" before the sound of "i"', () {
    final spanish = wordsIn('es');
    expect(withFittingAndOr(spanish, 'acústicas y instrumentales'), 'acústicas e instrumentales');
    expect(
      withFittingAndOr(spanish, 'J-pop, y (Indie pop o K-pop)'),
      'J-pop, e (Indie pop o K-pop)',
    );
    expect(withFittingAndOr(spanish, 'Rock y Hip Hop'), 'Rock y Hip Hop');
    expect(withFittingAndOr(spanish, 'Rock y Jazz'), 'Rock y Jazz');
    expect(withFittingAndOr(wordsIn('pt'), 'a y i'), 'a y i');
  });

  test('Spanish "o" becomes "u" before the sound of "o"', () {
    final spanish = wordsIn('es');
    expect(withFittingAndOr(spanish, 'con piano o órgano'), 'con piano u órgano');
    expect(withFittingAndOr(spanish, 'Rock o (Opera y Jazz)'), 'Rock u (Opera y Jazz)');
    expect(withFittingAndOr(spanish, 'ayer o hoy'), 'ayer u hoy');
    expect(withFittingAndOr(spanish, 'Techno o House'), 'Techno o House');
    expect(withFittingAndOr(spanish, 'Pop o Rock'), 'Pop o Rock');
    expect(withFittingAndOr(spanish, 'frío órgano'), 'frío órgano');
    expect(withFittingAndOr(wordsIn('pt'), 'piano o órgano'), 'piano o órgano');
  });

  test('sentences follow each other without a space in Chinese and Japanese only', () {
    expect(joinSentences(wordsIn('ja'), ['一。', '二。']), '一。二。');
    expect(joinSentences(wordsIn('zh'), ['一。', '二。']), '一。二。');
    expect(joinSentences(wordsIn('ko'), ['하나.', '둘.']), '하나. 둘.');
  });
}
