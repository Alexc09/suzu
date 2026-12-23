import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/data/chords/own_progressions_repository.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/song_filter.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/library/songs_tab_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart' show ChordModel;
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_lists/active_filter_chips.dart';
import 'package:music_player/shared/song_lists/filter_parts.dart';
import 'package:music_player/shared/song_lists/filter_progressions.dart';
import 'package:music_player/shared/song_lists/filter_sheet.dart';
import 'package:music_player/shared/song_lists/progression_pages.dart';

import '../../core/ui_test_kit.dart';
import '../../data/chords/library_progressions_kit.dart';
import '../../data/chords/own_progressions_kit.dart';
import '../../data/chords/progression_test_kit.dart';
import '../../data/test_kit.dart';

LibrarySong _song(int id) => LibrarySong(
  id: id,
  mediaStoreId: id,
  title: 'Song $id',
  artist: 'Artist',
  album: 'Album',
  relativePath: 'Music/',
  durationMs: 200000,
  dateAddedSec: 1700000000,
);

/// Filter songs › Chord progression, with no song analysed.
void main() {
  late AppDatabase db;
  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// Songs 1 and 2 have the axis progression, 3 the turnaround; 4 has no chords.
  Future<void> openSheet(
    WidgetTester tester, {
    List<String> chords = const ['C G Am F', 'Am F C G', 'C Am Dm G'],
    Brightness brightness = Brightness.light,
    double textScale = 1,
    List<OwnProgression> own = const [],
    ProgressionPages pages = const ProgressionPages(),
    Size size = phoneSize,
  }) async {
    usePhoneWindow(tester, size: size);
    await tester.runAsync(() async {
      for (final progression in own) {
        await OwnProgressionsRepository(db, DateTime.now).putBack(progression);
      }
      final ids = await seedSongs(db, [for (var i = 1; i <= 4; i++) scannedSong(i)]);
      for (final (index, loop) in chords.indexed) {
        await seedChords(db, ids[index], times(12, loop));
      }
      // Before the page opens: its database writes don't finish under the test clock.
      final repository = LibraryProgressionsRepository(
        db,
        realKnownProgressions,
        const ChordProgressionTuning(),
      );
      await repository.bringUpToDate();
      expect((await repository.load(ChordModel.fast)).songsWithChordsCount, chords.length);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          knownProgressionsProvider.overrideWithValue(realKnownProgressions),
          progressionPagesProvider.overrideWithValue(pages),
          libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
        ],
        child: themedApp(
          Scaffold(body: FilterSheet(scope: librarySongFilterScope)),
          brightness: brightness,
          textScale: textScale,
        ),
      ),
    );
    await settle(tester);
  }

  Finder chip(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(FilterChip));

  for (final variant in themeVariants) {
    testWidgets('progressions with counts, and how many songs have chords (${variant.name})', (
      tester,
    ) async {
      await openSheet(tester, brightness: variant.brightness, textScale: variant.textScale);
      expect(find.text('Chord progression'), findsOneWidget);
      final note = find.widgetWithText(FilterInfoNote, 'Only your 3 songs with chords can match.');
      expect(note, findsOneWidget);
      expect(
        tester.getBottomLeft(note).dy,
        lessThanOrEqualTo(tester.getTopLeft(chip('1-5-6-4 · Axis progression')).dy),
      );
      expect(chip('1-5-6-4 · Axis progression'), findsOneWidget);
      expect(chip('1-6-2-5 · Turnaround'), findsOneWidget);
      expect(find.byType(FilterChip), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a pick filters the songs and moves no chip', (tester) async {
    await openSheet(tester);
    final axis = chip('1-5-6-4 · Axis progression');
    final turnaround = chip('1-6-2-5 · Turnaround');
    final before = (tester.getTopLeft(axis), tester.getTopLeft(turnaround));
    await tester.tap(turnaround);
    await settle(tester);
    expect(find.text('Show 1 song'), findsOneWidget);
    expect((tester.getTopLeft(axis), tester.getTopLeft(turnaround)), before);
    final container = ProviderScope.containerOf(tester.element(find.byType(FilterSheet)));
    container.listen(songsTabProvider, (_, _) {});
    await settle(tester);
    expect(container.read(songsTabProvider).value?.shownSongCount, 1);
  });

  testWidgets('the screen reader hears "flat 7" on the chip', (tester) async {
    await openSheet(tester, chords: const ['C B♭ F']);
    expect(find.text('1-♭7-4 · Mixolydian vamp'), findsOneWidget);
    expect(find.semantics.byLabel(RegExp('1, flat 7, 4, Mixolydian vamp')), findsOne);
    expect(find.semantics.byLabel(RegExp('♭')), findsNothing);
  });

  testWidgets('the screen reader hears "flat 7" on the filter that is on', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          knownProgressionsProvider.overrideWithValue(realKnownProgressions),
          libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        ],
        child: themedApp(ActiveFilterChips(scope: librarySongFilterScope)),
      ),
    );
    ProviderScope.containerOf(
      tester.element(find.byType(ActiveFilterChips)),
    ).read(librarySongFilterScope.filter.notifier).toggleProgression('mixolydian');
    await settle(tester);
    expect(find.semantics.byLabel('Remove filter 1, flat 7, 4, Mixolydian vamp'), findsOne);
  });

  testWidgets('a common loop without a usual name shows its numbers only, and filters', (
    tester,
  ) async {
    await openSheet(tester, chords: const ['C F Am G', 'C G Am F', 'G C F Am']);
    final loop = chip('1-4-6-5');
    expect(loop, findsOneWidget);
    expect(find.semantics.byLabel(RegExp('^1, 4, 6, 5')), findsOne);
    expect(find.textContaining('Unknown'), findsNothing);
    await tester.tap(loop);
    await settle(tester);
    expect(find.text('Show 2 songs'), findsOneWidget);
  });

  group('the user\'s own', () {
    final rainyDay = ownProgression('Rainy day', ['1', '4', '6m', '5']);
    final bridge = ownProgression('Bridge idea', ['4', '5', '3']);
    List<(String, bool)> chips(WidgetTester tester) => [
      for (final chip in tester.widgetList<FilterCountChip>(find.byType(FilterCountChip)))
        if (chip.label.contains('-')) (chip.label, chip.isYours),
    ];

    for (final variant in themeVariants) {
      testWidgets('come first with a sign, then the names, then the loops (${variant.name})', (
        tester,
      ) async {
        await openSheet(
          tester,
          chords: const ['C F G F', 'F C F G', 'C G Am F', 'C F Am G'],
          own: [bridge, rainyDay],
          brightness: variant.brightness,
          textScale: variant.textScale,
          size: const Size(360, 800),
        );
        final own = [('4-5-3 · Bridge idea', true), ('1-4-6-5 · Rainy day', true)];
        expect(chips(tester).take(2), unorderedEquals(own));
        expect(chips(tester).skip(2).first, ('1-5-6-4 · Axis progression', false));
        expect(chips(tester).last.$1, isNot(contains('·')));
        expect(find.text('Add or edit your own progressions'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the picks survive the page, also of one that is deleted there', (tester) async {
      await openSheet(
        tester,
        chords: const ['C F Am G', 'C G Am F'],
        own: [rainyDay],
        pages: ProgressionPages(
          openAll: (context) => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('the page')))),
        ),
      );
      final container = ProviderScope.containerOf(tester.element(find.byType(FilterSheet)));
      await tester.runAsync(
        () => container.read(progressionsUpdaterProvider.notifier).bringUpToDate(),
      );
      await settle(tester);
      await tester.ensureVisible(find.text('1-4-6-5 · Rainy day'));
      await tester.tap(find.text('1-4-6-5 · Rainy day'));
      await settle(tester);
      expect(find.text('Show 1 song'), findsOneWidget);
      await tester.ensureVisible(find.text('Add or edit your own progressions'));
      await tester.tap(find.text('Add or edit your own progressions'));
      await settle(tester);
      await tester.runAsync(
        () => container.read(ownProgressionsRepositoryProvider).delete(rainyDay),
      );
      await settle(tester);
      Navigator.of(tester.element(find.text('the page'))).pop();
      await settle(tester);
      expect(container.read(librarySongFilterScope.filter).progressions, {rainyDay.id});
      expect(chip('Deleted progression'), findsOneWidget);
      expect(find.text('No songs match'), findsOneWidget);
    });

    testWidgets('after a new one the others keep their counts, and it has none yet', (
      tester,
    ) async {
      await openSheet(tester, chords: const ['C F Am G', 'C G Am F'], own: [rainyDay]);
      final container = ProviderScope.containerOf(tester.element(find.byType(FilterSheet)));
      // Nothing is worked out again.
      await tester.runAsync(
        () => container.read(progressionsUpdaterProvider.notifier).bringUpToDate(),
      );
      await settle(tester);
      final seen = <String, Set<int?>>{};
      void look() {
        for (final chip in tester.widgetList<FilterCountChip>(find.byType(FilterCountChip))) {
          if (chip.label.contains('-')) seen.putIfAbsent(chip.label, () => {}).add(chip.count);
        }
      }

      look();
      await tester.runAsync(() => OwnProgressionsRepository(db, DateTime.now).putBack(bridge));
      for (var i = 0; i < 40; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump();
        look();
      }
      expect(seen['1-5-6-4 · Axis progression'], {1});
      expect(seen['1-4-6-5 · Rainy day'], {1});
      expect(seen['4-5-3 · Bridge idea'], {null, 0});
    });

    testWidgets('a list filtered by deleted ones only says so', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            hasProgressionsFailedProvider.overrideWithValue(false),
            libraryProgressionsProvider.overrideWith(
              (ref) => Stream.value(
                const LibraryProgressions(
                  namesBySongId: {
                    1: {'axis'},
                  },
                  waitingSongIds: {2},
                ),
              ),
            ),
          ],
          child: themedApp(NoSongsMatchFilters(scope: librarySongFilterScope, listKey: 'songs')),
        ),
      );
      final container = ProviderScope.containerOf(tester.element(find.byType(NoSongsMatchFilters)));
      container.read(librarySongFilterScope.filter.notifier).toggleProgression(rainyDay.id);
      await tester.pumpAndSettle();
      expect(
        find.text('Each chord progression you picked was deleted, so no songs match.'),
        findsOneWidget,
      );
      container.read(librarySongFilterScope.filter.notifier).toggleProgression('axis');
      await tester.pump();
      expect(find.textContaining('was deleted'), findsNothing);
      expect(find.textContaining('still working out'), findsOneWidget);
    });
  });

  testWidgets('without songs with chords it says how to get them', (tester) async {
    await openSheet(tester, chords: const []);
    expect(
      find.widgetWithText(
        FilterInfoNote,
        'No songs have chords yet. Play a song and open Chords on Now playing. '
        'Once its chords are ready, its progressions show here.',
      ),
      findsOneWidget,
    );
    expect(find.byType(FilterChip), findsNothing);
  });

  testWidgets('songs with chords, but no progression with a name', (tester) async {
    await openSheet(tester, chords: const ['C Dm Em F']);
    expect(find.text('Only your 1 song with chords can match.'), findsOneWidget);
    expect(find.text('No well-known progression in the 1 song with chords.'), findsOneWidget);
  });

  group('in a playlist', () {
    /// The playlist has the songs [songIds] of a library with [names].
    Future<void> openGroup(
      WidgetTester tester, {
      required List<int> songIds,
      required Map<int, Set<String>> names,
      Set<String> picked = const {},
    }) async {
      final progressions = LibraryProgressions(namesBySongId: names);
      final selection = FilterSelection(progressions: picked);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            knownProgressionsProvider.overrideWithValue(realKnownProgressions),
            hasProgressionsFailedProvider.overrideWithValue(false),
          ],
          child: themedApp(
            Consumer(
              builder: (context, ref, _) => FilterProgressionGroup(
                selection: selection,
                counts: countFilterChips(
                  songs: [for (final id in songIds) _song(id)],
                  tagsBySongId: const {},
                  starsBySongId: const {},
                  selection: selection,
                  progressions: progressions,
                ),
                countsWithoutPicks: countFilterChips(
                  songs: [for (final id in songIds) _song(id)],
                  tagsBySongId: const {},
                  starsBySongId: const {},
                  selection: FilterSelection.none,
                  progressions: progressions,
                ),
                progressions: progressions,
                notifier: ref.read(librarySongFilterScope.filter.notifier),
                isInPlaylist: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    List<String> chips(WidgetTester tester) => [
      for (final chip in tester.widgetList<FilterCountChip>(find.byType(FilterCountChip)))
        chip.label,
    ];

    testWidgets('the order is that of the whole library, and a chip that shows stays', (
      tester,
    ) async {
      usePhoneWindow(tester);
      const axis = '1-5-6-4 · Axis progression';
      const turnaround = '1-6-2-5 · Turnaround';
      const royalRoad = '4-5-3-6 · Royal road';
      const names = {
        1: {'axis'},
        2: {'turnaround'},
        3: {'turnaround'},
      };
      await openGroup(tester, songIds: [1, 2, 9], names: names);
      expect(find.text('Only the 2 songs here with chords can match.'), findsOneWidget);
      expect(chips(tester), [turnaround, axis], reason: 'one song each here, more in the library');

      // Worked out meanwhile: now the turnaround has the fewest songs.
      await openGroup(
        tester,
        songIds: [1, 2, 4, 9],
        names: {
          ...names,
          for (final id in [4, 5, 6]) id: {'axis', 'royalRoad'},
        },
        picked: {'axis'},
      );
      expect(chips(tester), [turnaround, axis, royalRoad]);
    });

    testWidgets('without songs with chords it says so of the playlist', (tester) async {
      usePhoneWindow(tester);
      await openGroup(
        tester,
        songIds: [9],
        names: {
          1: {'axis'},
        },
      );
      expect(find.textContaining('No songs in this playlist have chords yet.'), findsOneWidget);
      expect(chips(tester), isEmpty);
    });
  });
}
