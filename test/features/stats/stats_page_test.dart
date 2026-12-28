import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';
import 'package:music_player/data/logic/listening_table.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/play_history_repository.dart';
import 'package:music_player/data/song_note_providers.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/features/stats/memories_view_model.dart';
import 'package:music_player/features/stats/stats_column_chart.dart';
import 'package:music_player/features/stats/stats_format.dart';
import 'package:music_player/features/stats/stats_library.dart';
import 'package:music_player/features/stats/stats_library_cards.dart';
import 'package:music_player/features/stats/stats_listening_cards.dart';
import 'package:music_player/features/stats/stats_listening_pictures.dart';
import 'package:music_player/features/stats/stats_page.dart';
import 'package:music_player/features/stats/stats_seams.dart';
import 'package:music_player/features/stats/stats_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'memories_test_kit.dart';

typedef _PlayCall = ({List<int> songIds, String listName, int startIndex, ListSource source});

StatsSong _song(int id, String title, int plays, {String artist = 'Made-up Band'}) =>
    StatsSong(id: id, mediaStoreId: 1000 + id, title: title, artist: artist, playCount: plays);

/// Sunday, so the last 7 days run Monday to Sunday.
final _today = DateTime(2026, 3, 29, 12);

ListeningTable _table(List<ListeningSpan> spans) =>
    ListeningTable.of(spans, now: _today, dayCount: 28);

ListeningSpan _span(int daysAgo, int hour, int minutes) => (
  startedAt: DateTime(2026, 3, 29 - daysAgo, hour),
  playedMs: minutes * Duration.millisecondsPerMinute,
);

final _songs = [
  _song(1, 'Paper Kites Fly', 23),
  _song(2, 'Lantern Road', 19),
  _song(3, 'Glass Harbour', 1, artist: ''),
];

final _month = StatsListening(
  table: _table([_span(22, 9, 21), _span(15, 21, 65), _span(2, 21, 60), _span(1, 8, 30)]),
  mostPlayed: _songs,
  topArtists: const [ArtistPlayCount('Made-up Band', 42), ArtistPlayCount('Solo Singer', 7)],
  topArtistSong: _songs.first,
);

final _monthWithFourArtists = StatsListening(
  table: _month.table,
  mostPlayed: _songs,
  topArtists: const [
    ArtistPlayCount('Made-up Band', 42),
    ArtistPlayCount('Solo Singer', 7),
    ArtistPlayCount('Third Artist', 6),
    ArtistPlayCount('Fourth Artist', 5),
  ],
  topArtistSong: _songs.first,
);

final _week = StatsListening(
  table: _table([_span(2, 21, 60), _span(1, 8, 45)]),
  mostPlayed: [_song(1, 'Paper Kites Fly', 1)],
  topArtists: const [ArtistPlayCount('Made-up Band', 2), ArtistPlayCount('Solo Singer', 2)],
);

final _empty = StatsListening(
  table: _table([]),
  mostPlayed: const [],
  topArtists: const [],
  hasPlays: false,
);

