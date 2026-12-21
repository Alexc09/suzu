import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/features/search/search_filter_row.dart';
import 'package:music_player/features/search/search_lyrics_source.dart';
import 'package:music_player/features/search/search_page.dart';
import 'package:music_player/features/search/search_result_rows.dart';

import '../../core/ui_test_kit.dart';
import '../playlists/playlist_test_kit.dart';
import 'search_test_kit.dart';

/// Typing on Search builds the results again, not the field and the filter row under the top bar
/// (phone trace 2026-12-21: opening Search and typing a letter took 20-40 ms of UI-thread work a
/// frame).
void main() {
  setUpAll(loadAppFonts);

  testWidgets('a new letter or new results do not build the filter row again', (tester) async {
    usePhoneWindow(tester);
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    await tester.runAsync(() => seedLabels(db, songIds));
    addTearDown(() => closeDatabase(tester, db));
    await tester.pumpWidget(
      pageApp(
        db,
        const SearchPage(),
        overrides: [
          searchOnTestThread,
          searchFactsOnTestThread,
          searchLyricsSourceProvider.overrideWithValue(const FixedSearchLyrics([])),
        ],
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(find.byType(SearchFilterRow), findsOneWidget);

    final rebuilt = <Type>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget.runtimeType);
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    for (final query in ['l', 'la', 'lan', 'lant']) {
      await tester.enterText(find.byType(TextField), query);
      await settle(tester);
    }
    debugOnRebuildDirtyWidget = null;
    expect(find.byType(SearchResultTile), findsWidgets);
    expect(rebuilt, contains(SearchResultTile));
    expect(rebuilt, isNot(contains(SearchFilterRow)));
  });
}
