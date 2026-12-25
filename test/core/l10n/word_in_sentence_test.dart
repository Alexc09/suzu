import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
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
}