const _library = StatsLibrary(
  songCount: 646,
  analysedCount: 600,
  vocalsCount: 412,
  instrumentalCount: 188,
  topStyles: [(name: 'K-pop', songCount: 120), (name: 'Trance', songCount: 60)],
  moods: [
    FamilyLabelCount(TagFamily.mood, 'happy', 301),
    FamilyLabelCount(TagFamily.mood, 'party', 146),
  ],
  topLanguages: [LabelCount(LabelKind.language, 'ko', 130)],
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
      memoriesOverviewProvider.overrideWith(
        (ref) async => madeUpOverview(age: MemoryAge.noPlays, periods: const []),
      ),
      yearAgoProvider.overrideWithValue(const AsyncData(null)),
      // Your notes keeps loading (hidden) too.
      songNotesProvider.overrideWith(
        (ref) => Stream.fromFuture(Completer<List<NoteOnSong>>().future),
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

  final cards = find.byType(ListeningCard);

  /// Taps dot [number] (from 1) and waits for its card.
  Future<void> openCard(WidgetTester tester, int number) async {
    final dot = find.bySemanticsLabel(RegExp('^Card $number of '));
    await tester.ensureVisible(dot);
    await tester.pumpAndSettle();
    await tester.tap(dot);
    await tester.pumpAndSettle();
  }

  for (final variant in themeVariants) {
    testWidgets('one card per chart, Listening before the library (${variant.name})', (
      tester,
    ) async {
      usePhoneWindow(tester, size: const Size(360, 800));
      await tester.pumpWidget(
        page(_month, brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(LargePageTitle, 'Your stats'), findsOneWidget);
      expect(cards, findsNWidgets(5));
      if (variant.textScale == 1) expect(tester.getSize(cards.first), const Size(308, 500));
      expect(tester.getTopLeft(cards.first).dx, 16);
      // 21 + 65 + 0 + 90 minutes.
      expect(find.text('2 h 56 min'), findsOneWidget);
      expect(find.text('Over the last 4 weeks. This week was your biggest.'), findsOneWidget);
      expect(find.text('your busiest hour, 2 h'), findsOneWidget);
      expect(find.text('Evenings are when you listen most.'), findsOneWidget);
      expect(find.text('Saturday'), findsOneWidget);
      expect(find.text('1 h 56 min in 4 weeks'), findsOneWidget);
      expect(find.text('You played it 23 times in 4 weeks.'), findsOneWidget);
      expect(find.text('42 plays, 35 more than Solo Singer.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the dots are in view above the mini player on a 360 × 800 phone', (tester) async {
    const barsTop = 652.0;
    usePhoneWindow(tester, size: const Size(360, 800), pixelRatio: 1);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 800 - barsTop);
    await tester.pumpWidget(page(_monthWithFourArtists));
    await tester.pumpAndSettle();
    final dots = find.bySemanticsLabel(RegExp('^Card . of 5'));
    expect(dots, findsNWidgets(5));
    expect(tester.getRect(dots.first).bottom, lessThanOrEqualTo(barsTop));
    for (var number = 1; number <= 5; number++) {
      await tester.tap(dots.at(number - 1));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'card $number');
    }
    // The cover gave way, not the names.
    final name = find.text('Fourth Artist');
    expect(tester.getBottomLeft(name).dy - tester.getTopLeft(name).dy, tester.getSize(name).height);
  });

  testWidgets('the hours under the Time of day chart are short', (tester) async {
    usePhoneWindow(tester, size: const Size(360, 800));
    await tester.pumpWidget(page(_month));
    await tester.pumpAndSettle();
    final chart = tester.widget<StatsColumnChart>(find.byType(StatsColumnChart).at(1));
    expect([for (final tick in chart.ticks) tick.text], ['12 AM', '6 AM', '12 PM', '6 PM']);
  });

  testWidgets('with listening from one week only, the first card shows its days', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(page(_week));
    await tester.pumpAndSettle();
    expect(find.text('1 h 45 min'), findsOneWidget);
    expect(find.text('That is about 15 min a day over the last 7 days.'), findsOneWidget);
    expect(find.text('1 h in the last 7 days'), findsOneWidget);
    expect(find.text('You played it once in 4 weeks.'), findsOneWidget);
    expect(find.text('2 plays, as many as Solo Singer.'), findsOneWidget);
  });

  testWidgets('a swipe goes to the next card, a hard one too; a dot goes to its card', (
    tester,
  ) async {
    usePhoneWindow(tester, size: const Size(360, 800));
    await tester.pumpWidget(page(_month));
    await tester.pumpAndSettle();
    await tester.fling(cards.first, const Offset(-250, 0), 6000);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(cards.at(1)).dx, 16);
    await openCard(tester, 5);
    expect(tester.getTopRight(cards.at(4)).dx, 360 - 16);
  });

  testWidgets('after the screen turns a swipe still stops on a card', (tester) async {
    usePhoneWindow(tester, size: const Size(360, 800));
    await tester.pumpWidget(page(_month));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1600, 720);
    await tester.pumpAndSettle();
    await tester.flingFrom(
      tester.getTopLeft(cards.first) + const Offset(300, 30),
      const Offset(-250, 0),
      3000,
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(cards.at(1)).dx, 16);
  });

  testWidgets('a tap on a column reads it, and TalkBack reads them one by one', (tester) async {
    usePhoneWindow(tester, size: const Size(360, 800));
    await tester.pumpWidget(page(_month));
    await tester.pumpAndSettle();
    await openCard(tester, 3);
    final chart = find.descendant(of: cards.at(2), matching: find.byType(StatsColumnChart));
    final box = tester.getRect(chart);
    // Friday: the fifth of seven columns, left of the 46 dp for the times.
    await tester.tapAt(Offset(box.left + (box.width - 46) * 4.5 / 7, box.center.dy));
    await tester.pump();
    expect(find.text('Friday'), findsOneWidget);
    expect(find.text('Saturday'), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Time played on each weekday')),
      isSemantics(
        isSlider: true,
        value: 'Friday: 1 h',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    expect(find.bySemanticsLabel(RegExp('3 weeks ago: 21 min')), findsWidgets);
  });

  testWidgets('the top song plays the most played songs', (tester) async {
    usePhoneWindow(tester);
    final plays = <_PlayCall>[];
    await tester.pumpWidget(page(_month, plays: plays));
    await tester.pumpAndSettle();
    await openCard(tester, 4);
    await tester.tap(find.byType(TopSongPicture));
    expect(plays.single.songIds, [1, 2, 3]);
    expect(plays.single.startIndex, 0);
    expect(plays.single.listName, 'Most played this month');
    expect(plays.single.source, ListSource.mostPlayed, reason: 'names it in shuffle');
  });

  test('the scale ends at the first round time that fits', () {
    expect(
      [
        for (final m in [7.0, 41.0, 180.0, 1500.0]) chartScaleTop(m),
      ],
      [10, 60, 180, 2880],
    );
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
    expect(listeningTimeText(l10n, 60 * 60000), '1 h');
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
    await tester.pumpAndSettle();
    expect(find.descendant(of: cards, matching: find.text('Tin Garden')), findsOneWidget);
    expect(find.text('You played it 2 times in 4 weeks.'), findsOneWidget);
    expect(find.text('Song 2'), findsNothing);
  });

  testWidgets('Memories lies between Listening and Your library', (tester) async {
    usePhoneWindow(tester, size: const Size(412, 2400));
    await tester.pumpWidget(page(_month, library: _library));
    await tester.pumpAndSettle();
    double topOf(String heading) => tester.getTopLeft(find.text(heading)).dy;
    expect(find.text('Your memories start here'), findsOneWidget);
    expect(topOf('Listening'), lessThan(topOf('Memories')));
    expect(topOf('Memories'), lessThan(topOf('Your library')));
  });

  group('Your library', () {
    final pageScroll = find.byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );

    for (final variant in themeVariants) {
      testWidgets('total, vocals, styles, moods and languages (${variant.name})', (tester) async {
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
        await tester.scrollUntilVisible(find.text('646'), 200, scrollable: pageScroll.first);
        expect(find.text('Your library'), findsOneWidget);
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
        expect(find.text('Moods'), findsOneWidget);
        expect(find.text('Happy'), findsOneWidget);
        expect(find.text('301'), findsOneWidget);
        expect(find.text('Party'), findsOneWidget);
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
      expect(find.text('None detected in your songs.'), findsNWidgets(3));
    });

    testWidgets('before the first song is analysed the cards say so', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(page(_month, library: const StatsLibrary(songCount: 10)));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Top languages sung'),
        200,
        scrollable: pageScroll.first,
      );
      expect(find.text('No songs analysed yet.'), findsNWidgets(3));
      expect(find.text('So far'), findsWidgets);
    });

    testWidgets('AI off: only the song total shows', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(page(_month, library: _library, isAiOn: false));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('646'), 200, scrollable: pageScroll.first);
      expect(find.text('646'), findsOneWidget);
      expect(find.text('Vocals and instrumental'), findsNothing);
      expect(find.text('Top styles'), findsNothing);
      expect(find.text('Moods'), findsNothing);
      expect(find.text('Top languages sung'), findsNothing);
    });
  });
}
