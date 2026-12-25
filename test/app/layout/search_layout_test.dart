import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/navigation/shell_routes.dart';
import 'package:music_player/features/search/search_blocks.dart';
import 'package:music_player/features/search/search_filter_row.dart';
import 'package:music_player/features/search/search_page.dart';
import 'package:music_player/features/search/search_view_model.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// Search with results, with none, with blocks and with its lists holds its words in every
/// language, at normal and at large text.
void main() {
  setUpAll(loadAppFonts);

  Future<void> openSearch(WidgetTester tester) =>
      openLayout(tester, (context) => Navigator.of(context).pushNamed(ShellRoutes.search));

  /// Search starts anew in another language, so the words are typed again.
  Future<void> type(WidgetTester tester, String words) async {
    final field = find.descendant(of: find.byType(SearchPage), matching: find.byType(TextField));
    await tester.enterText(field, '');
    await tester.enterText(field, words);
    await settleLayout(tester);
  }

  for (final (name, words) in [('results', 'made'), ('typo', 'maed-up'), ('nothing', 'zzqqxx')]) {
    testWidgets('Search, $name', (tester) async {
      await pumpLayoutApp(tester);
      await openSearch(tester);
      await expectLayoutHolds(tester, 'Search $name', before: () => type(tester, words));
    });
  }

  SearchViewModel viewModelOf(WidgetTester tester) => containerOf(tester).read(
    searchViewModelProvider(
      AppLocalizations.of(tester.element(find.byType(SearchPage))).playlistsFavourites,
    ).notifier,
  );

  for (final (name, blocks) in const [
    (
      'two blocks',
      [
        SearchBlockKey(SearchBlockKind.style, 'Pop---K-pop'),
        SearchBlockKey(SearchBlockKind.language, 'ko'),
      ],
    ),
    (
      'blocks without songs',
      [
        SearchBlockKey(SearchBlockKind.style, 'Electronic---Drum n Bass'),
        SearchBlockKey(SearchBlockKind.language, 'ko'),
        SearchBlockKey.vocals,
      ],
    ),
  ]) {
    testWidgets('Search, $name', (tester) async {
      await pumpLayoutApp(tester);
      await openSearch(tester);
      await expectLayoutHolds(
        tester,
        'Search $name',
        before: () async {
          final viewModel = viewModelOf(tester)..clearBlocks();
          blocks.forEach(viewModel.addBlock);
          await settleLayout(tester);
        },
      );
    });
  }

  for (final kind in SearchBlockKind.values) {
    testWidgets('Search, the list of ${kind.name}', (tester) async {
      await pumpLayoutApp(tester);
      await openSearch(tester);
      tester.widget<SearchFilterRow>(find.byType(SearchFilterRow)).onOpen(kind);
      await settleLayout(tester);
      await expectLayoutHolds(tester, 'Search list ${kind.name}');
    });
  }
}
