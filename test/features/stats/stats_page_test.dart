import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/play_history_repository.dart';
import 'package:music_player/features/stats/stats_library.dart';
import 'package:music_player/features/stats/stats_library_cards.dart';
import 'package:music_player/features/stats/stats_listening_cards.dart';
import 'package:music_player/features/stats/stats_page.dart';
import 'package:music_player/features/stats/stats_seams.dart';
import 'package:music_player/features/stats/stats_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

typedef _PlayCall = ({List<int> songIds, String listName, int startIndex, ListSource source});

StatsSong _song(int id, String title, int plays, {String artist = 'Made-up Band'}) =>
    StatsSong(id: id, mediaStoreId: 1000 + id, title: title, artist: artist, playCount: plays);

final _month = StatsListening(
  // Oldest first: 3 weeks ago … this week.
  playedMsPerWeek: const [1260000, 3900000, 0, 5400000],
  mostPlayed: [
    _song(1, 'Paper Kites Fly', 23),
    _song(2, 'Lantern Road', 19),
    _song(3, 'Glass Harbour', 1, artist: ''),
  ],
  topArtists: const [ArtistPlayCount('Made-up Band', 42), ArtistPlayCount('Solo Singer', 7)],
);

const _empty = StatsListening(playedMsPerWeek: [0, 0, 0, 0], mostPlayed: [], topArtists: []);

const _library = StatsLibrary(
  songCount: 646,
  analysedCount: 600,
  vocalsCount: 412,
  instrumentalCount: 188,
  topStyles: [(name: 'K-pop', songCount: 120), (name: 'Trance', songCount: 60)],
  topLanguages: [(name: 'Korean', songCount: 130)],
);

