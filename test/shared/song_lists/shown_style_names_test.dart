import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/mix_guesses.dart';
import 'package:music_player/data/logic/recent_style.dart';
import 'package:music_player/data/logic/search.dart';
import 'package:music_player/shared/song_lists/style_search_names.dart';

import '../../data/music_map/map_test_kit.dart' show allStyles;

const _indieRock = 'Rock---Indie Rock';

/// The files with screens that may use a style's raw name, because they compare or search with it.
const _mayUseTheRawName = {
  'lib/features/music_map/map_kind_names.dart',
  'lib/shared/song_lists/filter_tag_groups.dart',
  'lib/shared/song_lists/style_search_names.dart',
};

void main() {
  test('screens show style names in sentence case: only these files know the raw name', () {
    final users = {
      for (final folder in ['lib/app', 'lib/features', 'lib/shared'])
        for (final file in Directory(folder).listSync(recursive: true).whereType<File>())
          if (file.path.endsWith('.dart') &&
              file.readAsStringSync().contains(RegExp(r'(short|spelled)StyleName\(')))
            file.path,
    };
    expect(
      users,
      _mayUseTheRawName,
      reason:
          'To show a style use shownStyleName or labelDisplayName. A file that compares or '
          'searches with the raw name is added to the list.',
    );
  });

  test('labels, mix guesses and the recent style are in sentence case', () {
    expect(labelDisplayName(LabelKind.style, _indieRock), 'Indie rock');
    expect(const MixGuess(LabelKind.style, _indieRock, 3).displayName, 'Indie rock');
    expect(
      recentStyleName(
        [1, 2, 3],
        {
          for (final id in [1, 2, 3]) id: {_indieRock},
        },
      ),
      'Indie rock',
    );
  });

  test("a search finds every style by its shown name, the AI's own spelling and in capitals", () {
    final l10n = AppLocalizationsEn();
    final index = SearchIndex([
      for (final style in allStyles)
        SearchItem(
          kind: SearchKind.label,
          key: style,
          text: shownStyleName(style),
          otherNames: styleSearchNames(l10n, style),
        ),
    ]);
    for (final style in allStyles) {
      for (final typed in [
        shownStyleName(style),
        shortStyleName(style),
        shortStyleName(style).toUpperCase(),
      ]) {
        expect(
          index.search(typed).map((hit) => hit.item.key),
          contains(style),
          reason: '"$typed" for $style',
        );
      }
    }
  });
}
