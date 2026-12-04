import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/l10n/language_name.dart';
import 'package:music_player/data/logic/whisper_languages.dart';

void main() {
  final l10n = AppLocalizationsEn();

  test('the languages found in the library have English names', () {
    const inUse = {
      'ja': 'Japanese', 'ko': 'Korean', 'en': 'English', 'zh': 'Chinese', //
      'la': 'Latin', 'es': 'Spanish', 'de': 'German', 'fr': 'French',
      'it': 'Italian', 'pt': 'Portuguese', 'vi': 'Vietnamese', 'pl': 'Polish',
      'km': 'Khmer', 'sn': 'Shona', 'jw': 'Javanese', 'si': 'Sinhala',
      'cy': 'Welsh', 'yue': 'Cantonese',
    };
    for (final MapEntry(key: code, value: name) in inUse.entries) {
      expect(languageName(code, l10n), name, reason: code);
    }
  });

  test('every code the AI can give has its own name, not the fallback', () {
    for (final MapEntry(key: code, value: englishName) in whisperLanguageNames.entries) {
      expect(languageName(code, l10n), englishName, reason: code);
    }
  });

  test('an unknown code says it is a language code', () {
    expect(languageName('xx', l10n), 'Language code xx');
  });
}
