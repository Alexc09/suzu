import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/library/songs_tab_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart' show ChordModel;
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_lists/filter_sheet.dart';

import '../../core/ui_test_kit.dart';
import '../../data/chords/library_progressions_kit.dart';
import '../../data/chords/progression_test_kit.dart';
import '../../data/test_kit.dart';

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
      expect(find.text('Only your 3 songs with chords'), findsOneWidget);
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

  testWidgets('without songs with chords it says how to get them', (tester) async {
    await openSheet(tester, chords: const []);
    expect(find.textContaining('None of your songs have chords yet'), findsOneWidget);
    expect(find.byType(FilterChip), findsNothing);
  });

  testWidgets('songs with chords, but no progression with a name', (tester) async {
    await openSheet(tester, chords: const ['C Dm Em F']);
    expect(find.text('No well-known progression in the 1 song with chords.'), findsOneWidget);
  });
}
