import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/shared/song_lists/sort_sheet.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// Library's tabs, the pages they open and their sheets hold their words in every language, at
/// normal and at large text.
void main() {
  setUpAll(loadAppFonts);

  Future<void> openTab(WidgetTester tester, LibraryTab tab) async {
    containerOf(tester).read(libraryTabRequestProvider.notifier).request(tab);
    await tapLayout(
      tester,
      find.descendant(of: find.byType(AppBottomNav), matching: find.text('Library')),
    );
  }

  for (final tab in LibraryTab.values.where((tab) => tab != LibraryTab.songs)) {
    testWidgets('Library, ${tab.name}', (tester) async {
      await pumpLayoutApp(tester);
      await openTab(tester, tab);
      await expectLayoutHolds(tester, 'Library ${tab.name}');
    });
  }

  testWidgets('Sort songs', (tester) async {
    await pumpLayoutApp(tester);
    await tapLayout(
      tester,
      find.descendant(of: find.byType(AppBottomNav), matching: find.text('Library')),
    );
    await tapLayout(tester, find.byType(SongSortButton).first);
    expect(find.byType(SortSheet), findsOne);
    await expectLayoutHolds(tester, 'Sort songs');
  });
}
