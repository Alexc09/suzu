import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/features/search/search_actions.dart';
import 'package:music_player/features/search/search_lyrics_source.dart';
import 'package:music_player/features/search/search_page.dart';

import '../../core/ui_test_kit.dart';
import '../playlists/playlist_test_kit.dart';
import '../../data/test_kit.dart';
import 'search_test_kit.dart';

/// Search finds a sound mix by the words of its full title, as Home shows it (design
/// tonal-search.js: a Playlists row "Sound mix · N songs"; design review A06).
void main() {
  setUpAll(loadAppFonts);

  for (final query in ['Calm', 'calm exp', 'Experimental']) {
    testWidgets('"$query" finds the mix "Calm Experimental · …"', (tester) async {
      usePhoneWindow(tester);
      final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
      addTearDown(() => closeDatabase(tester, db));
      await tester.runAsync(() => seedLabels(db, songIds));
      // A song one letter away from "calm": the mix matches as typed, so no typo line.
      await tester.runAsync(() => seedSongs(db, [scannedSong(900, title: 'Client call')]));
      await tester.pumpWidget(
        pageApp(
          db,
          const SearchPage(),
          overrides: [
            searchOnTestThread,
            searchFactsOnTestThread,
            searchLyricsSourceProvider.overrideWithValue(const FixedSearchLyrics([])),
            searchActionsProvider.overrideWithValue(
              SearchActions(
                loadSoundMixes: () async => const [
                  SearchListEntry(
                    id: '3',
                    name: 'Calm Experimental · Tone One, Long Tone Three & more',
                    songCount: 35,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);
      await tester.enterText(find.byType(TextField), query);
      await settle(tester);
      expect(find.text('Sound mix · 35 songs'), findsOneWidget);
      expect(find.textContaining('Showing results for'), findsNothing);
    });
  }
}
