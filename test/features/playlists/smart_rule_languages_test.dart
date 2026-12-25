import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/logic/smart_rules.dart';
import 'package:music_player/features/playlists/smart/smart_wording.dart';

void main() {
  const notSad = SmartRule(field: SmartField.mood, op: SmartOp.isNot, values: ['sad']);
  const longer = SmartRule(field: SmartField.length, op: SmartOp.longerThan, number: 180);
  const fast = SmartRule(field: SmartField.bpm, op: SmartOp.orMore, number: 120);

  SmartWording wordingIn(String language) =>
      SmartWording(lookupAppLocalizations(Locale(language)), const []);

  /// The words of [rule] that are drawn in bold.
  String boldWords(SmartWording wording, SmartRule rule) {
    final bold = StringBuffer();
    wording.ruleSpan(rule).visitChildren((span) {
      if (span is TextSpan && span.style?.fontWeight == FontWeight.w700) bold.write(span.text);
      return true;
    });
    return bold.toString();
  }

  test('each language puts name, operator and value in its own order', () {
    const texts = {
      'en': ['Mood is not sad', 'Longer than 3:00', 'BPM 120 or more'],
      'de': ['Stimmung ist nicht traurig', 'Länger als 3:00', 'BPM 120 oder mehr'],
      'ko': ['분위기: 슬픔 제외', '3:00 초과', 'BPM: 120 이상'],
      'ja': ['ムード：悲しい以外', '3:00より長い', 'BPM：120以上'],
      'hi': ['मूड उदास नहीं है', '3:00 से लंबा', 'BPM 120 या ज़्यादा'],
    };
    for (final MapEntry(key: language, value: words) in texts.entries) {
      final wording = wordingIn(language);
      expect([notSad, longer, fast].map(wording.ruleText), words);
    }
  });

  test('the drawn rule says the same in every language, with only the operator in bold', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final wording = wordingIn(locale.languageCode);
      for (final rule in [notSad, longer, fast]) {
        expect(
          wording.ruleSpan(rule).toPlainText(includeSemanticsLabels: false),
          wording.ruleText(rule),
        );
        expect(boldWords(wording, rule), wording.parts(rule).op);
      }
    }
  });
}
