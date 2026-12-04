import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/library/library_seams.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

void main() {
  late AppDatabase db;

  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  Future<List<int>> seedLibrary() async {
    final ids = await seedSongs(db, [
      scannedSong(
        1,
        title: 'Paper Lanterns',
        artist: 'Made-up Band',
        album: 'Night Market',
      ),
      scannedSong(
        2,
        title: 'Blue Static',
        artist: 'Made-up Band',
        album: 'Night Market',
      ),
      scannedSong(3, title: 'Quiet Harbour', artist: '', album: ''),
    ]);
    final random = Random(1);
    await seedAnalysis(db, ids[0], embedding: axisEmbedding(0, random));
    await seedAnalysis(
      db,
      ids[1],
      embedding: axisEmbedding(0, random),
      styles: const [('Electronic---Ambient', 0.5)],
    );
    return ids;
  }

  Widget app({
    required Brightness brightness,
    double textScale = 1,
    LibrarySongActions? actions,
  }) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      libraryServiceProvider.overrideWithValue(
        FakeLibraryService(isPermissionGranted: true),
      ),
      playerServiceProvider.overrideWithValue(FakePlayerService()),
      if (actions != null)
        librarySongActionsProvider.overrideWithValue(actions),
    ],
    child: themedApp(
      const LibraryPage(stylesTab: StylesTabSliver()),
      brightness: brightness,
      textScale: textScale,
    ),
  );

  /// Lets drift streams and background isolates finish, then settles frames.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
  }

  for (final variant in themeVariants) {
    testWidgets(
      'Songs tab lists songs and plays the tapped one (${variant.name})',
      (tester) async {
        usePhoneWindow(tester);
        await tester.runAsync(seedLibrary);
        final played = <(List<int>, int)>[];
        await tester.pumpWidget(
          app(
            brightness: variant.brightness,
            textScale: variant.textScale,
            actions: LibrarySongActions(
              playSongs: (ids, {startIndex = 0, shuffle = false}) =>
                  played.add((ids, startIndex)),
            ),
          ),
        );
        await settle(tester);

        expect(find.text('3 songs'), findsOneWidget);
        expect(find.text('Styles'), findsOneWidget);
        await tester.tap(find.text('Paper Lanterns'));
        // Title order: Blue Static, Paper Lanterns, Quiet Harbour.
        expect(played.single.$2, 1);
        await expectAccessibleTapTargets(tester);
      },
    );
  }

  testWidgets('the Styles tab is hidden when AI is off', (tester) async {
    usePhoneWindow(tester);
    await tester.runAsync(seedLibrary);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(
            FakeLibraryService(isPermissionGranted: true),
          ),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
          aiEnabledProvider.overrideWithValue(false),
        ],
        child: themedApp(const LibraryPage(stylesTab: StylesTabSliver())),
      ),
    );
    await settle(tester);
    expect(find.text('Styles'), findsNothing);
    expect(find.text('3 songs'), findsOneWidget);
  });
}