void main() {
  setUpAll(loadAppFonts);

  Widget page(
    StatsListening listening, {
    List<_PlayCall>? plays,
    Brightness brightness = Brightness.light,
    double textScale = 1,

    /// Null keeps Your library loading (hidden), so the Listening tests see Listening at the top.
    StatsLibrary? library,
    bool isAiOn = true,
  }) => ProviderScope(
    overrides: [
      statsListeningProvider.overrideWith((ref) async => listening),
      statsLibraryProvider.overrideWith(
        (ref) => library == null ? Completer<StatsLibrary>().future : Future.value(library),
      ),
      aiEnabledProvider.overrideWithValue(isAiOn),
      statsPlaySongsProvider.overrideWithValue(
        (songIds, {required listName, startIndex = 0, source = ListSource.other}) => plays?.add((
          songIds: songIds,
          listName: listName,
          startIndex: startIndex,
          source: source,
        )),
      ),
      libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
    ],
    child: themedApp(const StatsPage(), brightness: brightness, textScale: textScale),
  );

  for (final variant in themeVariants) {
    testWidgets('Listening shows time, songs and artists (${variant.name})', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        page(_month, brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle();
      // Only the bar title: the page has no big heading under it.
      expect(find.text('Your stats'), findsOneWidget);
      expect(find.byType(LargePageTitle), findsNothing);
      expect(find.text('Listening'), findsOneWidget);
      expect(find.text('Listening time'), findsOneWidget);
      expect(find.text('Last 4 weeks'), findsOneWidget);
      // 21 + 65 + 0 + 90 minutes.
      expect(find.text('2 h 56 min'), findsOneWidget);
      expect(find.text('1 h 30 min'), findsOneWidget);
      expect(find.text('0 min'), findsOneWidget);
      for (final label in ['3 weeks ago', '2 weeks ago', 'Last week', 'This week']) {
        expect(find.text(label), findsOneWidget);
      }
      await tester.scrollUntilVisible(find.text('Solo Singer'), 200);
      expect(find.text('Most played songs'), findsOneWidget);
      expect(find.text('23 plays'), findsOneWidget);
      expect(find.text('1 play'), findsOneWidget);
      expect(find.text('Unknown artist'), findsOneWidget);
      expect(find.text('Top artists'), findsOneWidget);
      expect(find.text('42 plays'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the bars follow the weeks, oldest on the left', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(page(_month));
    await tester.pumpAndSettle();
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('This week: 1 h 30 min'), findsOneWidget);
    expect(find.bySemanticsLabel('Last week: 0 min'), findsOneWidget);
    final x = [
      for (final label in ['3 weeks ago', '2 weeks ago', 'Last week', 'This week'])
        tester.getCenter(find.text(label)).dx,
    ];
    expect(x, orderedEquals([...x]..sort()));
    semantics.dispose();
  });

  testWidgets('tapping a most played song plays the list from it', (tester) async {
    usePhoneWindow(tester);
    final plays = <_PlayCall>[];
    await tester.pumpWidget(page(_month, plays: plays));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Lantern Road'), 200);
    await tester.tap(find.text('Lantern Road'));
    expect(plays.single.songIds, [1, 2, 3]);
    expect(plays.single.startIndex, 1);
    expect(plays.single.listName, 'Most played songs');
    expect(plays.single.source, ListSource.mostPlayed, reason: 'names it in shuffle');
  });

  for (final variant in themeVariants) {
    testWidgets('with no plays it shows the design\'s empty card (${variant.name})', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        page(_empty, brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle();
      expect(find.text('Most played, top artists, time per week'), findsOneWidget);
      expect(find.text('Starts counting from your first play.'), findsOneWidget);
      expect(find.text('Listening time'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  test('listening time reads in whole minutes, with hours from 60 minutes', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(listeningTimeText(l10n, 0), '0 min');
    expect(listeningTimeText(l10n, 29999), '0 min');
    expect(listeningTimeText(l10n, 45 * 60000), '45 min');
    expect(listeningTimeText(l10n, 60 * 60000), '1 h 0 min');
    expect(listeningTimeText(l10n, 252 * 60000), '4 h 12 min');
  });

  testWidgets('real plays in the database reach the page', (tester) async {
    usePhoneWindow(tester);
    final db = inMemoryDatabase();
    addTearDown(db.close);
    final clock = FixedClock(DateTime(2026, 3, 29, 12));
    late List<int> ids;
    await tester.runAsync(() async {
      ids = await seedSongs(db, [scannedSong(1, title: 'Tin Garden'), scannedSong(2)]);
      await seedPlay(db, ids[0], clock.now.subtract(const Duration(days: 1)));
      await seedPlay(db, ids[0], clock.now.subtract(const Duration(days: 9)));
      // Skipped after 3 s: listening time, but not a play.
      await seedPlay(db, ids[1], clock.now.subtract(const Duration(days: 2)), playedMs: 3000);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(clock.asClock),
          libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        ],
        child: themedApp(const StatsPage()),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    // 3 min + 3 s this week, 3 min last week.
    expect(find.text('6 min'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Tin Garden'), 200);
    expect(find.text('2 plays'), findsWidgets);
    expect(find.text('Song 2'), findsNothing);
  });

  group('Your library', () {
    final pageScroll = find.byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );

    for (final variant in themeVariants) {
      testWidgets('total, vocals, styles and languages (${variant.name})', (tester) async {
        usePhoneWindow(tester);
        await tester.pumpWidget(
          page(
            _month,
            library: _library,
            brightness: variant.brightness,
            textScale: variant.textScale,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Your library'), findsOneWidget);
        expect(find.text('646'), findsOneWidget);
        expect(find.text('songs on this phone'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('Korean'), 200, scrollable: pageScroll.first);
        expect(find.text('Vocals and instrumental'), findsOneWidget);
        // Both parts of the split bar are drawn 14 dp high (design review A01: they were 0).
        final parts = find.descendant(
          of: find.byType(VocalsSplitCard),
          matching: find.byType(ColoredBox),
        );
        expect(parts, findsNWidgets(2));
        for (final part in parts.evaluate()) {
          expect(tester.getSize(find.byWidget(part.widget)).height, 14);
        }
        expect(find.text('K-pop'), findsOneWidget);
        expect(find.text('Top languages sung'), findsOneWidget);
        // 600 of 646 songs analysed: the AI cards say "So far".
        expect(find.text('So far'), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('no "So far" once every song is analysed', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        page(
          _month,
          library: const StatsLibrary(
            songCount: 10,
            analysedCount: 10,
            vocalsCount: 6,
            instrumentalCount: 4,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Top languages sung'),
        200,
        scrollable: pageScroll.first,
      );
      expect(find.text('So far'), findsNothing);
      expect(find.text('No songs analysed yet.'), findsNWidgets(2));
    });

    testWidgets('AI off: only the song total shows', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(page(_month, library: _library, isAiOn: false));
      await tester.pumpAndSettle();
      expect(find.text('646'), findsOneWidget);
      expect(find.text('Vocals and instrumental'), findsNothing);
      expect(find.text('Top styles'), findsNothing);
      expect(find.text('Top languages sung'), findsNothing);
    });
  });
}
