import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/l10n/genre_name.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/features/search/search_block_words.dart';
import 'package:music_player/features/search/search_blocks.dart';
import 'package:music_player/features/styles/label_row.dart';
import 'package:music_player/features/styles/styles_state.dart';

class _TranslatedL10n extends AppLocalizationsEn {
  @override
  String get languageJa => 'Japanisch';

  @override
  String get genreClassical => 'Klassik';
}

void main() {
  test('names of sung languages and genres are in the language of the app', () {
    final l10n = _TranslatedL10n();
    expect(labelName(l10n, const LabelKey(LabelKind.language, 'ja')), 'Japanisch');
    expect(l10n.searchBlockName(const SearchBlockKey(SearchBlockKind.language, 'ja')), 'Japanisch');
    expect(genreName(l10n, 'Classical'), 'Klassik');
  });

  test('sung languages with as many songs are in the order of the names shown', () {
    final german = lookupAppLocalizations(const Locale('de'));
    String nameOf(LabelKey key) => labelName(german, key);
    final sorted = sortByCount([
      for (final language in ['fr', 'de', 'el', 'hu', 'ja', 'ko', 'es'])
        LabelWithCount(LabelKey(LabelKind.language, language), language == 'ko' ? 9 : 2),
    ], nameOf: nameOf);
    expect(sorted.map((label) => nameOf(label.key)), [
      'Koreanisch',
      'Deutsch',
      'Französisch',
      'Griechisch',
      'Japanisch',
      'Spanisch',
      'Ungarisch',
    ]);
  });
}
