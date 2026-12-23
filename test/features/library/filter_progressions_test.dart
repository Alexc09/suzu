import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/chords/library_progressions.dart';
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

import '../../core/ui_test_kit.dart';
import '../../data/chords/library_progressions_kit.dart';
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
  }) async {
    usePhoneWindow(tester);
    await tester.runAsync(() async {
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
