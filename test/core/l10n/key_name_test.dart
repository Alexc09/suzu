import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/key_name.dart';
import 'package:music_player/data/logic/smart_rules.dart';
import 'package:music_player/features/playlists/smart/smart_wording.dart';

void main() {
  String inLanguage(String code, String key) => keyText(lookupAppLocalizations(Locale(code)), key);

  test('a key is named in the language of the app', () {
    expect(inLanguage('en', 'Eb major'), 'E♭ major');
    expect(inLanguage('de', 'F# minor'), 'Fis-Moll');
    expect(inLanguage('de', 'B major'), 'H-Dur');
    expect(inLanguage('fr', 'G minor'), 'Sol mineur');
  });

  test('a rule of a smart playlist names the key like that, and English still finds it', () {
    final wording = SmartWording(lookupAppLocalizations(const Locale('de')), const []);
    expect(wording.valueLabel(SmartField.key, 'Bb minor'), 'B-Moll');
    expect(wording.ruleValue(SmartField.key, 'Bb minor'), 'B-Moll');
    expect(wording.otherNames(SmartField.key, 'Bb minor'), ['Bb minor']);
  });

  test('a key it does not know stays as it is, never another note', () {
    expect(inLanguage('de', 'Db major'), 'Db major');
    expect(inLanguage('de', 'strange'), 'strange');
  });
}
