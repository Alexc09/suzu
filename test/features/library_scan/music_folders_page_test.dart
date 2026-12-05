import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/library_scan/music_access_lost_banner.dart';
import 'package:music_player/features/library_scan/music_folder_picker_step.dart';
import 'package:music_player/features/library_scan/music_folders_page.dart';
import 'package:music_player/features/library_scan/not_music_folder_hints.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'scan_test_kit.dart';

void main() {
  late AppDatabase db;
  late FakeLibraryService library;

  setUpAll(loadAppFonts);
  setUp(() {
    db = inMemoryDatabase();
    library = FakeLibraryService(
      songs: [
        songRecord(1),
        songRecord(2, folder: 'Music/Anime/Openings/'),
        for (var i = 0; i < 9; i++)
          songRecord(10 + i, folder: 'Music/Folder $i/'),
      ],
      isPermissionGranted: true,
    );
  });
  tearDown(() => db.close());

  Widget app(
    Widget page, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      libraryServiceProvider.overrideWithValue(library),
      // The real file is read from the asset bundle, which never finishes under the test clock.
      notMusicFolderHintsProvider.overrideWithValue(
        const AsyncData(NotMusicFolderHints.none),
      ),
    ],
    child: themedApp(page, brightness: brightness, textScale: textScale),
  );

  for (final variant in themeVariants) {
    testWidgets('Music folders page in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(
          const MusicFoldersPage(),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('11'), findsOneWidget);
      expect(find.text('Folders · 11'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('onboarding folder step in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(
          MusicFolderPickerStep(
            header: const Text('Pick music folders'),
            continueLabel: 'Continue',
            onSaved: () {},
          ),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Songs directly in Music'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets(
    '8 folders show until "Show all"; unticking one asks for a rescan',
    (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app(const MusicFoldersPage()));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Show all 11 folders'), 200);
      expect(find.text('Folder 8'), findsNothing);
      await tester.tap(find.text('Show all 11 folders'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Folder 8'), 200);

      await tester.tap(find.text('Folder 8'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.textContaining('Skipped:'), -200);
      expect(
        find.textContaining('Skipped: 1 folder with 1 song.'),
        findsOneWidget,
      );
      expect(find.text('Tick all folders'), findsOneWidget);
    },
  );

  testWidgets('the access-lost banner shows after a scan without access', (
    tester,
  ) async {
    library.isPermissionGranted = false;
    library.grantsPermissionOnRequest = false;
    late ProviderContainer container;
    await tester.pumpWidget(
      app(
        Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            return const MusicAccessLostBanner();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Music access was turned off'), findsNothing);

    await container.read(libraryScanProvider.notifier).scan();
    await tester.pumpAndSettle();
    expect(find.text('Music access was turned off'), findsOneWidget);

    await tester.tap(find.text('Turn it back on'));
    await tester.pumpAndSettle();
    expect(library.permissionRequestCount, 1);
  });
}
