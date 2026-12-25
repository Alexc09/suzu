import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/library/library_providers.dart';
import 'package:music_player/features/library/progression_songs_page.dart';
import 'package:music_player/features/library/song_list_page.dart';
import 'package:music_player/features/library/songs_tab_view_model.dart';
import 'package:music_player/features/styles/label_page.dart';
import 'package:music_player/features/styles/label_picker_sheet.dart';
import 'package:music_player/features/styles/styles_sort_sheet.dart';
import 'package:music_player/features/styles/styles_state.dart';
import 'package:music_player/shared/song_lists/filter_sheet.dart';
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

  for (final kind in SongListKind.values) {
    testWidgets('the page of one ${kind.name}', (tester) async {
      await pumpLayoutApp(tester);
      // The tab loads the groups; waiting for their future here would never end.
      await openTab(tester, LibraryTab.albums);
      final groups = containerOf(tester).read(libraryGroupsProvider).value;
      final group = switch (kind) {
        SongListKind.album => groups!.albums,
        SongListKind.artist => groups!.artists,
        SongListKind.folder => groups!.folders,
      }.first;
      pushSongList(
        tester.element(find.byType(LibraryPage)),
        kind: kind,
        title: group.name,
        group: group,
      );
      await settleLayout(tester);
      expect(find.byType(SongListPage), findsOne);
      await expectLayoutHolds(tester, 'One ${kind.name}');
    });
  }

  for (final (name, key) in const [
    ('style', LabelKey(LabelKind.style, 'Electronic---Drum n Bass')),
    ('language', LabelKey(LabelKind.language, 'pt')),
    ('mood', LabelKey(LabelKind.mood, 'happy')),
  ]) {
    testWidgets('the page of one $name', (tester) async {
      await pumpLayoutApp(tester);
      await openLayout(tester, (context) => openLabelPage(context, key));
      await expectLayoutHolds(tester, 'One $name');
    });
  }

  testWidgets('the songs of one progression', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(
      tester,
      (context) => Navigator.of(context).push(progressionSongsRoute('axis')),
    );
    await expectLayoutHolds(tester, 'One progression');
  });

  for (final (name, open) in <(String, void Function(BuildContext))>[
    ('Filter songs', (context) => showFilterSheet(context, librarySongFilterScope)),
    ('Sort styles', showStylesSortSheet),
    ('Pick labels', showLabelPickerSheet),
  ]) {
    testWidgets(name, (tester) async {
      await pumpLayoutApp(tester);
      await openLayout(tester, open);
      await expectLayoutHolds(tester, name);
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
